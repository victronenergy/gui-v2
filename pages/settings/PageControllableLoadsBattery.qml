/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	required property Device device

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				id: startingBatterySoc
				dataItem: VeQuickItem { uid: BackendConnection.serviceUidForType("opportunityloads") + "/ReservationStartSoc" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "Activate following loads when battery reaches"
					text: qsTrId("pagecontrollableloads_battery_activate_following_loads_when_battery_reaches")
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Percentage)
					from: 0
					to: 100
				}
			}

			ListItemComponent {
				preferredVisible: startingBatterySoc.dataItem.valid

				PrimaryListLabel {
					//% "Below this SOC, battery charging can use all solar surplus power."
					text: qsTrId("pagecontrollableloads_battery_below_this_soc_batt_charging_can_use_all_solar_surplus_power")
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "Advanced"
					text: qsTrId("pagecontrollableloads_battery_advanced")
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: BackendConnection.serviceUidForType("opportunityloads") + "/ReservationBasePower" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "At or above <font color=\"%1\">%2%</font> SOC"
					text: qsTrId("pagecontrollableloads_battery_at_or_above_x_soc")
							.arg(Theme.color_font_secondary)
							.arg(startingBatterySoc.dataItem.value)
					textFormat: Text.RichText
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Watt)
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: BackendConnection.serviceUidForType("opportunityloads") + "/ReservationEndPower" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "At %1% SOC"
					text: qsTrId("pagecontrollableloads_battery_at_x_soc").arg(100)
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Watt)
				}
			}

			ListItemComponent {
				preferredVisible: startingBatterySoc.dataItem.valid

				PrimaryListLabel {
					//% "From the configured SOC to %1%, the power reserved for battery charging is reduced gradually, making more power available for loads."
					text: qsTrId("pagecontrollableloads_battery_from_configured_soc_to_100_percent").arg(100)
				}
			}
		}
	}
}
