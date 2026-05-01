// Newt Tunnel – Einstellungsseite für Venus OS Remote Console & Cerbo-Display
// Eingebunden über PageSettingsGeneral.qml

import QtQuick 1.1
import com.victron.velib 1.0
import "utils.js" as Utils

MbPage {
    id: root
    title: qsTr("Newt Tunnel")

    property string bindPfx:     "com.victronenergy.newt"
    property string settingsPfx: "com.victronenergy.settings/Settings/Services/Newt"

    model: VisibleItemModel {

        // ── Aktivieren / Deaktivieren ──────────────────────────────────────
        MbSwitch {
            id: enabledSwitch
            name: qsTr("Aktiviert")
            bind: Utils.path(settingsPfx, "/Enabled")
        }

        // ── Status (nur wenn aktiviert) ────────────────────────────────────
        MbItemValue {
            description: qsTr("Status")
            item.bind: Utils.path(bindPfx, "/StatusText")
            show: enabledSwitch.checked
        }

        // ── Konfigurationsfelder ───────────────────────────────────────────
        MbEditBox {
            description: qsTr("Server-Endpunkt")
            helpText: qsTr("z.B. https://pangolin.example.com")
            item.bind: Utils.path(settingsPfx, "/Endpoint")
            maximumLength: 128
            show: enabledSwitch.checked
        }

        MbEditBox {
            description: qsTr("Tunnel-ID")
            helpText: qsTr("ID aus dem Pangolin-Dashboard")
            item.bind: Utils.path(settingsPfx, "/Id")
            maximumLength: 64
            show: enabledSwitch.checked
        }

        MbEditBox {
            description: qsTr("Tunnel-Secret")
            helpText: qsTr("Secret aus dem Pangolin-Dashboard")
            item.bind: Utils.path(settingsPfx, "/Secret")
            maximumLength: 128
            masked: true
            show: enabledSwitch.checked
        }

        // ── Info ───────────────────────────────────────────────────────────
        MbItemValue {
            description: qsTr("Version")
            item.bind: Utils.path(bindPfx, "/Version")
        }
    }
}
