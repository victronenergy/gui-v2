/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

Page {
	id: root

	required property CanbusProfile canbusProfile

	/* VE.Can and RV-C are mutually exclusive */
	readonly property bool _isRvc: rvcSameUniqueNameUsed.valid
	readonly property bool _isVecan: vecanSameUniqueNameUsed.valid

	CanbusServiceFinder {
		id: canbusService
		gateway: canbusProfile.gateway
	}

	VeQuickItem {
		id: vecanSameUniqueNameUsed
		uid: canbusService.vecanServiceUid ? canbusService.vecanServiceUid + "/Alarms/SameUniqueNameUsed" : ""
		onValueChanged: if (value === 1) uniqueCheck.stopTimer()
	}

	VeQuickItem {
		id: rvcSameUniqueNameUsed
		uid: canbusService.rvcServiceUid ? canbusService.rvcServiceUid + "/Alarms/SameUniqueNameUsed" : ""
		onValueChanged: if (value === 1) uniqueCheck.stopTimer()
	}

	VeQuickItem {
		id: n2kOutEnabled
		uid: canbusService.vecanServiceUid ? canbusService.vecanServiceUid + "/Settings/N2kGatewayEnabled" : ""
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListRadioButtonGroup {
					//% "CAN-bus profile"
					text: qsTrId("settings_canbus_profile")
					dataItem.uid: Services.settings.serviceUid + "/Settings/Canbus/" + canbusProfile.gateway + "/Profile"
					optionModel: canbusProfile.optionModel
				}
			}

			ListItemComponent {
				preferredVisible: root._isVecan || root._isRvc

				ListNavigation {
					text: CommonWords.devices
					onClicked: {
						if (root._isVecan) {
							Global.pageManager.pushPage("/pages/settings/PageSettingsVecanDevices.qml",
									{ serviceUid: canbusService.vecanServiceUid })
						} else if (root._isRvc) {
							Global.pageManager.pushPage("/pages/settings/PageSettingsRvcDevices.qml",
									{ serviceUid: canbusService.rvcServiceUid })
						}
					}
				}
			}

			ListItemComponent {
				preferredVisible: root._isVecan && n2kOutEnabled.valid

				ListSwitch {
					//% "NMEA2000-out"
					text: qsTrId("settings_canbus_nmea2000out")
					valueTrue: 1
					dataItem.value: n2kOutEnabled.value & valueTrue
					onClicked: n2kOutEnabled.setValue(checked ? (n2kOutEnabled.value & ~valueTrue) : (n2kOutEnabled.value | valueTrue))
				}
			}

			ListItemComponent {
				preferredVisible: root._isVecan && n2kOutEnabled.valid && n2kOutEnabled.value & 1

				ListSwitch {
					//% "NMEA2000 outbound alerts"
					text: qsTrId("settings_canbus_nmea2000out_alerts")
					valueTrue: 2
					dataItem.value: n2kOutEnabled.value & valueTrue
					onClicked: n2kOutEnabled.setValue(checked ? (n2kOutEnabled.value & ~valueTrue) : (n2kOutEnabled.value | valueTrue))
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: canbusService.vecanServiceUid ? canbusService.vecanServiceUid + "/Settings/N2kAlertsInEnabled" : "" }
				preferredVisible: root._isVecan && dataItem.valid

				ListSwitch {
					//% "NMEA2000 inbound alerts"
					text: qsTrId("settings_canbus_nmea2000in_alerts")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: canbusService.rvcServiceUid ? canbusService.rvcServiceUid + "/Settings/ReverseCurrent" : "" }
				preferredVisible: root._isRvc && dataItem.valid

				ListSwitch {
					//% "Reverse current polarity"
					text: qsTrId("settings_canbus_rvc_reverse_current_polarity")
					//% "When enabled, the current polarity in the CHARGER_AC_STATUS_1, CHARGER_STATUS_2, INVERTER_AC_STATUS_1, and SOLAR_CONTROLLER_BATTERY_STATUS DGNs is reversed."
					caption: qsTrId("settings_canbus_rvc_reverse_current_polarity_description")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem {
					readonly property string _serviceUid: root._isRvc ? canbusService.rvcServiceUid : canbusService.vecanServiceUid
					uid: _serviceUid ? _serviceUid + "/Settings/VenusUniqueId" : ""
				}
				preferredVisible: (root._isVecan || root._isRvc) && dataItem.valid

				ListSpinBox {
					id: uniqueIdSelector

					//% "Unique identity number selector"
					text: qsTrId("settings_canbus_unique_id_select")
					dataItem: listItemComponent.dataItem
					contentItem: ListItemLoaderLayout {
						text: uniqueIdSelector.text
						label.font: uniqueIdSelector.font
						label.color: uniqueIdSelector.interactive ? Theme.color_font_primary : Theme.color_font_disabled
						loader.sourceComponent: ListItemButton {
							text: uniqueIdSelector.secondaryText
							focusPolicy: Qt.NoFocus
							onClicked: uniqueIdSelector.click()
						}

						CaptionLabel {
							text: root._isVecan
								//% "Above selector sets which block of unique identity numbers to use for the NAME Unique Identity Numbers in the PGN 60928 NAME field. Change only when using multiple GX Devices in one VE.Can network."
								? qsTrId("settings_canbus_unique_id_vecan_description")
								: root._isRvc
									//% "Above selector sets which block of unique identity numbers to use for the serial number in the DGN 60928 ADDRESS_CLAIM field. Change only when using multiple GX Devices in one RV-C network."
									? qsTrId("settings_canbus_unique_id_rvc_description")
									: ""
							visible: text.length > 0
							Layout.fillWidth: true
							Layout.columnSpan: parent.columns
						}
					}

					onSelectorAccepted: {
						//% "Please wait, changing and checking the unique number takes a while"
						Global.showToastNotification(VenusOS.Notification_Info, qsTrId("settings_canbus_unique_id_wait"), 5000)
						uniqueCheck.startCheck(3)
					}
				}
			}

			ListItemComponent {
				id: uniqueCheck

				property bool testDone

				readonly property Timer checkTimer: Timer {
					property int remainingTime

					interval: 1000
					repeat: true
					onTriggered: {
						if (--remainingTime === 0) {
							running = false
							uniqueCheck.testDone = true
						}
					}
				}

				function startCheck(timeout) {
					checkTimer.remainingTime = timeout
					checkTimer.running = true
					testDone = false
				}

				function stopTimer() {
					checkTimer.running = false
				}

				preferredVisible: root._isVecan || root._isRvc

				ListCanbusIdCheckButton {
					secondaryText: uniqueCheck.checkTimer.running
						   ? Utils.secondsToString(uniqueCheck.checkTimer.remainingTime)
						   : CommonWords.check_now
					caption: {
						if (vecanSameUniqueNameUsed.value === 1 || rvcSameUniqueNameUsed.value === 1) {
							//% "There is another device connected with this unique number, please select a new number."
							return qsTrId("settings_canbus_unique_id_conflict")
						} else if ((vecanSameUniqueNameUsed.value === 0 || rvcSameUniqueNameUsed.value === 0) && uniqueCheck.testDone) {
							//% "OK: No other device is connected with this unique number."
							return qsTrId("settings_canbus_unique_id_ok")
						} else {
							return ""
						}
					}

					onClicked: {
						if (root._isRvc) {
							rvcSameUniqueNameUsed.setValue(0)
						} else {
							vecanSameUniqueNameUsed.setValue(0)
						}
						uniqueCheck.startCheck(3)
					}
				}
			}

			ListItemComponent {
				ListNavigation {
					text: CommonWords.network_status
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/PageCanbusStatus.qml",
							{ gateway: canbusProfile.gateway, title: CommonWords.network_status })
					}
				}
			}

			ListItemComponent {
				preferredVisible: canbusProfile.canbusProfile.value === VenusOS.CanBusProfile_CanOpenMotordrive250
						|| canbusProfile.canbusProfile.value === VenusOS.CanBusProfile_CanOpenMotordrive500

				ListNavigation {
					//% "CANopen E-drives"
					text: qsTrId("pagesettingsintegrations_canopenmotordrive")
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/PageSettingsCanOpenMotordrive.qml",
							{ gateway: canbusProfile.gateway, title: text })
					}
				}
			}
		}
	}
}
