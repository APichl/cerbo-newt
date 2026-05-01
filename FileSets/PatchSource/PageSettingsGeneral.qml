import QtQuick 2
import com.victron.velib 1.0
import "utils.js" as Utils

MbPage
{
	id: root
	property string bindPrefix: "com.victronenergy.settings"

	model: VisibleItemModel {
		MbItemOptions {
			id: accessLevelSelect
			description: qsTr("Access level")
			bind: Utils.path(bindPrefix, "/Settings/System/AccessLevel")
			magicKeys: true
			writeAccessLevel: User.AccessUser
			possibleValues: [
				MbOption { description: qsTr("User"); value: User.AccessUser; password: "ZZZ" },
				MbOption { description: qsTr("User & Installer"); value: User.AccessInstaller; password: "ZZZ" },
				MbOption { description: qsTr("Superuser"); value: User.AccessSuperUser; readonly: true },
				MbOption { description: qsTr("Service"); value: User.AccessService; readonly: true }
			]

			// touch version to get super user
			property bool pulledDown: listview.contentY < -60
			Timer {
				running: accessLevelSelect.pulledDown
				interval: 5000
				onTriggered: if (user.accessLevel >= User.AccessInstaller) accessLevelSelect.item.setValue(User.AccessSuperUser)
			}

			// change to super user mode if the right button is pressed for a while
			property int repeatCount
			onFocusChanged: repeatCount = 0

			function open() {
				if (user.accessLevel >= User.AccessInstaller && ++repeatCount > 60) {
					if (accessLevelSelect.value !== User.AccessSuperUser)
						accessLevelSelect.item.setValue(User.AccessSuperUser)
					repeatCount = 0
				}
			}
		}

		MbItemOptions {
			id: securityProfile

			property int newProfile
			property string newPassword
			property MbPage startPage

			Timer {
				id: replyTimeout
				interval: 10000
				onTriggered: securityProfile.errored("Timeout")
			}

			property VBusItem securityApi: VBusItem {
				bind: Utils.path("com.victronenergy.platform/Security/Api")
				sensitive: true
				onSetValueResult: (ev) => {
					replyTimeout.stop();
					if (ev.isError())
						securityProfile.errored(qsTr("An error occured while changing the security profile ") + ev.errorMsg());
					else
						securityProfile.handled();
				}
			}

			description: qsTr("Local Network Security Profile")
			bind: Utils.path(bindPrefix, "/Settings/System/SecurityProfile")
			possibleValues: [
				MbOption { description: qsTr("Secured"); value: VePlatform.SecurityProfileSecured },
				MbOption { description: qsTr("Weak"); value: VePlatform.SecurityProfileWeak },
				MbOption { description: qsTr("Unsecured"); value: VePlatform.SecurityProfileUnsecured },
				MbOption { description: qsTr("Please select..."); value: VePlatform.SecurityProfileIndeterminate }
			]

			Component {
				id: securePage1

				MbPageOptions {
					id: options

					property VBusItem level: VBusItem { bind: Utils.path(bindPrefix, "/Settings/System/SecurityProfile") }

					title: qsTr("Select security profile")
					selectedValue: level.valid ? level.value : 0

					possibleValues: [
						MbOption { description: qsTr("Secured"); value: VePlatform.SecurityProfileSecured  },
						MbOption { description: qsTr("Weak"); value: VePlatform.SecurityProfileWeak },
						MbOption { description: qsTr("Unsecured"); value: VePlatform.SecurityProfileUnsecured }
					]

					footer: MbItemText {
						wrapMode: Text.WordWrap
						text: (
							currentValue === VePlatform.SecurityProfileSecured ?
								qsTr("Secured: Password protected and the network communication is encrypted") :
							currentValue === VePlatform.SecurityProfileWeak ?
								qsTr("Weak: Password protected, but the network communication is not encrypted") :
							currentValue === VePlatform.SecurityProfileUnsecured ?
								qsTr("Unsecured: No password and the network communication is not encrypted") : ""
						)
						backgroundColor: "#ffffe0"
						mbStyle {
							textColor: "black"
							textColorSelected: "black"
						}
					}
					onOptionSelected: {
						securityProfile.newProfile = selectedValue
						securityProfile.askPassword(isMouse)
					}
				}
			}

			Component {
				id: securePage2

				MbPage {
					property bool isMouse

					title: "Set password"
					model: VisibleItemModel {
						MbEditBox {
							description: qsTr("Enter a password")
							onEditDone: (newValue) => {
								if (newValue.length < 8) {
									toast.createToast("The password must be at least 8 characters long")
									edit(isMouse)
								} else {
									securityProfile.newPassword = newValue
									next()
								}
							}

							Component.onCompleted: {
								edit(isMouse)
							}
						}
					}
					pageToolbarHandler: ToolbarHandler {
						leftIcon: "icon-statusbar-left-arrow"

						function leftAction(isMouse)
						{
							if (state !== "closing")
								pageStack.pop()
						}
					}

					function next()
					{
						securityProfile.confirm()
					}
				}
			}

			Component {
				id: confirmationPage

				MbPage {
					model: VisibleItemModel {
						MbItemText {
							// How to make this clear? The http:// version will no longer work in Secure mode...
							property string httpsWarn: securityProfile.newProfile === VePlatform.SecurityProfileSecured ?
														"\n\n" + qsTr("When reconnecting to Remote Console on LAN make sure https:// is used.") :
														""
							text: qsTr("NOTE: The Security Profile will be changed, which will disconnect Remote Console on LAN.") + httpsWarn
							wrapMode: Text.WordWrap

							onClicked: next()
						}
					}

					toolbarHandler: ToolbarHandler {
						rightIcon: "icon-toolbar-ok"

						function rightAction(isMouse)
						{
							next()
						}
					}

					function next()
					{
						securityProfile.save()
					}
				}
			}

			Component {
				id: securePageConfirmation

				MbPage {
					title: qsTr("Security level set")

					model: VisibleItemModel {
						MbItemText {
							horizontalAlignment: Text.AlignLeft
							wrapMode: Text.WordWrap
							text: "<b>" + qsTr("The new security profile is '%1'").arg(Utils.securityProfileName(securityProfile.newProfile)) + "</b><BR><BR>" +
									( securityProfile.newPassword ?
										" · " + qsTr("Local network services are password protected") :
										" · " + qsTr("Local network services do not need a password")
									) + "<BR>" +
									( securityProfile.newProfile === VePlatform.SecurityProfileSecured ?
										" · " + qsTr("Network communication is encrypted (TLS / https only)") + "<BR>" +
										" · " + qsTr("A secure connection with VRM is required") + "<BR>" +
										" · " + qsTr("Insecure settings cannot be enabled") + "<BR>" :
										" · " + qsTr("Unencrypted access to local websites is enabled as well (http and https)")
									)

							onClicked: securityProfile.done()
						}
					}
					toolbarHandler: ToolbarHandler {
						rightIcon: "icon-toolbar-ok"

						function rightAction(isMouse)
						{
							securityProfile.done()
						}
					}
				}
			}

			Component {
				id: securePageError

				MbPage {
					title: qsTr("Changing the security level failed")
					property string errorMsg

					model: VisibleItemModel {
						MbItemText {
							horizontalAlignment: Text.AlignLeft
							wrapMode: Text.WordWrap
							text: "<b>" + qsTr("An error occured") + "</b><BR>" + errorMsg
							onClicked: securityProfile.done()
						}
					}
					toolbarHandler: ToolbarHandler {
						rightIcon: "icon-toolbar-ok"

						function rightAction(isMouse)
						{
							securityProfile.done()
						}
					}
				}
			}

			function edit()
			{
				startPage = pageStack.currentItem
				pageStack.push(securePage1)
			}

			function askPassword(isMouse)
			{
				if (securityProfile.newProfile === VePlatform.SecurityProfileUnsecured) {
					securityProfile.newPassword = ""
					confirm()
					return
				}

				var properties = {isMouse: isMouse }
				pageStack.push(securePage2, properties)
			}

			function confirm()
			{
				if (securityProfile.item.value !== securityProfile.newProfile)
					pageStack.push(confirmationPage, {})
				else
					save()
			}

			function save()
			{
				// NOTE: this restarts the webserver when changed and logs out existing users.
				var object = {"SetPassword": securityProfile.newPassword, "SetSecurityProfile": securityProfile.newProfile}
				var json = JSON.stringify(object)
				let ret = securityApi.setValue(json);
				if (ret < 0) {
					errored("SetValue failed (" + ret + ")")
				} else {
					replyTimeout.start();
				}
			}

			function errored(errorMsg) {
				console.log("error: " + errorMsg);
				pageStack.push(securePageError, {"errorMsg": errorMsg})
			}

			function handled()
			{
				console.log("security profile handled");
				pageStack.push(securePageConfirmation, {})
			}

			function done()
			{
				pageStack.pop(startPage)
			}
		}

		MbEditBox {
			description: "Set root password"
			showAccessLevel: User.AccessSuperUser
			onEditDone: newValue => {
				if (newValue.length < 6) {
					toast.createToast("Please enter at least 6 characters")
				} else {
					toast.createToast(vePlatform.setRootPassword(newValue))
					item.value = ""
				}
			}
		}

		MbSwitch {
			name: qsTr("SSH on LAN")
			showAccessLevel: User.AccessSuperUser
			bind: "com.victronenergy.settings/Settings/System/SSHLocal"
		}

		MbSwitch {
			id: remoteSupportOnOff
			name: qsTr("Remote support")
			bind: "com.victronenergy.settings/Settings/System/RemoteSupport"
		}

		MbItemValue {
			description: qsTr("Remote support tunnel")
			item.value: remotePort.item.valid && remotePort.item.value !== 0 ? qsTr("Online") : qsTr("Offline")
			show: remoteSupportOnOff.item.value === 1
		}

		MbItemValue {
			id: remotePort
			description: qsTr("Remote support IP and port")
			item.bind: "com.victronenergy.settings/Settings/System/RemoteSupportIpAndPort"
			show: remoteSupportOnOff.item.value === 1
		}

		////// added for newt tunnel
		MbSubMenu {
			description: qsTr("Newt Tunnel")
			subpage: Component { PageSettingsNewt {} }
		}

		MbOK {
			id: reboot
			description: qsTr("Reboot?")
			writeAccessLevel: User.AccessUser
			onClicked: {
				toast.createToast(qsTr("Rebooting..."), 10000, "icon-restart-active")
				vePlatform.reboot()
			}
		}

		MbSwitch {
			property VBusItem hasBuzzer: VBusItem {bind: "com.victronenergy.system/Buzzer/State"}
			name: qsTr("Audible alarm")
			bind: Utils.path(bindPrefix, "/Settings/Alarm/Audible")
			show: hasBuzzer.valid
		}

		MbSwitch {
			name: qsTr("Enable status LEDs")
			bind: Utils.path(bindPrefix, "/Settings/LEDs/Enable")
			show: item.valid
		}

		MbItemOptions {
			id: demoOnOff
			description: qsTr("Demo mode")
			bind: Utils.path(bindPrefix, "/Settings/Gui/DemoMode")
			possibleValues: [
				MbOption { description: qsTr("Disabled"); value: 0 },
				MbOption { description: qsTr("ESS demo"); value: 1 },
				MbOption { description: qsTr("Boat/Motorhome demo 1"); value: 2 },
				MbOption { description: qsTr("Boat/Motorhome demo 2"); value: 3 }
			]
		}

		MbItemText {
			text: qsTr("Starting demo mode will change some settings and the user interface will be unresponsive for a moment.")
			wrapMode: Text.WordWrap
		}
	}
}
