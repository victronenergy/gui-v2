/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	required property string bindPrefix
	required property BatteryHistory history

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				preferredVisible: root.history.allowsDeepestDischarge

				ListQuantity {
					//% "Deepest discharge"
					text: qsTrId("batteryalarms_deepest_discharge")
					unit: VenusOS.Units_AmpHour
					value: root.history.deepestDischarge.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsLastDischarge

				ListQuantity {
					//% "Last discharge"
					text: qsTrId("batteryhistory_last_discharge")
					unit: VenusOS.Units_AmpHour
					value: root.history.lastDischarge.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsAverageDischarge

				ListQuantity {
					//% "Average discharge"
					text: qsTrId("batteryhistory_average_discharge")
					unit: VenusOS.Units_AmpHour
					value: root.history.averageDischarge.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsChargeCycles

				ListText {
					//% "Total charge cycles"
					text: qsTrId("batteryhistory_total_charge_cycles")
					secondaryText: root.history.chargeCycles.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsFullDischarges

				ListText {
					//% "Number of full discharges"
					text: qsTrId("batteryhistory_number_of_full_discharges")
					secondaryText: root.history.fullDischarges.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsTotalAhDrawn

				ListQuantity {
					//% "Cumulative Ah drawn"
					text: qsTrId("batteryhistory_cumulative_ah_drawn")
					unit: VenusOS.Units_AmpHour
					value: root.history.totalAhDrawn.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsMinimumVoltage

				ListQuantity {
					text: CommonWords.minimum_voltage
					unit: VenusOS.Units_Volt_DC
					value: root.history.minimumVoltage.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsMaximumVoltage

				ListQuantity {
					text: CommonWords.maximum_voltage
					unit: VenusOS.Units_Volt_DC
					value: root.history.maximumVoltage.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsMinimumCellVoltage

				ListQuantity {
					//% "Minimum cell voltage"
					text: qsTrId("batteryhistory_minimum_cell_voltage")
					unit: VenusOS.Units_Volt_DC
					value: root.history.minimumCellVoltage.value
					decimals: 3
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsMaximumCellVoltage

				ListQuantity {
					//% "Maximum cell voltage"
					text: qsTrId("batteryhistory_maximum_cell_voltage")
					unit: VenusOS.Units_Volt_DC
					value: root.history.maximumCellVoltage.value
					decimals: 3
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsTimeSinceLastFullCharge

				ListText {
					//% "Time since last full charge"
					text: qsTrId("batteryhistory_time_since_last_full_charge")
					secondaryText: Utils.secondsToString(root.history.timeSinceLastFullCharge.value)
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsAutomaticSyncs

				ListText {
					//% "Synchronisation count"
					text: qsTrId("batteryhistory_synchronisation_count")
					secondaryText: root.history.automaticSyncs.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsLowVoltageAlarms

				ListText {
					text: CommonWords.low_voltage_alarms
					secondaryText: root.history.lowVoltageAlarms.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsHighVoltageAlarms

				ListText {
					text: CommonWords.high_voltage_alarms
					secondaryText: root.history.highVoltageAlarms.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsLowStarterVoltageAlarms

				ListText {
					//% "Low starter battery voltage alarms"
					text: qsTrId("batteryhistory_low_starter_bat_voltage_alarms")
					secondaryText: root.history.lowStarterVoltageAlarms.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsHighStarterVoltageAlarms

				ListText {
					//% "High starter battery voltage alarms"
					text: qsTrId("batteryhistory_high_starter_bat_voltage_alarms")
					secondaryText: root.history.highStarterVoltageAlarms.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsMinimumStarterVoltage

				ListQuantity {
					//% "Minimum starter battery voltage"
					text: qsTrId("batteryhistory_minimum_starter_bat_voltage")
					value: root.history.minimumStarterVoltage.value
					unit: VenusOS.Units_Volt_DC
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsMaximumStarterVoltage

				ListQuantity {
					//% "Maximum starter battery voltage"
					text: qsTrId("batteryhistory_maximum_starter_bat_voltage")
					value: root.history.maximumStarterVoltage.value
					unit: VenusOS.Units_Volt_DC
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsMinimumTemperature

				ListQuantity {
					text: CommonWords.minimum_temperature
					value: root.history.minimumTemperature.value
					unit: Services.settings.temperatureUnit
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsMaximumTemperature

				ListQuantity {
					text: CommonWords.maximum_temperature
					value: root.history.maximumTemperature.value
					unit: Services.settings.temperatureUnit
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsDischargedEnergy

				ListQuantity {
					//% "Discharged energy"
					text: qsTrId("batteryhistory_discharged_energy")
					unit: VenusOS.Units_Energy_KiloWattHour
					value: root.history.dischargedEnergy.value
				}
			}

			ListItemComponent {
				preferredVisible: root.history.allowsChargedEnergy

				ListQuantity {
					//% "Charged energy"
					text: qsTrId("batteryhistory_charged_energy")
					unit: VenusOS.Units_Energy_KiloWattHour
					value: root.history.chargedEnergy.value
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
