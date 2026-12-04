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
				ListQuantity {
					//% "Charge Voltage Limit (CVL)"
					text: qsTrId("batteryparameters_charge_voltage_limit_cvl")
					dataItem.uid: root.bindPrefix + "/Info/MaxChargeVoltage"
					unit: VenusOS.Units_Volt_DC
				}
			}

			ListItemComponent {
				ListQuantity {
					//% "Charge Current Limit (CCL)"
					text: qsTrId("batteryparameters_charge_current_limit_ccl")
					dataItem.uid: root.bindPrefix + "/Info/MaxChargeCurrent"
					unit: VenusOS.Units_Amp
				}
			}

			ListItemComponent {
				ListQuantity {
					//% "Discharge Current Limit (DCL)"
					text: qsTrId("batteryparameters_discharge_current_limit_dcl")
					dataItem.uid: root.bindPrefix + "/Info/MaxDischargeCurrent"
					unit: VenusOS.Units_Amp
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Info/BatteryLowVoltage" }
				preferredVisible: dataItem.valid
				showAccessLevel: VenusOS.User_AccessType_Service

				ListQuantity {
					//% "Low voltage disconnect (always ignored)"
					text: qsTrId("batteryparameters_low_voltage_disconnect_always_ignored")
					unit: VenusOS.Units_Volt_DC
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Info/ChargeRequest" }
				preferredVisible: dataItem.valid

				ListText {
					//: Shows if the battery requests charging: yes or no
					//% "Requests charging"
					text: qsTrId("batteryparameters_charge_request")
					secondaryText: CommonWords.yesOrNo(dataItem.value)
					dataItem: listItemComponent.dataItem
				}
			}
		}
	}
}
