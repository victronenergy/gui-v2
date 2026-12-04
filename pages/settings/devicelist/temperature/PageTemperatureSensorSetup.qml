/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix

	VeQuickItem {
		id: temperatureType
		uid: bindPrefix + "/TemperatureType"
	}

	VeQuickItem {
		id: deviceInstance
		uid: bindPrefix + "/DeviceInstance"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/TemperatureType" }
				preferredVisible: dataItem.valid

				ListRadioButtonGroup {
					text: CommonWords.type
					optionModel: [
						{ display: VenusOS.temperature_typeToText(VenusOS.Temperature_DeviceType_Battery), value: VenusOS.Temperature_DeviceType_Battery },
						{ display: VenusOS.temperature_typeToText(VenusOS.Temperature_DeviceType_Fridge), value: VenusOS.Temperature_DeviceType_Fridge },
						{ display: VenusOS.temperature_typeToText(VenusOS.Temperature_DeviceType_Generic), value: VenusOS.Temperature_DeviceType_Generic },
						{ display: VenusOS.temperature_typeToText(VenusOS.Temperature_DeviceType_Room), value: VenusOS.Temperature_DeviceType_Room },
						{ display: VenusOS.temperature_typeToText(VenusOS.Temperature_DeviceType_Outdoor), value: VenusOS.Temperature_DeviceType_Outdoor },
						{ display: VenusOS.temperature_typeToText(VenusOS.Temperature_DeviceType_WaterHeater), value: VenusOS.Temperature_DeviceType_WaterHeater },
						{ display: VenusOS.temperature_typeToText(VenusOS.Temperature_DeviceType_Freezer), value: VenusOS.Temperature_DeviceType_Freezer },
					]
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Offset" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "Offset"
					text: qsTrId("temperature_offset")
					from: -100
					to: 100
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Scale" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "Scale"
					text: qsTrId("temperature_scale")
					from: 0
					to: 10
					stepSize: 0.1
					decimals: 1
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/RawValue" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Sensor voltage"
					text: qsTrId("temperature_sensor_voltage")
					unit: VenusOS.Units_Volt_DC
					dataItem: listItemComponent.dataItem
				}
			}
		}
	}
}
