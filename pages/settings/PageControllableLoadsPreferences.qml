/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	GradientListView {
		id: gradientListView

		model: ListItemComponentModel {
			ListItemComponent {
				SettingsListHeader {
					//% "General"
					text: qsTrId("page_controllable_loads_preferences_general")
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: BackendConnection.serviceUidForType("opportunityloads") + "/PauseWhenOffgrid" }
				preferredVisible: dataItem.valid

				ListSwitch {
					//% "Pause if no AC input is connected"
					text: qsTrId("page_controllable_loads_preferences_pause_if_no_ac")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: BackendConnection.serviceUidForType("opportunityloads") + "/NominalInverterUtilizationLimit" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "Nominal inverter utilisation limit"
					text: qsTrId("pagecontrollableloads_preferences_nominal_inverter_utilization_limit")
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Percentage)
					from: 0
					to: 100
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "BatteryLife compatibility"
					text: qsTrId("page_controllable_loads_preferences_battery_life_compatibility")
				}
			}

			ListItemComponent {
				id: batteryLifeSupportSwitch
				dataItem: VeQuickItem { uid: BackendConnection.serviceUidForType("opportunityloads") + "/BatteryLifeSupport" }
				preferredVisible: dataItem.valid

				ListSwitch {
					//% "Pause after several days without full charge"
					text: qsTrId("page_controllable_loads_preferences_pause_after_several_days_without_full_charge")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				preferredVisible: batteryLifeSupportSwitch.dataItem.valid

				PrimaryListLabel {
					//% "Only applies when using Optimised with BatteryLife. Opportunity Loads automatically resumes after a full charge."
					text: qsTrId("page_controllable_loads_preferences_only_applies_when_using_optimized_with_battery_life")
				}
			}
		}
	}
}
