/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides a list of settings for a tank device.
*/
DevicePage {
	id: root

	title: tankDescription.description

	settingsModel: ListItemComponentModel {
		ListItemComponent {
			ListText {
				text: CommonWords.status
				dataItem.uid: root.serviceUid + "/Status"
				secondaryText: Services.tanks.statusToText(dataItem.value)
			}
		}

		ListItemComponent {
			ListQuantity {
				//% "Level"
				text: qsTrId("devicelist_tanksensor_level")
				dataItem.uid: root.serviceUid + "/Level"
				unit: VenusOS.Units_Percentage
			}
		}

		ListItemComponent {
			ListQuantity {
				//% "Remaining"
				text: qsTrId("devicelist_tanksensor_remaining")
				dataItem.uid: root.serviceUid + "/Remaining"
				dataItem.sourceUnit: Units.unitToVeUnit(VenusOS.Units_Volume_CubicMetre)
				dataItem.displayUnit: Units.unitToVeUnit(Services.settings.volumeUnit)
				unit: Services.settings.volumeUnit
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/Temperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				text: CommonWords.temperature
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/BatteryVoltage" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Sensor battery"
				text: qsTrId("devicelist_tanksensor_sensor_battery")
				unit: VenusOS.Units_Volt_DC
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Alarms/Low/State" }
			preferredVisible: dataItem.valid

			ListAlarm {
				text: CommonWords.low_level_alarm
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Alarms/High/State" }
			preferredVisible: dataItem.valid

			ListAlarm {
				text: CommonWords.high_level_alarm
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			ListNavigation {
				text: CommonWords.setup
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/tank/PageTankSetup.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}
	}

	TankDescription {
		id: tankDescription
		device: Device { serviceUid: root.serviceUid }
	}

}
