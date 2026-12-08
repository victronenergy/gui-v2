/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides a list of settings for a motordrive device.
*/
DevicePage {
	id: root

	settingsModel: ListItemComponentModel {
		ListItemComponent {
			preferredVisible: dcVoltage.valid || dcCurrent.valid || dcPower.valid

			ListQuantityGroup {
				text: CommonWords.dc
				model: QuantityObjectModel {
					filterType: QuantityObjectModel.HasValue

					QuantityObject { object: dcVoltage; unit: VenusOS.Units_Volt_DC}
					QuantityObject { object: dcCurrent; unit: VenusOS.Units_Amp }
					QuantityObject { object: dcPower; unit: VenusOS.Units_Watt }
				}
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Motor/RPM" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Motor RPM"
				text: qsTrId("devicelist_motordrive_motorrpm")
				unit: VenusOS.Units_RevolutionsPerMinute
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Motor/Direction" }
			preferredVisible: dataItem.valid

			ListMotorDriveGear {
				//% "Motor direction"
				text: qsTrId("devicelist_motordrive_motordirection")
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Motor/Torque" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Motor torque"
				text: qsTrId("devicelist_motordrive_motortorque")
				unit: VenusOS.Units_NewtonMeter
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/Motor/Temperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Motor temperature"
				text: qsTrId("devicelist_motordrive_motortemperature")
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/Coolant/Temperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Coolant temperature"
				text: qsTrId("devicelist_motordrive_coolanttemperature")
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/Controller/Temperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Controller temperature"
				text: qsTrId("devicelist_motordrive_controllertemperature")
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem {
				uid: root.serviceUid + "/Settings/Motor/DirectionInverted"
				invalidate: false
			}
			preferredVisible: dataItem.valid

			ListSwitch {
				//% "Motor direction inverted"
				text: qsTrId("devicelist_motordrive_motordirectioninverted")
				dataItem: listItemComponent.dataItem
			}
		}
	}

	VeQuickItem {
		id: dcVoltage
		uid: root.serviceUid + "/Dc/0/Voltage"
	}

	VeQuickItem {
		id: dcCurrent
		uid: root.serviceUid + "/Dc/0/Current"
	}

	VeQuickItem {
		id: dcPower
		uid: root.serviceUid + "/Dc/0/Power"
	}
}
