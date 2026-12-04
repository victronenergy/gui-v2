/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponentModel {
	id: root

	required property string bindPrefix

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/History/Cumulative/User/OperationTime" }
		preferredVisible: dataItem.valid

		ListText {
			//% "Operation time"
			text: qsTrId("alternator_wakespeed_operation_time")
			secondaryText: Utils.secondsToString(dataItem.value, true)
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/History/Cumulative/User/ChargedAh" }
		preferredVisible: dataItem.valid

		ListQuantity {
			//% "Charged Ah"
			text: qsTrId("alternator_wakespeed_charged_ah")
			unit: VenusOS.Units_AmpHour
			decimals: 0
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/History/Cumulative/User/CyclesStarted" }
		preferredVisible: dataItem.valid

		ListText {
			//% "Cycles started"
			text: qsTrId("alternator_wakespeed_cycles_started")
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/History/Cumulative/User/CyclesCompleted" }
		preferredVisible: dataItem.valid

		ListText {
			//% "Cycles completed"
			text: qsTrId("alternator_wakespeed_cycles_completed")
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/History/Cumulative/User/NrOfPowerups" }
		preferredVisible: dataItem.valid

		ListText {
			//% "Number of power-ups"
			text: qsTrId("alternator_wakespeed_nr_of_power_ups")
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/History/Cumulative/User/NrOfDeepDischarges" }
		preferredVisible: dataItem.valid

		ListText {
			//% "Number of deep discharges"
			text: qsTrId("alternator_wakespeed_nr_of_deep_discharges")
			dataItem: listItemComponent.dataItem
		}
	}
}
