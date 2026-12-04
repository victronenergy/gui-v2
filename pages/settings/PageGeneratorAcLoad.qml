/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix

	//% "AC output"
	title: qsTrId("ac_output")

	GradientListView {

		model: ListItemComponentModel {
			ListItemComponent {
				ListSwitch {
					//% "Use AC load to start/stop"
					text: qsTrId("page_generator_ac_load_use_ac_load")
					dataItem.uid: bindPrefix + "/Enabled"
				}
			}

			ListItemComponent {
				ListRadioButtonGroup {
					//% "Measurement"
					text: qsTrId("page_generator_ac_load_measurement")
					dataItem.uid: bindPrefix + "/Measurement"
					optionModel: [
						//% "Total consumption"
						{ display: qsTrId("total_consumption"), value: 0 },
						//% "Inverter total AC out"
						{ display: qsTrId("total_ac_out"), value: 1 },
						//% "Inverter AC out highest phase"
						{ display: qsTrId("ac_out_highest_phase"), value: 2 },
					]
				}
			}

			ListItemComponent {
				id: startValue

				dataItem: VeQuickItem { uid: bindPrefix + "/StartValue" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "Start when power is higher than"
					text: qsTrId("start_when_power_is_higher_than")
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Watt)
					stepSize: 5
					from: (stopValue.dataItem.valid ? stopValue.dataItem.value : 0) + stepSize
					fromErrorText: CommonWords.value_must_be_greater_than_stop_value
				}
			}

			ListItemComponent {
				id: quietHoursStartValue

				dataItem: VeQuickItem { uid: bindPrefix + "/QuietHoursStartValue" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					text: CommonWords.start_value_during_quiet_hours
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Watt)
					stepSize: 5
					from: (quietHoursStopValue.dataItem.valid ? quietHoursStopValue.dataItem.value : 0) + stepSize
					fromErrorText: CommonWords.value_must_be_greater_than_stop_value
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: bindPrefix + "/StartTimer" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					text: CommonWords.start_after_the_condition_is_reached_for
					dataItem: listItemComponent.dataItem
					suffix: "s"
					stepSize: 1
				}
			}

			ListItemComponent {
				id: stopValue

				dataItem: VeQuickItem { uid: bindPrefix + "/StopValue" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "Stop when power is lower than"
					text: qsTrId("stop_when_power_is_lower_than")
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Watt)
					stepSize: 5
					from: 0
					to: startValue.dataItem.valid ? startValue.dataItem.value - stepSize : 1000000
					toErrorText: CommonWords.value_must_be_lower_than_start_value
				}
			}

			ListItemComponent {
				id: quietHoursStopValue

				dataItem: VeQuickItem { uid: bindPrefix + "/QuietHoursStopValue" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					text: CommonWords.stop_value_during_quiet_hours
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Watt)
					stepSize: 5
					to: quietHoursStartValue.dataItem.valid ? quietHoursStartValue.dataItem.value - stepSize : 1000000
					toErrorText: CommonWords.value_must_be_lower_than_start_value
					from: 0
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: bindPrefix + "/StopTimer" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					text: CommonWords.stop_after_the_condition_is_reached_for
					dataItem: listItemComponent.dataItem
					suffix: "s"
					stepSize: 1
				}
			}
		}
	}
}

