// Newt Tunnel settings page for Venus OS Remote Console & Cerbo display
// Included via PageSettingsGeneral.qml

import QtQuick 2
import com.victron.velib 1.0
import "utils.js" as Utils

MbPage {
    id: root
    title: qsTr("Newt Tunnel")

    property string bindPfx:     "com.victronenergy.newt"
    property string settingsPfx: "com.victronenergy.settings/Settings/Services/Newt"

    model: VisibleItemModel {

        MbSwitch {
            id: enabledSwitch
            name: qsTr("Enabled")
            bind: Utils.path(settingsPfx, "/Enabled")
        }

        MbItemValue {
            description: qsTr("Status")
            item.bind: Utils.path(bindPfx, "/StatusText")
            show: enabledSwitch.checked
        }

        MbEditBox {
            description: qsTr("Server Endpoint")
            item.bind: Utils.path(settingsPfx, "/Endpoint")
            maximumLength: 128
            show: enabledSwitch.checked
        }

        MbEditBox {
            description: qsTr("Tunnel ID")
            item.bind: Utils.path(settingsPfx, "/Id")
            maximumLength: 64
            show: enabledSwitch.checked
        }

        MbEditBox {
            description: qsTr("Tunnel Secret")
            item.bind: Utils.path(settingsPfx, "/Secret")
            maximumLength: 128
            masked: true
            show: enabledSwitch.checked
        }

        MbItemValue {
            description: qsTr("Version")
            item.bind: Utils.path(bindPfx, "/Version")
        }
    }
}
