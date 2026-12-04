/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListText {
					//% "Synchronise VE.Bus SOC with battery"
					text: qsTrId("settings_system_status_sync_vebus_soc_with_battery")
					dataItem.uid: Services.system.serviceUid + "/Control/VebusSoc"
					secondaryText: CommonWords.onOrOff(dataItem.value)
				}
			}

			ListItemComponent {
				ListText {
					//% "Use solar charger current to improve VE.Bus SOC"
					text: qsTrId("settings_system_status_solar_charger_vebus")
					dataItem.uid: Services.system.serviceUid + "/Control/ExtraBatteryCurrent"
					secondaryText: CommonWords.onOrOff(dataItem.value)
				}
			}

			ListItemComponent {
				ListText {
					//% "Solar charger voltage control"
					text: qsTrId("settings_system_status_solar_charger_voltage_control")
					dataItem.uid: Services.system.serviceUid + "/Control/SolarChargeVoltage"
					secondaryText: CommonWords.onOrOff(dataItem.value)
				}
			}

			ListItemComponent {
				ListText {
					//% "Solar charger current control"
					text: qsTrId("settings_system_status_solar_charger_current_control")
					dataItem.uid: Services.system.serviceUid + "/Control/SolarChargeCurrent"
					secondaryText: CommonWords.onOrOff(dataItem.value)
				}
			}

			ListItemComponent {
				ListText {
					//% "BMS control"
					text: qsTrId("settings_system_status_bms_params")
					dataItem.uid: Services.system.serviceUid + "/Control/BmsParameters"
					secondaryText: CommonWords.onOrOff(dataItem.value)
				}
			}
		}
	}
}
