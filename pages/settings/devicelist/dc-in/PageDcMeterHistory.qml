/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix

	readonly property bool showStarterVoltage: hasStarterVoltage.valid && hasStarterVoltage.value
	readonly property bool showTemperature: hasTemperature.valid && hasTemperature.value

	VeQuickItem {
		id: hasStarterVoltage
		uid: root.bindPrefix + "/Settings/HasStarterVoltage"
	}

	VeQuickItem {
		id: hasTemperature
		uid: root.bindPrefix + "/Settings/HasTemperature"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/History/MinimumVoltage" }
				preferredVisible: dataItem.valid

				ListQuantity {
					text: CommonWords.minimum_voltage
					unit: VenusOS.Units_Volt_DC
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/History/MaximumVoltage" }
				preferredVisible: dataItem.valid

				ListQuantity {
					text: CommonWords.maximum_voltage
					unit: VenusOS.Units_Volt_DC
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/History/LowVoltageAlarms" }
				preferredVisible: dataItem.valid

				ListText {
					text: CommonWords.low_voltage_alarms
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/History/HighVoltageAlarms" }
				preferredVisible: dataItem.valid

				ListText {
					text: CommonWords.high_voltage_alarms
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.showStarterVoltage ? root.bindPrefix + "/History/LowStarterVoltageAlarms" : "" }
				preferredVisible: root.showStarterVoltage

				ListText {
					//% "Low aux voltage alarms"
					text: qsTrId("dcmeter_history_low_aux_voltage_alarms")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.showStarterVoltage ? root.bindPrefix + "/History/HighStarterVoltageAlarms" : "" }
				preferredVisible: root.showStarterVoltage

				ListText {
					//% "High aux voltage alarms"
					text: qsTrId("dcmeter_history_high_aux_voltage_alarms")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.showStarterVoltage ? root.bindPrefix + "/History/MinimumStarterVoltage" : "" }
				preferredVisible: root.showStarterVoltage

				ListQuantity {
					//% "Minimum aux voltage"
					text: qsTrId("dcmeter_history_minimum_aux_voltage")
					unit: VenusOS.Units_Volt_DC
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.showStarterVoltage ? root.bindPrefix + "/History/MaximumStarterVoltage" : "" }
				preferredVisible: root.showStarterVoltage

				ListQuantity {
					//% "Maximum aux voltage"
					text: qsTrId("dcmeter_history_maximum_aux_voltage")
					unit: VenusOS.Units_Volt_DC
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				preferredVisible: root.showTemperature
				dataItem: TemperatureDataItem { uid: root.bindPrefix + "/History/MinimumTemperature" }

				ListQuantity {
					text: CommonWords.minimum_temperature
					dataItem: listItemComponent.dataItem
					unit: Services.settings.temperatureUnit
				}
			}

			ListItemComponent {
				preferredVisible: root.showTemperature
				dataItem: TemperatureDataItem { uid: root.bindPrefix + "/History/MaximumTemperature" }

				ListQuantity {
					text: CommonWords.maximum_temperature
					dataItem: listItemComponent.dataItem
					unit: Services.settings.temperatureUnit
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/History/EnergyOut" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Produced energy"
					text: qsTrId("dcmeter_history_produced_energy")
					unit: VenusOS.Units_Energy_KiloWattHour
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/History/EnergyIn" }
				preferredVisible: dataItem.valid

				ListQuantity {
					//% "Consumed energy"
					text: qsTrId("dcmeter_history_consumed_energy")
					unit: VenusOS.Units_Energy_KiloWattHour
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				preferredVisible: !clearHistory.effectiveVisible

				ListInfoLabel {
					text: CommonWords.reset_history_on_the_monitor_itself
				}
			}

			ListItemClearHistoryComponent {
				id: clearHistory
				bindPrefix: root.bindPrefix
			}
		}
	}
}
