/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides a list of settings for a vebus device.
*/
DevicePage {
	id: root

	readonly property bool isMulti: numberOfAcInputs.valid && numberOfAcInputs.value > 0
	readonly property bool chargeInProcess: preferRenewableEnergy.value === 0

	settingsModel: ListItemComponentModel {
		ListItemComponent {
			ListInverterChargerModeButton {
				serviceUid: root.serviceUid
			}
		}

		ListItemComponent {
			ListText {
				text: CommonWords.state
				secondaryText: VenusOS.system_stateToText(stateItem.value)
			}
		}

		ListItemComponent {
			id: mk3firmware
			preferredVisible: mkVersion.value === 1170212 && mk3Update.value === 0

			PrimaryListLabel {
				//% "A new MK3 version is available.\nNOTE: The update might temporarily stop the system."
				text: qsTrId("vebus_mk3_new_version_available")
			}
		}

		ListItemComponent {
			preferredVisible: mk3firmware.effectiveVisible

			ListButton {
				//% "Update the MK3"
				text: qsTrId("vebus_device_update_the_mk3")
				//: Trigger an update action
				//% "Update"
				secondaryText: qsTrId("vebus_device_press_update")
				writeAccessLevel: VenusOS.User_AccessType_User
				onClicked: {
					//% "Updating the MK3, values will reappear after the update is complete"
					Global.showToastNotification(VenusOS.Notification_Info, qsTrId("vebus_device_updating_the_mk3"), 10000)
					mk3Update.setValue(1)
				}
			}
		}

		/*	This shows the current limits for Ac/In/<x>/CurrentLimit.
			Note that gui-v1 instead shows a single current limit based on Ac/ActiveIn/CurrentLimit, which is deprecated in the dbus doco. */
		ListItemComponent {
			preferredVisible: inputSettingsModel.count > 0

			SettingsColumn {
				width: parent ? parent.width : 0

				Repeater {
					model: inputSettingsModel
					delegate: ListCurrentLimitButton {
						required property AcInputSettings inputSettings

						serviceUid: root.serviceUid
						inputNumber: inputSettings.inputNumber
						inputType: inputSettings.inputType
					}
				}
			}
		}

		ListItemComponent {
			preferredVisible: preferRenewableEnergy.value === 2

			ListText {
				//% "Charging the battery to 100%"
				text: qsTrId("vebus_device_charging_to_100")
				//% "In progress"
				secondaryText: qsTrId("vebus_device_in_progress")
			}
		}

		ListItemComponent {
			preferredVisible: preferRenewableEnergy.valid && preferRenewableEnergy.value !== 2

			ListNavigation {
				text: chargeInProcess ? CommonWords.stop_action : CommonWords.start_action
				secondaryText: chargeInProcess ?
								   //% "Charging the battery to 100%"
								   qsTrId("vebus_device_charging_the_battery_to_100")
								 :
								   //% "Charge the battery to 100%"
								   qsTrId("vebus_device_charge_the_battery_to_100")
				onClicked: Global.pageManager.pushPage(newPageComponent)
			}
		}

		ListItemComponent {
			ListQuantity {
				dataItem.uid: root.serviceUid + "/Dc/0/Voltage"
				//% "DC Voltage"
				text: qsTrId("vebus_device_page_dc_voltage")
				unit: VenusOS.Units_Volt_DC
			}
		}

		ListItemComponent {
			ListQuantity {
				dataItem.uid: root.serviceUid + "/Dc/0/Current"
				//% "DC Current"
				text: qsTrId("vebus_device_page_dc_current")
				unit: VenusOS.Units_Amp
			}
		}

		ListItemComponent {
			preferredVisible: root.isMulti

			ListQuantity {
				dataItem.uid: root.serviceUid + "/Soc"
				text: CommonWords.state_of_charge
				unit: VenusOS.Units_Percentage
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/Dc/0/Temperature" }
			preferredVisible: dataItem.valid && root.isMulti

			ListQuantity {
				text: CommonWords.battery_temperature
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			preferredVisible: root.isMulti

			ListActiveAcInput {
				bindPrefix: root.serviceUid
			}
		}

		ListItemComponent {
			VeBusAcIODisplay {
				serviceUid: root.serviceUid
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/MicroGrid/Mode" }
			preferredVisible: dataItem.valid

			ListNavigation {
				//% "Microgrid parameters"
				text: qsTrId("vebus_device_page_microgrid_parameters")
				onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageMicrogrid.qml", { "bindPrefix": root.serviceUid })
			}
		}

		ListItemComponent {
			ListNavigation {
				//% "Advanced"
				text: qsTrId("vebus_device_page_advanced")
				onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageVeBusAdvanced.qml",
													   { "bindPrefix": root.serviceUid,
														   "title": text
													   })
			}
		}

		ListItemComponent {
			ListNavigation {
				text: CommonWords.alarm_status
				onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageVeBusAlarms.qml",
													   {
														   "bindPrefix": root.serviceUid,
														   "isMulti": root.isMulti
													   })
			}
		}

		ListItemComponent {
			ListNavigation {
				text: CommonWords.alarm_setup
				onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageVeBusAlarmSettings.qml",
													   {
														   "title": text,
														   "isMulti": root.isMulti
													   })

			}
		}

		ListItemComponent {
			preferredVisible: bmsMode.valid

			PrimaryListLabel {
				//% "A VE.Bus BMS automatically turns the system off when needed to protect the battery. Controlling the system from the GX device is therefore not possible."
				text: qsTrId("vebus_device_bms_message")
			}
		}

		ListItemComponent {
			preferredVisible: bmsType.value === VenusOS.VeBusDevice_Bms_Type_VeBus && !bmsMode.valid

			PrimaryListLabel {
				//% "A BMS assistant is installed configured for a VE.Bus BMS, but the VE.Bus BMS is not found!"
				text: qsTrId("vebus_device_bms_not_found")
			}
		}

		ListItemComponent {
			preferredVisible: bmsExpected.value === 1

			ListNavigation {
				//% "VE.Bus BMS"
				text: qsTrId("vebus_device_vebus_bms")
				onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageVeBusBms.qml", {
													   "title": text,
													   "bindPrefix": root.serviceUid
												   })
			}
		}

		ListItemComponent {
			showAccessLevel: VenusOS.User_AccessType_Service

			ListNavigation {
				text: CommonWords.ac_sensors
				onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageAcSensors.qml", {
													   "title": text,
													   "bindPrefix": root.serviceUid + "/AcSensor"
												   }
												   )
			}
		}

		ListItemComponent {
			showAccessLevel: VenusOS.User_AccessType_Service

			ListNavigation {
				text: CommonWords.debug
				onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageVeBusDebug.qml", {
													   "title": text,
													   "bindPrefix": root.serviceUid
												   }
												   )
			}
		}
	}

	extraDeviceInfo: SettingsColumn {
		width: parent?.width ?? 0
		preferredVisible: deviceInfoModel.count > 0

		Repeater {
			model: VeBusDeviceInfoModel { id: deviceInfoModel }

			ListText {
				text: displayText
				dataItem.uid: root.serviceUid + pathSuffix
			}
		}

		ListNavigation {
			//% "Serial numbers"
			text: qsTrId("vebus_device_serial_numbers")
			onClicked: {
				Global.pageManager.pushPage("/pages/vebusdevice/PageVeBusSerialNumbers.qml", {
					//% "Serial numbers"
					"title": qsTrId("vebus_device_serial_numbers"),
					"bindPrefix": root.serviceUid
				})
			}
		}
	}

	Component {
		id: newPageComponent

		Page {
			//% "The system will return to normal operation, prioritising renewable energy.\nDo you want to continue?"
			readonly property string returnToNormal: qsTrId("vebus_device_return_to_normal_operation")

			//% "Charge battery"
			title: qsTrId("page_vebus_charge_battery")

			GradientListView {

				Timer {
					id: popTimer

					interval: Theme.animation_settings_radioButtonPage_autoClose_duration
					onTriggered: Global.pageManager.popPage()
				}

				model: ListItemComponentModel {
					ListItemComponent {
						ListText {
							text: {
								var message = ""
								if (firmwareVersion.value < 0x506) { // Partial support S&W support
									message = !chargeInProcess
											? //% "Shore power will be used when available and the \"Solar & wind priority\" option will be ignored.\nDo you want to continue?"
											  qsTrId("vebus_device_use_shore_power")
											: returnToNormal
								} else {
									message = !chargeInProcess
											? //% "Shore power will be used to complete a full battery charge for one time.\nAfter the charging process is complete, the system will return to normal operation, prioritising solar and wind energy.\nDo you want to continue?"
											  qsTrId("ebus_device_use_shore_power_once")
											: returnToNormal
								}
								return message
							}
						}
					}

					ListItemComponent {
						ListButton {
							secondaryText: CommonWords.yes
							onClicked: {
								preferRenewableEnergy.setValue(chargeInProcess ? 1 : 0)
								popTimer.restart()
							}
						}
					}

					ListItemComponent {
						ListButton {
							secondaryText: CommonWords.no
							onClicked: popTimer.restart()
						}
					}
				}
			}
		}
	}

	AcInputSettingsModel {
		id: inputSettingsModel
		serviceUid: root.serviceUid
	}

	VeQuickItem {
		id: numberOfAcInputs
		uid: root.serviceUid + "/Ac/NumberOfAcInputs"
	}

	VeQuickItem {
		id: bmsMode

		uid: root.serviceUid + "/Devices/Bms/Version"
	}

	VeQuickItem {
		id: bmsType

		uid: root.serviceUid + "/Bms/BmsType"
	}

	VeQuickItem {
		id: bmsExpected

		uid: root.serviceUid + "/Bms/BmsExpected"
	}

	VeQuickItem {
		id: mkVersion

		uid: root.serviceUid + "/Interfaces/Mk2/Version"
	}

	VeQuickItem {
		id: mk3Update

		uid: Services.settings.serviceUid + "/Settings/Vebus/AllowMk3Fw212Update"
	}

	VeQuickItem {
		id: preferRenewableEnergy

		uid: root.serviceUid + "/Dc/0/PreferRenewableEnergy"
	}

	VeQuickItem {
		id: firmwareVersion
		uid: root.serviceUid + "/FirmwareVersion"
	}

	VeQuickItem {
		id: stateItem
		uid: root.serviceUid + "/State"
	}
}
