/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	required property string bindPrefix

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListQuantity {
					text: CommonWords.speed
					dataItem.uid: root.bindPrefix + "/Engine/Speed"
					unit: VenusOS.Units_RevolutionsPerMinute
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Engine/Load" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Load"
					text: qsTrId("page-engine_load")
					dataItem: listItemComponent.dataItem
					unit: VenusOS.Units_Percentage
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Engine/OilPressure" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Oil pressure"
					text: qsTrId("page-engine_oil_pressure")
					dataItem: listItemComponent.dataItem
					unit: VenusOS.Units_Kilopascal
				}
			}

			ListItemComponent {
				dataItem: TemperatureDataItem { uid: root.bindPrefix + "/Engine/OilTemperature" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Oil temperature"
					text: qsTrId("page-engine_oil_temperature")
					dataItem: listItemComponent.dataItem
					unit: Services.settings.temperatureUnit
				}
			}

			ListItemComponent {
				dataItem: TemperatureDataItem { uid: root.bindPrefix + "/Engine/CoolantTemperature" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Coolant temperature"
					text: qsTrId("page-engine_coolant_temperature")
					dataItem: listItemComponent.dataItem
					unit: Services.settings.temperatureUnit
				}
			}

			ListItemComponent {
				dataItem: TemperatureDataItem { uid: root.bindPrefix + "/Engine/ExhaustTemperature" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Exhaust temperature"
					text: qsTrId("page-engine_exhaust_temperature")
					dataItem: listItemComponent.dataItem
					unit: Services.settings.temperatureUnit
				}
			}

			ListItemComponent {
				dataItem: TemperatureDataItem { uid: root.bindPrefix + "/Engine/WindingTemperature" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Winding temperature"
					text: qsTrId("page-engine_winding_temperature")
					dataItem: listItemComponent.dataItem
					unit: Services.settings.temperatureUnit
				}
			}

			ListItemComponent {
				dataItem: TemperatureDataItem { uid: root.bindPrefix + "/HeatsinkTemperature" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Heatsink temperature"
					text: qsTrId("genset_heatsink_temperature")
					dataItem: listItemComponent.dataItem
					unit: Services.settings.temperatureUnit
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/StarterVoltage" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Starter battery voltage"
					text: qsTrId("page-engine_starter_battery_voltage")
					dataItem: listItemComponent.dataItem
					unit: VenusOS.Units_Volt_DC
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Engine/Starts" }
				preferredVisible: dataItem.valid

				ListText {
					//% "Number of starts"
					text: qsTrId("page-engine_number_of_starts")
					dataItem: listItemComponent.dataItem
				}
			}
		}
	}
}
