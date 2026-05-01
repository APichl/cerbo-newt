# Cerbo-Newt

Dieses Projekt installiert den [newt](https://github.com/fosrl/newt) Tunnel-Client auf einem Victron Cerbo GX (Venus OS).

newt ist der Tunneling-Endpunkt für [Pangolin](https://github.com/fosrl/pangolin) und ermöglicht den Zugriff auf Dienste im Bootsnetzwerk über das Internet.

> **Experimentell** – Nur verwenden, wenn du in der Lage bist, deinen Cerbo GX oder Venus OS wiederherzustellen!

---

## Voraussetzungen

- Cerbo GX mit Venus OS (SSH-Zugang erforderlich)
- Pangolin-Server mit eingerichtetem Tunnel (liefert Endpoint, ID und Secret)
- Internetverbindung auf dem Cerbo GX

## Projektstruktur

```
cerbo-newt/
├── setup                              # Installationsscript (install/uninstall/update/status)
├── newt-control.py                    # Python D-Bus Daemon (liest/schreibt Einstellungen, steuert Service)
├── get-newt.sh                        # Originales newt-Downloadscript (Referenz)
├── FileSets/
│   └── VersionIndependent/
│       └── PageSettingsNewt.qml       # Konfig-Menüseite für Venus OS GUI
├── services/
│   ├── newt/
│   │   ├── run                        # daemontools: newt Tunnel-Prozess
│   │   └── log/run
│   └── newt-control/
│       ├── run                        # daemontools: Python D-Bus Daemon
│       └── log/run
└── README.md
```

## Voraussetzungen

- [SetupHelper](https://github.com/kwindrem/SetupHelper) muss auf dem Cerbo GX installiert sein.
  SetupHelper übernimmt Persistenz, Service-Management und automatische Updates nach Firmware-Upgrades.

## Installation

> Kein `git` auf Venus OS – Installation via `wget` + ZIP.

### 1. SetupHelper installieren (einmalig, falls noch nicht vorhanden)

```bash
ssh root@<cerbo-ip>
wget -qO /tmp/SetupHelper.zip \
  https://github.com/kwindrem/SetupHelper/archive/refs/heads/latest.zip
unzip -q /tmp/SetupHelper.zip -d /data/
mv /data/SetupHelper-latest /data/SetupHelper
/data/SetupHelper/setup
```

### 2. cerbo-newt herunterladen und installieren

```bash
wget -qO /tmp/cerbo-newt.zip \
  https://github.com/apichl/cerbo-newt/archive/refs/heads/main.zip
unzip -q /tmp/cerbo-newt.zip -d /data/
mv /data/cerbo-newt-main /data/cerbo-newt
/data/cerbo-newt/setup
```

Das Script:
- Erkennt die ARM-Architektur automatisch
- Lädt die aktuelle newt-Binary von GitHub herunter
- Erzeugt einen versionsspezifischen QML-Patch für `PageSettingsGeneral.qml`
- Überlässt SetupHelper: Dateiinstallation, Service-Start, D-Bus-Settings, Persistenz

### 3. Konfiguration über das Cerbo-Menü

Nach der Installation erscheint unter **Einstellungen → Allgemein → Newt Tunnel** ein neues Menü:

- **Aktiviert** – Ein/Aus-Schalter
- **Server-Endpunkt** – z.B. `https://pangolin.example.com`
- **Tunnel-ID** – aus dem Pangolin-Dashboard
- **Tunnel-Secret** – aus dem Pangolin-Dashboard (maskiert)
- **Status** – zeigt Verbindungsstatus live

Alternativ direkt per SSH:

```bash
vi /data/conf/newt/newt.conf
```

Danach den Control-Daemon neu starten:

```bash
svc -t /service/newt-control
```

## Verwaltung

```bash
/data/cerbo-newt/setup    # Interaktives Menü (install / uninstall)
```

Updates werden automatisch vom SetupHelper PackageManager verwaltet,
sobald das Paket über `gitHubInfo` registriert ist.

### Services direkt steuern

```bash
# newt Tunnel
svstat /service/newt               # Status & Uptime
svc -d /service/newt               # Stoppen
svc -u /service/newt               # Starten
svc -t /service/newt               # Neu starten
tail -f /var/log/newt/current      # Logs

# D-Bus Daemon
svstat /service/newt-control
svc -t /service/newt-control
tail -f /var/log/newt-control/current
```

## Dateipfade

| Pfad | Inhalt |
|------|--------|
| `/data/cerbo-newt/newt` | Binary |
| `/data/cerbo-newt/newt-control.py` | Python D-Bus Daemon |
| `/data/cerbo-newt/version` | Paketversion (SetupHelper) |
| `/data/cerbo-newt/binaryVersion` | Installierte newt-Binary-Version |
| `/data/conf/newt/newt.conf` | Konfiguration (persistent) |
| `/service/newt` | Symlink – newt Tunnel-Prozess |
| `/service/newt-control` | Symlink – D-Bus Daemon |
| `/opt/victronenergy/gui/qml/PageSettingsNewt.qml` | Venus OS GUI-Seite |
| `/var/log/newt/` | Logs newt |
| `/var/log/newt-control/` | Logs D-Bus Daemon |

## D-Bus Schnittstelle

Der Daemon registriert folgende D-Bus Pfade:

| D-Bus Pfad | Beschreibung |
|-----------|--------------|
| `com.victronenergy.newt /State` | Zustandscode (0–4) |
| `com.victronenergy.newt /StatusText` | Lesbarer Status |
| `com.victronenergy.newt /Version` | Installierte Version |
| `com.victronenergy.settings /Settings/Services/Newt/Enabled` | Ein/Aus |
| `com.victronenergy.settings /Settings/Services/Newt/Endpoint` | Server-URL |
| `com.victronenergy.settings /Settings/Services/Newt/Id` | Tunnel-ID |
| `com.victronenergy.settings /Settings/Services/Newt/Secret` | Tunnel-Secret |

## Persistenz über Firmware-Updates

SetupHelper erkennt nach einem Firmware-Update automatisch, dass die installierten Dateien
(QML-Patch, Services) fehlen, und führt das Setup erneut aus. Konfiguration und Binary bleiben
unter `/data/cerbo-newt/` und `/data/conf/newt/` erhalten und werden nicht überschrieben.
