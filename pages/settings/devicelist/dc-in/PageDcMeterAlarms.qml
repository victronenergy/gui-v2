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
		header: PrimaryListLabel {
			//% "No alarms"
			text: qsTrId("dcmeter_alarms_no_alarms")
			preferredVisible: ListView.view.count === 0
		}

		model: ListItemComponentModel {
			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Alarms/LowVoltage" }
				preferredVisible: dataItem.valid

				ListAlarm {
					//% "Low voltage"
					text: qsTrId("dcmeter_alarms_low_voltage")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Alarms/HighVoltage" }
				preferredVisible: dataItem.valid

				ListAlarm {
					//% "High voltage"
					text: qsTrId("dcmeter_alarms_high_voltage")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Alarms/LowStarterVoltage" }
				preferredVisible: dataItem.valid

				ListAlarm {
					//% "Low aux voltage"
					text: qsTrId("dcmeter_alarms_low_aux_voltage")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Alarms/HighStarterVoltage" }
				preferredVisible: dataItem.valid

				ListAlarm {
					//% "High aux voltage"
					text: qsTrId("dcmeter_alarms_high_aux_voltage")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Alarms/LowTemperature" }
				preferredVisible: dataItem.valid

				ListAlarm {
					text: CommonWords.low_temperature
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Alarms/HighTemperature" }
				preferredVisible: dataItem.valid

				ListAlarm {
					text: CommonWords.high_temperature
					dataItem: listItemComponent.dataItem
				}
			}
		}
	}
}
