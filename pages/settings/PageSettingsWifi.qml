/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.impl as CP
import Victron.VenusOS

Page {
	id: root

	required property NetworkServices ethernetNetworkServices

	VeQuickItem {
		id: scanItem
		uid: Services.platform.serviceUid +  "/Network/Wifi/Scan"
	}

	WifiModel {
		id: wifiModel
	}

	GradientListView {
		id: settingsListView

		model: SortedWifiModel {
			sourceModel: wifiModel
		}

		header: SettingsColumn {
			width: parent.width

			SettingsListHeader {
				//% "Access point"
				text: qsTrId("settings_wifi_access_point")
			}

			ListSwitch {
				//% "Create access point"
				text: qsTrId("settings_wifi_create_ap")
				checked: accessPoint.value === 1
				preferredVisible: accessPoint.valid
				writeAccessLevel: VenusOS.User_AccessType_User
				onClicked: {
					if (checked) {
						Global.dialogLayer.open(confirmApDialogComponent)
					} else {
						accessPoint.setValue(1)
					}
				}

				VeQuickItem {
					id: accessPoint
					uid: Services.platform.serviceUid + "/Services/AccessPoint/Enabled"
				}

				Component {
					id: confirmApDialogComponent

					ModalWarningDialog {
						dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
						//% "Disable access point"
						title: qsTrId("settings_wifi_disable_ap")
						//% "Are you sure that you want to disable the access point?"
						description: qsTrId("settings_wifi_disable_ap_are_you_sure")

						onAccepted: {
							accessPoint.setValue(0)
						}
					}
				}
			}

			ListSetting {
				id: accessPointPassword

				topPadding: Theme.screenSize === Theme.Portrait ? topInset + Theme.geometry_listItem_content_verticalMargin : 0
				bottomPadding: Theme.screenSize === Theme.Portrait ? topInset + Theme.geometry_listItem_content_verticalMargin : 0
				preferredVisible: accessPoint.valid

				contentItem: GridLayout {
					columns: Theme.screenSize === Theme.Portrait ? 2 : 3
					rows: Theme.screenSize === Theme.Portrait ? 2 : 1
					columnSpacing: accessPointPassword.spacing
					rowSpacing: Theme.geometry_listItem_content_verticalMargin // not needed, there is padding below the primary label already

					Label {
						//% "Access point password"
						text: qsTrId("settings_wifi_access_point_password")
						textFormat: accessPointPassword.textFormat
						font: accessPointPassword.font
						wrapMode: Text.Wrap

						Layout.fillWidth: true
						Layout.columnSpan: Theme.screenSize === Theme.Portrait ? 2 : 1
					}

					TextValidationField {
						id: accessPointPasswordField

						text: accessPointDataItem.value ?? ""
						validateOnFocusLost: false // don't validate until 'Confirm' is clicked
						placeholderText: CommonWords.enter_password
						flickable: settingsListView
						validateInput: function() {
							const length = text.length
							if ((length > 0 && length < 10) || length > 63) {
								//% "Password length must be either 0 or between 10 and 63 characters long"
								return Utils.validationResult(VenusOS.InputValidation_Result_Error, qsTrId("page_settings_wifi_invalid_password"))
							}
							//% "Password updated"
							return Utils.validationResult(VenusOS.Notification_Info, qsTrId("page_settings_wifi_password_updated"))
						}
						onInputValidated: {
							accessPointDataItem.setValue(text)
						}

						Layout.fillWidth: true
						Layout.minimumWidth: Theme.geometry_listItem_textField_minimumWidth
						Layout.maximumWidth: Theme.screenSize === Theme.Portrait ? -1 : Theme.geometry_listItem_textField_maximumWidth

						VeQuickItem {
							id: accessPointDataItem
							uid: Services.settings.serviceUid + "/Settings/Services/AccessPointPassword"
						}
					}

					ListItemButton {
						text: CommonWords.confirm
						focusPolicy: Qt.NoFocus
						onClicked: accessPointPasswordField.runValidation(VenusOS.InputValidation_ValidateAndSave)
					}
				}

				Keys.onSpacePressed: accessPointPasswordField.focus = true
			}

			SettingsListHeader {
				text: CommonWords.settings
			}

			ListSwitch {
				id: wifiGatewayEnabled
				//% "Allow using WiFi for internet access"
				text: qsTrId("settings_tcpip_wifi_gateway_enabled")
				dataItem.uid: Services.platform.serviceUid + "/Network/Wifi/GatewayEnabled"
				writeAccessLevel: VenusOS.User_AccessType_User
				valueTrue: true
				valueFalse: false
				updateDataOnClick: false

				onClicked: {
					if (!wifiGatewayEnabled.checked) {
						wifiGatewayEnabled.toggleDataValue()
					} else {
						Global.dialogLayer.open(disableWiFiGatewayComponent)
					}
				}

				Component {
					id: disableWiFiGatewayComponent

					ModalWarningDialog {
						dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
						//% "Disable internet access over WiFi?"
						title: qsTrId("settings_tcpip_disable_wifi_gateway")
						//% "This will disconnect the device from VRM, unless it can connect to VRM over ethernet. Are you sure that you want to disable internet access over WiFi?"
						description: qsTrId("settings_tcpip_disable_wifi_gateway_confirm")
						onAccepted: wifiGatewayEnabled.toggleDataValue()
					}
				}
			}

			SettingsListHeader {
				//% "Wi-Fi networks"
				text: qsTrId("settings_wifi_networks")
				preferredVisible: scanItem.valid && accessPoint.valid
			}

			PrimaryListLabel {
				preferredVisible: settingsListView.count === 0
				text: wifiModel.valid
						//% "No access points"
					  ? qsTrId("settings_wifi_no_access_points")
						//% "No Wi-Fi adapter connected"
					  : qsTrId("settings_wifi_no_wifi_adapter_connected")
			}
		}

		delegate: ListNavigation {
			id: accessPointDelegate

			//% "[Hidden]"
			text: model.network ? model.network : qsTrId("settings_tcpip_hidden")
			secondaryText: Utils.connmanServiceState(model.state)

			// Move the text and arrow icon to the right of the checkmark icon space
			leftPadding: leftInset + 2*spacing + Theme.geometry_icon_size_medium

			CP.ColorImage {
				anchors {
					left: parent.left
					leftMargin: accessPointDelegate.leftInset + accessPointDelegate.spacing
					verticalCenter: parent.verticalCenter
				}
				source: "qrc:/images/icon_checkmark_32.svg"
				color: Theme.color_success
				visible: model.favorite
			}

			onClicked: Global.pageManager.pushPage(wifiPointComponent, { title: text, service: model.service })

			Component {
				id: wifiPointComponent

				PageSettingsTcpIp {
					tech: "wifi"
					ethernetNetworkServices: root.ethernetNetworkServices
				}
			}
		}
	}

	Timer {
		id: scanTimer
		interval: 10000
		running: Global.timersEnabled
		repeat: true
		triggeredOnStart: true
		onTriggered: scanItem.setValue(1)
	}

	// This timer is added because when a wifi service is in failure, it will only leave this
	// state when a user presses connect or when the service is removed because wpa_supplicant
	// did not see the service for 3 minutes. This will not happen while we continue to scan
	// every 10 seconds, but the scanning does make sense while we are in this menu. So it
	// was decided to exit this menu when a user did nothing for 5 minutes. In the end,
	// this will result in a removal of a service in failure with a possible automatic
	// reconnect when the service is seen again because of the automatic scan by connman.
	Timer {
		id: exitMenuTimer
		interval: 5 * 60 * 1000
		running: scanTimer.running
		repeat: false
		triggeredOnStart: false
		onTriggered: {
			Global.pageManager.popPage()
		}
	}

	MouseArea {
		anchors.fill: parent
		onPressed: function(mouse) {
			if (exitMenuTimer.running) {
				exitMenuTimer.restart()
			}
			mouse.accepted = false
		}
	}
}
