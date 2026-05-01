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

## Installation

### 1. Dateien auf den Cerbo GX übertragen

```bash
scp -r cerbo-newt/ root@<cerbo-ip>:/data/
```

### 2. Setup ausführen

```bash
ssh root@<cerbo-ip>
cd /data/cerbo-newt
chmod +x setup
./setup install
```

Das Script:
- Erkennt die ARM-Architektur automatisch
- Lädt die aktuelle newt-Binary von GitHub herunter
- Installiert den daemontools-Service für newt und den Python D-Bus Daemon
- Fügt `PageSettingsNewt.qml` in die Venus OS GUI ein (Einstellungen → Allgemein → Newt Tunnel)
- Legt die Konfigurationsdatei an
- Sorgt für Persistenz über Firmware-Updates (via `/data/rc.local`)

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
./setup status       # Status anzeigen
./setup update       # Binary aktualisieren
./setup uninstall    # Deinstallieren
./setup              # Interaktives Menü
```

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
| `/data/newt/newt` | Binary |
| `/data/newt/newt-control.py` | Python D-Bus Daemon |
| `/data/newt/version` | Installierte Version |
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

Venus OS überschreibt bei Updates Teile des Dateisystems. Alles unter `/data/` bleibt erhalten.
Das Setup-Script trägt einen Hook in `/data/rc.local` ein, der nach jedem Boot den Service-Symlink
in `/service/newt` neu anlegt.
