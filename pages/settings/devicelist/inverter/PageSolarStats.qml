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
		header: SettingsColumn {
			width: parent?.width ?? 0

			ListQuantity {
				//% "Maximum PV voltage"
				text: qsTrId("inverter_maximum_pv_voltage")
				dataItem.uid: root.bindPrefix + "/History/Overall/MaxPvVoltage"
				unit: VenusOS.Units_Volt_DC
				preferredVisible: dataItem.valid
			}

			ListQuantity {
				//% "Maximum battery voltage"
				text: qsTrId("inverter_maximum_battery_voltage")
				dataItem.uid: root.bindPrefix + "/History/Overall/MaxBatteryVoltage"
				unit: VenusOS.Units_Volt_DC
				preferredVisible: dataItem.valid
			}

			ListQuantity {
				//% "Minimum battery voltage"
				text: qsTrId("inverter_minimum_battery_voltage")
				dataItem.uid: root.bindPrefix + "/History/Overall/MinBatteryVoltage"
				unit: VenusOS.Units_Volt_DC
				preferredVisible: dataItem.valid
			}
		}

		model: SolarHistoryErrorModel {
			uidPrefix: root.bindPrefix + "/History/Overall"
		}
		delegate: ListText {
			text: ListView.view.count === 1 ? "" : CommonWords.lastErrorName(model.index)
			secondaryText: ChargerError.description(model.errorCode)
		}
	}
}
