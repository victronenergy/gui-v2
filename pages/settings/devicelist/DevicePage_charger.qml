/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides a list of settings for a charger device.
*/
DevicePage {
	id: root

	settingsModel: ListItemComponentModel {
		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Mode" }
			preferredVisible: dataItem.valid

			ListSwitch {
				text: CommonWords.switch_mode
				valueTrue: 1
				valueFalse: 4
				writeAccessLevel: VenusOS.User_AccessType_User
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			ListText {
				text: CommonWords.state
				secondaryText: VenusOS.system_stateToText(dataItem.value)
				dataItem.uid: root.serviceUid + "/State"
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Ac/In/CurrentLimit" }
			preferredVisible: dataItem.valid

			ListSpinBox {
				text: CommonWords.input_current_limit
				writeAccessLevel: VenusOS.User_AccessType_User
				suffix: Units.defaultUnitString(VenusOS.Units_Amp)
				stepSize: 0.1
				decimals: 1
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			SettingsColumn {
				width: parent ? parent.width : 0

				Repeater {
					model: nrOfOutputs.value || 1
					delegate: ListQuantityGroup {
						id: phaseDelegate

						required property int index
						readonly property string bindPrefix: `${root.serviceUid}/Dc/${index}`

						//: %1 = battery number
						//% "Battery %1"
						text: qsTrId("settings_accharger_battery").arg(index + 1)
						model: QuantityObjectModel {
							QuantityObject { object: dcVoltage; unit: VenusOS.Units_Volt_DC }
							QuantityObject { object: dcCurrent; unit: VenusOS.Units_Amp }
						}

						VeQuickItem {
							id: dcVoltage
							uid: phaseDelegate.bindPrefix + "/Voltage"
						}

						VeQuickItem {
							id: dcCurrent
							uid: phaseDelegate.bindPrefix + "/Current"
						}
					}
				}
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
			dataItem: VeQuickItem { uid: root.serviceUid + "/Ac/In/L1/I" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "AC current"
				text: qsTrId("settings_accharger_current")
				unit: VenusOS.Units_Amp
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Alarms/LowVoltage" }
			preferredVisible: dataItem.valid

			ListAlarm {
				//% "Low battery voltage alarm"
				text: qsTrId("settings_accharger_low_battery_voltage_alarm")
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Alarms/HighVoltage" }
			preferredVisible: dataItem.valid

			ListAlarm {
				//% "High battery voltage alarm"
				text: qsTrId("settings_accharger_high_battery_voltage_alarm")
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			ListText {
				text: CommonWords.error
				dataItem.uid: root.serviceUid + "/ErrorCode"
				secondaryText: dataItem.valid ? ChargerError.description(dataItem.value) : dataItem.invalidText
			}
		}

		// This is the master´s relay state
		ListItemComponent {
			ListRelayState {
				dataItem.uid: root.serviceUid + "/Relay/0/State"
			}
		}
	}

	VeQuickItem {
		id: nrOfOutputs
		uid: root.serviceUid + "/NrOfOutputs"
	}
}
