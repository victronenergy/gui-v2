/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides a list of settings for a battery device.
*/
DevicePage {
	id: root

	readonly property bool isFiamm48TL: productId.value === ProductInfo.ProductId_Battery_Fiamm48TL
	readonly property bool isParallelBms: nrOfBmses.dataItem.valid

	settingsModel: ListItemComponentModel {
		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Mode" }
			preferredVisible: dataItem.valid

			ListRadioButtonGroup {
				text: CommonWords.switch_mode
				dataItem: listItemComponent.dataItem
				optionModel: [
					{ display: CommonWords.off, value: 4, readOnly: true },
					{ display: CommonWords.standby, value: 0xfc },
					{ display: CommonWords.on, value: 3 },
				]
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/State" }
			preferredVisible: dataItem.valid

			ListText {
				text: CommonWords.state
				dataItem: listItemComponent.dataItem
				secondaryText: {
					if (!dataItem.valid) {
						return ""
					}
					if (dataItem.value >= 0 && dataItem.value <= 8) {
						//% "Initialising"
						return qsTrId("devicelist_battery_initializing")
					}
					switch (dataItem.value) {
					case VenusOS.Battery_State_Running:
						return CommonWords.running_status
					case VenusOS.Battery_State_Error:
						return CommonWords.error
					// case Battery_State_Unknown is omitted
					case VenusOS.Battery_State_Shutdown:
						//: Status is 'Shutdown'
						//% "Shutdown"
						return qsTrId("devicelist_battery_shutdown")
					case VenusOS.Battery_State_Updating:
						//: Status is 'Updating'
						//% "Updating"
						return qsTrId("devicelist_battery_updating")
					case VenusOS.Battery_State_Standby:
						return CommonWords.standby
					case VenusOS.Battery_State_GoingToRun:
						//: Status is 'Going to run'
						//% "Going to run"
						return qsTrId("devicelist_battery_going_to_run")
					case VenusOS.Battery_State_Precharging:
						//: Status is 'Pre-Charging'
						//% "Pre-charging"
						return qsTrId("devicelist_battery_pre_charging")
					case VenusOS.Battery_State_ContactorCheck:
						//: Status is 'Contactor check'
						//% "Contactor check"
						return qsTrId("devicelist_battery_contactor_check")
					case VenusOS.Battery_State_Pending:
						return CommonWords.pending
					default:
						return ""
					}
				}
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/ErrorCode" }
			preferredVisible: dataItem.valid

			ListText {
				text: CommonWords.error
				dataItem: listItemComponent.dataItem
				secondaryText: BmsError.description(dataItem.value)
			}
		}

		ListItemComponent {
			preferredVisible: errorComm.valid || errorVoltage.valid || errorNrOfBatteries.valid || errorInvalidConfig.valid

			ListText {
				//% "Battery bank error"
				text: qsTrId("battery_bank_error")
				secondaryText: {
					if (errorComm.valid && errorComm.value) {
						//% "Communication error"
						return qsTrId("battery_bank_error_communication")
					} else if (errorVoltage.valid && errorVoltage.value) {
						//% "Battery voltage not supported"
						return qsTrId("battery_bank_error_voltage_not_supported")
					} else if (errorNrOfBatteries.valid && errorNrOfBatteries.value) {
						//% "Incorrect number of batteries"
						return qsTrId("battery_bank_error_incorrect_number_of_batteries")
					} else if (errorInvalidConfig.valid && errorInvalidConfig.value) {
						//% "Invalid battery configuration"
						return qsTrId("battery_bank_error_invalid_configuration")
					} else {
						return CommonWords.none_errors
					}
				}
			}
		}

		ListItemComponent {
			ListQuantityGroup {
				text: CommonWords.battery
				model: QuantityObjectModel {
					QuantityObject { object: batteryVoltage; unit: VenusOS.Units_Volt_DC }
					QuantityObject { object: batteryCurrent; unit: VenusOS.Units_Amp }
					QuantityObject { object: batteryPower; unit: VenusOS.Units_Watt }
				}

				VeQuickItem {
					id: batteryCurrent
					uid: root.serviceUid + "/Dc/0/Current"
				}

				VeQuickItem {
					id: batteryPower
					uid: root.serviceUid + "/Dc/0/Power"
				}
			}
		}

		ListItemComponent {
			preferredVisible: root.isParallelBms

			ListQuantity {
				//% "Total capacity"
				text: qsTrId("devicelist_battery_total_capacity")
				dataItem.uid: root.serviceUid + "/Capacity"
				unit: VenusOS.Units_AmpHour
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/State" }
			preferredVisible: !root.isParallelBms && dataItem.value === VenusOS.Battery_State_Pending

			ListQuantity {
				readonly property VeQuickItem _n2kDeviceInstance: VeQuickItem {
					uid: root.serviceUid + "/N2kDeviceInstance"
				}

				//% "System voltage"
				text: qsTrId("devicelist_battery_system_voltage")
				dataItem.uid: BackendConnection.serviceUidFromName("com.victronenergy.battery.lynxparallel" + _n2kDeviceInstance.value, _n2kDeviceInstance.value) + "/Dc/0/Voltage"
				unit: VenusOS.Units_Volt_DC
			}
		}

		ListItemComponent {
			id: nrOfBmses
			dataItem: VeQuickItem { uid: root.serviceUid + "/NumberOfBmses" }
			preferredVisible: root.isParallelBms

			ListText {
				//% "Number of BMSes"
				text: qsTrId("devicelist_battery_number_of_bmses")
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			ListQuantity {
				text: CommonWords.state_of_charge
				dataItem.uid: root.serviceUid + "/Soc"
				unit: VenusOS.Units_Percentage
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Soh" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "State of health"
				text: qsTrId("battery_state_of_health")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_Percentage
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/Dc/0/Temperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				text: CommonWords.battery_temperature
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/AirTemperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Air temperature"
				text: qsTrId("battery_air_temp")
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Dc/1/Voltage" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Starter voltage"
				text: qsTrId("battery_starter_voltage")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_Volt_DC
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/BusVoltage" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Bus voltage"
				text: qsTrId("battery_bus_voltage")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_Volt_DC
			}
		}

		ListItemComponent {
			preferredVisible: midVoltage.valid

			ListQuantity {
				//% "Top section voltage"
				text: qsTrId("battery_top_section_voltage")
				value: midVoltage.valid && batteryVoltage.valid ? batteryVoltage.value - midVoltage.value : NaN
				unit: VenusOS.Units_Volt_DC
			}
		}

		ListItemComponent {
			preferredVisible: midVoltage.valid

			ListQuantity {
				//% "Bottom section voltage"
				text: qsTrId("battery_bottom_section_voltage")
				value: midVoltage.value === undefined ? NaN : midVoltage.value
				unit: VenusOS.Units_Volt_DC
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Dc/0/MidVoltageDeviation" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Mid-point deviation"
				text: qsTrId("battery_mid_point_deviation")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_Percentage
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/ConsumedAmphours" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Consumed AmpHours"
				text: qsTrId("battery_consumed_amphours")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_AmpHour
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/BussVoltage" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Bus voltage"
				text: qsTrId("battery_buss_voltage")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_Volt_DC
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/TimeToGo" }
			preferredVisible: dataItem.seen

			ListText {
				//% "Time-to-go"
				text: qsTrId("battery_time_to_go")
				dataItem: listItemComponent.dataItem
				secondaryText: Utils.secondsToString(dataItem.value)
			}
		}

		ListItemComponent {
			ListRelayState {
				dataItem.uid: root.serviceUid + "/Relay/0/State"
			}
		}

		ListItemComponent {
			ListAlarmState {
				dataItem.uid: root.serviceUid + "/Alarms/Alarm"
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Battery/Request/Id" }
			preferredVisible: dataItem.valid

			ListNavigation {
				//% "Individual battery info"
				text: qsTrId("battery_individual_info")
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageLynxIonBatteryInfo.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			preferredVisible: batteryDetails.hasAllowedItem

			ListNavigation {
				//% "Details"
				text: qsTrId("battery_details")
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageBatteryDetails.qml",
							{ "title": text, "bindPrefix": root.serviceUid, "details": batteryDetails })
				}
			}
		}

		ListItemComponent {
			preferredVisible: !root.isParallelBms && alarmModel.rowCount > 0

			ListNavigation {
				text: CommonWords.alarms
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageBatteryAlarms.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			preferredVisible: moduleAlarmModel.rowCount > 0

			ListNavigation {
				//% "Module level alarms"
				text: qsTrId("battery_module_level_alarms")
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageBatteryModuleAlarms.qml",
							{ "title": text, "bindPrefix": root.serviceUid, alarmModel: moduleAlarmModel })
				}
			}
		}

		ListItemComponent {
			preferredVisible: !isFiamm48TL && batteryHistory.hasAllowedItem

			ListNavigation {
				text: CommonWords.history
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageBatteryHistory.qml",
							{ "title": text, "bindPrefix": root.serviceUid, "history": batteryHistory })
				}
			}
		}

		ListItemComponent {
			preferredVisible: hasSettings.value === 1

			ListNavigation {
				text: CommonWords.settings
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageBatterySettings.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Diagnostics/LastErrors/1/Error" }
			preferredVisible: dataItem.valid

			ListNavigation {
				text: CommonWords.diagnostics
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageLynxIonDiagnostics.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			preferredVisible: isFiamm48TL

			ListNavigation {
				text: CommonWords.diagnostics
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/Page48TlDiagnostics.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/NrOfDistributors" }
			preferredVisible: dataItem.valid && dataItem.value > 0

			ListNavigation {
				//% "Fuses"
				text: qsTrId("battery_settings_fuses")
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageLynxDistributorList.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Io/AllowToCharge" }
			preferredVisible: dataItem.valid

			ListNavigation {
				//% "IO"
				text: qsTrId("battery_settings_io")
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageLynxIonIo.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid +"/System/NrOfBatteries" }
			preferredVisible: dataItem.valid

			ListNavigation {
				//% "System"
				text: qsTrId("battery_settings_system")
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageLynxIonSystem.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			readonly property VeQuickItem cvl: VeQuickItem { uid: root.serviceUid + "/Info/MaxChargeVoltage" }
			readonly property VeQuickItem ccl: VeQuickItem { uid: root.serviceUid + "/Info/MaxChargeCurrent" }
			readonly property VeQuickItem dcl: VeQuickItem { uid: root.serviceUid + "/Info/MaxDischargeCurrent" }

			preferredVisible: cvl.valid || ccl.valid || dcl.valid

			ListNavigation {
				//% "Parameters"
				text: qsTrId("battery_settings_parameters")
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/battery/PageBatteryParameters.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Redetect" }
			preferredVisible: dataItem.valid

			ListButton {
				//% "Redetect battery"
				text: qsTrId("battery_redetect_battery")
				secondaryText: CommonWords.redetect
				interactive: listItemComponent.dataItem.value === 0
				writeAccessLevel: VenusOS.User_AccessType_User
				onClicked: {
					listItemComponent.dataItem.setValue(1)
					//% "Redetecting the battery may take up time 60 seconds. Meanwhile the name of the battery may be incorrect."
					Global.showToastNotification(VenusOS.Notification_Info, qsTrId("battery_redetecting_the_battery_note"), 10000)
				}
			}
		}
	}

	VeQuickItem {
		id: midVoltage
		uid: root.serviceUid + "/Dc/0/MidVoltage"
	}

	VeQuickItem {
		id: batteryVoltage
		uid: root.serviceUid + "/Dc/0/Voltage"
	}

	VeQuickItem {
		id: productId
		uid: root.serviceUid + "/ProductId"
	}

	VeQuickItem {
		id: hasSettings
		uid: root.serviceUid + "/Settings/HasSettings"
	}

	VeQuickItem {
		id: errorComm
		uid: root.serviceUid + "/Errors/SmartLithium/Communication"
	}

	VeQuickItem {
		id: errorVoltage
		uid: root.serviceUid + "/Errors/SmartLithium/Voltage"
	}

	VeQuickItem {
		id: errorNrOfBatteries
		uid: root.serviceUid + "/Errors/SmartLithium/NrOfBatteries"
	}

	VeQuickItem {
		id: errorInvalidConfig
		uid: root.serviceUid + "/Errors/SmartLithium/InvalidConfiguration"
	}

	BatteryDetails {
		id: batteryDetails
		bindPrefix: root.serviceUid
	}

	BatteryHistory {
		id: batteryHistory
		bindPrefix: root.serviceUid
	}

	VeQItemSortTableModel {
		id: alarmModel

		filterFlags: VeQItemSortTableModel.FilterInvalid
		model: VeQItemTableModel {
			uids: [root.serviceUid + "/Alarms"]
		}
	}

	VeQItemSortTableModel {
		id: moduleAlarmModel

		filterRegExp: "\/Module[0-9]\/Id$"
		filterFlags: VeQItemSortTableModel.FilterExcludesValue | VeQItemSortTableModel.FilterInvalid
		filterExcludedValue: ""
		model: VeQItemTableModel {
			uids: [root.serviceUid + "/Diagnostics"]
		}
	}
}
