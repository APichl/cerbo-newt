# Cerbo-Newt

Installs the [newt](https://github.com/fosrl/newt) tunnel client on a Victron Cerbo GX (Venus OS).

newt is the tunneling endpoint for [Pangolin](https://github.com/fosrl/pangolin) and provides remote access to services on your boat network over the internet.

> **Experimental** – Only use this if you are able to recover your Cerbo GX or Venus OS if something goes wrong!

---

## Requirements

- Cerbo GX running Venus OS (SSH access required)
- Pangolin server with a configured tunnel (provides Endpoint, ID and Secret)
- Internet connection on the Cerbo GX
- [SetupHelper](https://github.com/kwindrem/SetupHelper) installed on the Cerbo GX —
  handles persistence, service management and automatic reinstall after firmware updates

## Project Structure

```
cerbo-newt/
├── setup                              # Install/uninstall script (SetupHelper compatible)
├── newt-control.py                    # Python D-Bus daemon (reads/writes settings, controls service)
├── get-newt.sh                        # Upstream newt download script (reference only)
├── FileSets/
│   ├── PatchSource/
│   │   ├── PageSettingsGeneral.qml        # Patched version with Newt menu entry
│   │   ├── PageSettingsGeneral.qml.orig   # Original stock file
│   │   └── PageSettingsGeneral.qml.patch  # Unified diff applied by SetupHelper
│   └── VersionIndependent/
│       └── PageSettingsNewt.qml       # Settings page for Venus OS GUI
├── services/
│   ├── newt/
│   │   ├── run                        # daemontools: newt tunnel process
│   │   └── log/run
│   └── newt-control/
│       ├── run                        # daemontools: Python D-Bus daemon
│       └── log/run
├── DbusSettingsList                   # D-Bus settings registered by SetupHelper
├── gitHubInfo                         # GitHub user:branch for PackageManager auto-updates
├── version                            # Package version
└── README.md
```

## Installation

> Venus OS has no `git` — install via `wget` + ZIP.

### 1. Install SetupHelper (once, if not already present)

```bash
ssh root@<cerbo-ip>
wget -qO /tmp/SetupHelper.zip \
  https://github.com/kwindrem/SetupHelper/archive/refs/heads/latest.zip
unzip -q /tmp/SetupHelper.zip -d /data/
mv /data/SetupHelper-latest /data/SetupHelper
/data/SetupHelper/setup
```

### 2. Download and install cerbo-newt

```bash
wget -qO /tmp/cerbo-newt.zip \
  https://github.com/apichl/cerbo-newt/archive/refs/heads/main.zip
unzip -q /tmp/cerbo-newt.zip -d /data/
mv /data/cerbo-newt-main /data/cerbo-newt
/data/cerbo-newt/setup
```

The setup script:
- Auto-detects the ARM architecture
- Downloads the latest newt binary from GitHub
- Delegates file installation, service start, D-Bus settings and persistence to SetupHelper

### 3. Configure via the Cerbo menu

After installation a new entry **Settings → General → Newt Tunnel** appears:

- **Enabled** — on/off toggle
- **Server Endpoint** — e.g. `https://pangolin.example.com`
- **Tunnel ID** — from the Pangolin dashboard
- **Tunnel Secret** — from the Pangolin dashboard (masked)
- **Status** — live connection status

Alternatively configure directly via SSH:

```bash
vi /data/conf/newt/newt.conf
```

Then restart the control daemon:

```bash
svc -t /service/newt-control
```

## Management

```bash
/data/cerbo-newt/setup    # Interactive menu (install / uninstall)
```

Updates are managed automatically by the SetupHelper PackageManager once the package is registered via `gitHubInfo`.

### Control services directly

```bash
# newt tunnel
svstat /service/newt               # Status & uptime
svc -d /service/newt               # Stop
svc -u /service/newt               # Start
svc -t /service/newt               # Restart
tail -f /var/log/newt/current      # Logs

# D-Bus daemon
svstat /service/newt-control
svc -t /service/newt-control
tail -f /var/log/newt-control/current
```

## File Paths

| Path | Contents |
|------|----------|
| `/data/cerbo-newt/newt` | Binary |
| `/data/cerbo-newt/newt-control.py` | Python D-Bus daemon |
| `/data/cerbo-newt/version` | Package version (SetupHelper) |
| `/data/cerbo-newt/binaryVersion` | Installed newt binary version |
| `/data/conf/newt/newt.conf` | Configuration (persistent) |
| `/service/newt` | Symlink — newt tunnel process |
| `/service/newt-control` | Symlink — D-Bus daemon |
| `/opt/victronenergy/gui/qml/PageSettingsNewt.qml` | Venus OS GUI settings page |
| `/var/log/newt/` | newt logs |
| `/var/log/newt-control/` | D-Bus daemon logs |

## D-Bus Interface

| D-Bus Path | Description |
|-----------|-------------|
| `com.victronenergy.newt /State` | Connection state (0–4) |
| `com.victronenergy.newt /StatusText` | Human-readable status |
| `com.victronenergy.newt /Version` | Installed binary version |
| `com.victronenergy.settings /Settings/Services/Newt/Enabled` | Enable/disable |
| `com.victronenergy.settings /Settings/Services/Newt/Endpoint` | Server URL |
| `com.victronenergy.settings /Settings/Services/Newt/Id` | Tunnel ID |
| `com.victronenergy.settings /Settings/Services/Newt/Secret` | Tunnel secret |

## Persistence Across Firmware Updates

SetupHelper automatically detects after a firmware update that installed files (QML patch, services) are missing and re-runs the setup. Configuration and binary under `/data/cerbo-newt/` and `/data/conf/newt/` are preserved and never overwritten.
