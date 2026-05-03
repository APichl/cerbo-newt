#!/usr/bin/env python3
# newt D-Bus Steuerung für Venus OS / Cerbo GX
# Liest Einstellungen aus com.victronenergy.settings und steuert den newt-Daemon.

import dbus
import dbus.mainloop.glib
import json
import os
import sys
import logging
import subprocess

# velib_python: mehrere mögliche Installationspfade probieren
for _vepath in [
    '/opt/victronenergy/dbus-systemcalc-py/ext/velib_python',
    '/opt/victronenergy/dbus-generator/ext/velib_python',
    '/opt/victronenergy/dbus-recorder/ext/velib_python',
    '/opt/victronenergy/dbus-battery/ext/velib_python',
    '/opt/victronenergy/velib_python',
]:
    if os.path.isdir(_vepath):
        sys.path.insert(1, _vepath)
        break
else:
    print('FEHLER: velib_python nicht gefunden – Venus OS erforderlich', file=sys.stderr)
    sys.exit(1)

from gi.repository import GLib
from vedbus import VeDbusService
from settingsdevice import SettingsDevice

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s %(levelname)s [newt-control] %(message)s',
)
log = logging.getLogger('newt-control')

CONFIG_FILE   = '/data/conf/newt/config.json'
SERVICE_DIR   = '/service/newt'
VERSION_FILE  = '/data/cerbo-newt/binaryVersion'

# Zustandswerte (werden in D-Bus /State und im QML-Menü angezeigt)
STATE_DISABLED   = 0
STATE_INCOMPLETE = 1
STATE_CONNECTING = 2
STATE_CONNECTED  = 3
STATE_ERROR      = 4

STATE_TEXT = {
    STATE_DISABLED:   'Deaktiviert',
    STATE_INCOMPLETE: 'Konfiguration unvollständig',
    STATE_CONNECTING: 'Verbindet...',
    STATE_CONNECTED:  'Verbunden',
    STATE_ERROR:      'Fehler – Service nicht aktiv',
}


class NewtControl:
    def __init__(self):
        dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)

        bus = (dbus.SessionBus()
               if 'DBUS_SESSION_BUS_ADDRESS' in os.environ
               else dbus.SystemBus())

        # Persistente Einstellungen in com.victronenergy.settings anlegen/lesen
        self._settings = SettingsDevice(
            bus=bus,
            supportedSettings={
                'enabled':  ['/Settings/Services/Newt/Enabled',  0,  0, 1],
                'endpoint': ['/Settings/Services/Newt/Endpoint', '', 0, 0],
                'id':       ['/Settings/Services/Newt/Id',       '', 0, 0],
                'secret':   ['/Settings/Services/Newt/Secret',   '', 0, 0],
            },
            eventCallback=self._on_setting_changed,
        )

        # Eigener D-Bus Service – stellt Status für das QML-Menü bereit
        self._svc = VeDbusService('com.victronenergy.newt', bus)
        self._svc.add_path('/State',      STATE_DISABLED,              description='Verbindungsstatus (0-4)')
        self._svc.add_path('/StatusText', STATE_TEXT[STATE_DISABLED],  description='Lesbarer Status')
        self._svc.add_path('/Version',    self._read_version(),         description='Installierte newt-Version')

        log.info('newt-control gestartet, Version %s', self._read_version())
        self._apply()

    # ── Hilfsmethoden ────────────────────────────────────────────────────────

    def _read_version(self):
        try:
            with open(VERSION_FILE) as f:
                return f.read().strip()
        except Exception:
            return '-'

    def _set_state(self, state):
        self._svc['/State']      = state
        self._svc['/StatusText'] = STATE_TEXT.get(state, '')
        log.info('Status: %s', STATE_TEXT.get(state, state))

    def _start_newt(self):
        if os.path.exists(SERVICE_DIR):
            subprocess.run(['svc', '-u', SERVICE_DIR], capture_output=True)
            log.info('newt Service gestartet.')

    def _stop_newt(self):
        if os.path.exists(SERVICE_DIR):
            subprocess.run(['svc', '-d', SERVICE_DIR], capture_output=True)
            log.info('newt Service gestoppt.')

    # ── Konfiguration anwenden ───────────────────────────────────────────────

    def _on_setting_changed(self, setting, old_val, new_val):
        log.info('Einstellung geändert: %s  %r → %r', setting, old_val, new_val)
        self._apply()

    def _apply(self):
        enabled  = int(self._settings['enabled'])
        endpoint = str(self._settings['endpoint']).strip()
        nid      = str(self._settings['id']).strip()
        secret   = str(self._settings['secret']).strip()

        # Konfigurationsdatei immer aktuell halten (JSON für newt -config-file)
        os.makedirs('/data/conf/newt', exist_ok=True)
        config = {'endpoint': endpoint, 'id': nid, 'secret': secret}
        with open(CONFIG_FILE, 'w') as f:
            json.dump(config, f, indent=2)
        os.chmod(CONFIG_FILE, 0o600)

        if not enabled:
            self._stop_newt()
            self._set_state(STATE_DISABLED)
        elif not (endpoint and nid and secret):
            self._stop_newt()
            self._set_state(STATE_INCOMPLETE)
        else:
            self._start_newt()
            self._set_state(STATE_CONNECTING)

    # ── Status-Polling ────────────────────────────────────────────────────────

    def _poll_status(self):
        if not int(self._settings['enabled']):
            return True  # Timer weiterführen

        result = subprocess.run(
            ['svstat', SERVICE_DIR],
            capture_output=True, text=True,
        )
        if 'up' in result.stdout:
            self._set_state(STATE_CONNECTED)
        elif self._svc['/State'] not in (STATE_DISABLED, STATE_INCOMPLETE):
            self._set_state(STATE_ERROR)

        return True  # GLib Timer am Laufen halten

    # ── Hauptschleife ─────────────────────────────────────────────────────────

    def run(self):
        GLib.timeout_add(10000, self._poll_status)
        log.info('D-Bus Hauptschleife gestartet.')
        GLib.MainLoop().run()


if __name__ == '__main__':
    NewtControl().run()
