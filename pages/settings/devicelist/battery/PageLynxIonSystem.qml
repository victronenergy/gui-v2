/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Capacity" }
				preferredVisible: dataItem.valid

				ListText {
					//% "Capacity"
					text: qsTrId("lynxionsystem_capacity")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.batteries
					dataItem.uid: root.bindPrefix + "/System/NrOfBatteries"
				}
			}

			ListItemComponent {
				ListText {
					//% "Parallel"
					text: qsTrId("lynxionsystem_parallel")
					dataItem.uid: root.bindPrefix + "/System/BatteriesParallel"
				}
			}

			ListItemComponent {
				ListText {
					//% "Series"
					text: qsTrId("lynxionsystem_series")
					dataItem.uid: root.bindPrefix + "/System/BatteriesSeries"
				}
			}

			ListItemComponent {
				ListText {
					//% "Cells per battery"
					text: qsTrId("lynxionsystem_cells_per_battery")
					dataItem.uid: root.bindPrefix + "/System/NrOfCellsPerBattery"
				}
			}

			ListItemComponent {
				id: cellVoltage
				readonly property VeQuickItem minCellVoltage: VeQuickItem { uid: root.bindPrefix + "/System/MinCellVoltage" }
				readonly property VeQuickItem maxCellVoltage: VeQuickItem { uid: root.bindPrefix + "/System/MaxCellVoltage" }
				preferredVisible: minCellVoltage.valid && maxCellVoltage.valid

				ListQuantityGroup {
					//% "Min/max cell voltage"
					text: qsTrId("lynxionsystem_min_max_cell_voltage")
					model: QuantityObjectModel {
						QuantityObject { object: cellVoltage.minCellVoltage; unit: VenusOS.Units_Volt_DC; decimals: 3 }
						QuantityObject { object: cellVoltage.maxCellVoltage; unit: VenusOS.Units_Volt_DC; decimals: 3 }
					}
				}
			}

			ListItemComponent {
				id: cellTemp
				readonly property VeQuickItem minCellTemperature: VeQuickItem {
					uid: root.bindPrefix + "/System/MinCellTemperature"
					sourceUnit: Units.unitToVeUnit(VenusOS.Units_Temperature_Celsius)
					displayUnit: Units.unitToVeUnit(Services.settings.temperatureUnit)
				}
				readonly property VeQuickItem maxCellTemperature: VeQuickItem {
					uid: root.bindPrefix + "/System/MaxCellTemperature"
					sourceUnit: Units.unitToVeUnit(VenusOS.Units_Temperature_Celsius)
					displayUnit: Units.unitToVeUnit(Services.settings.temperatureUnit)
				}
				preferredVisible: minCellTemperature.valid && maxCellTemperature.valid

				ListQuantityGroup {
					//% "Min/max cell temperature"
					text: qsTrId("lynxionsystem_min_max_cell_temperature")
					model: QuantityObjectModel {
						QuantityObject { object: cellTemp.minCellTemperature; unit: Services.settings.temperatureUnit }
						QuantityObject { object: cellTemp.maxCellTemperature; unit: Services.settings.temperatureUnit }
					}
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Balancing" }
				preferredVisible: dataItem.seen

				ListText {
					//% "Balancing"
					text: qsTrId("lynxionsystem_balancing")
					secondaryText: CommonWords.activeOrInactive(dataItem.value)
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Balancer/Status" }
				preferredVisible: dataItem.seen

				ListText {
					//% "Balancer status"
					text: qsTrId("lynxionsystem_balancer_status")
					secondaryText: {
						switch (dataItem.value) {
						case VenusOS.Battery_Balancer_Balanced:
							//% "Balanced"
							return qsTrId("lynxionsystem_balancer_balanced")
						case VenusOS.Battery_Balancer_Balancing:
							//% "Balancing"
							return qsTrId("lynxionsystem_balancer_balancing")
						case VenusOS.Battery_Balancer_Imbalance:
							//% "Imbalance"
							return qsTrId("lynxionsystem_balancer_imbalance")
						case VenusOS.Battery_Balancer_Unknown:
						default:
							//% "Unknown"
							return qsTrId("lynxionsystem_balancer_unknown")
						}
					}
					dataItem: listItemComponent.dataItem
				}
			}
		}
	}
}
