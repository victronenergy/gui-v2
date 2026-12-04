/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListNavigation {
	id: root

	property string bindPrefix
	property string unit: ""
	property string timeUnit: "s"
	property int decimals: 1
	property bool startValueIsGreater: true
	property bool supportsWarmup: false
	property bool showTankServices:false
	property string name: text
	property string startStopBindPrefix

	//% "Use %1 value to start/stop"
	property string enableDescription: qsTrId("generator_condition_use_value_to_start_stop").arg(name)

	//: %1 is the name of the tank level sensor
	//% "Prevent start until %1 is higher than"
	property string preventStartValueDescription: qsTrId("generator_condition_prevent_start_value").arg(name)

	//% "Start when %1 is higher than"
	readonly property string startValueDescriptionHigher: qsTrId("generator_condition_start_when_property_is_higher_than").arg(root.name)

	//% "Start when %1 is lower than"
	readonly property string startValueDescriptionLower: qsTrId("generator_condition_start_when_property_is_lower_than").arg(root.name)
	readonly property string startValueDescription: startValueIsGreater ? startValueDescriptionHigher : startValueDescriptionLower
	property string startTimeDescription: CommonWords.start_after_the_condition_is_reached_for

	//% "Stop when %1 is higher than"
	readonly property string stopValueDescriptionHigher: qsTrId("generator_condition_stop_when_property_is_higher_than").arg(root.name)

	//% "Stop when %1 is lower than"
	readonly property string stopValueDescriptionLower: qsTrId("generator_condition_stop_when_property_is_lower_than").arg(root.name)
	readonly property string stopValueDescription: !startValueIsGreater ? stopValueDescriptionHigher : stopValueDescriptionLower
	property string stopTimeDescription: CommonWords.stop_after_the_condition_is_reached_for

	// Autocalculate step size based on number of decimals
	readonly property real stepSize: Math.pow(10, -decimals)

	secondaryText: enabledItem.value === 1 ? CommonWords.enabled : CommonWords.disabled
	onClicked: Global.pageManager.pushPage(subpage)

	VeQuickItem {
		id: enabledItem
		uid: bindPrefix + "/Enabled"
	}

	Component {
		id: subpage

		Page {
			title: root.text

			GradientListView {

				model: ListItemComponentModel {
					ListItemComponent {
						ListSwitch {
							text: root.enableDescription
							dataItem.uid: bindPrefix + "/Enabled"
						}
					}

					ListItemComponent {
						id: tankService

						property var optionModel: []
						readonly property VeQuickItem availableTankServices: VeQuickItem {
							uid: startStopBindPrefix + "/AvailableTankServices"
							onValueChanged: {
								if (value === undefined) {
									return
								}
								const modelArray = Utils.jsonSettingsToModel(value)
								if (modelArray) {
									tankService.optionModel = modelArray
								} else {
									console.warn("Unable to parse data from", source)
								}
							}
						}

						dataItem: VeQuickItem { uid: bindPrefix + "/TankService" }
						preferredVisible: showTankServices && dataItem.valid

						ListRadioButtonGroup {
							//% "Tank service"
							text: qsTrId("page_generator_conditions_tank_service")
							//% "Unavailable tank service, set another"
							defaultSecondaryText: qsTrId("page_generator_conditions_unavailable_tank_service_set_another")
							dataItem: listItemComponent.dataItem
							optionModel: tankService.optionModel
						}
					}

					ListItemComponent {
						id: startValue

						dataItem: VeQuickItem { uid: bindPrefix + "/StartValue" }
						preferredVisible: dataItem.valid

						ListSpinBox {
							text: startValueDescription
							dataItem: listItemComponent.dataItem
							suffix: root.unit
							decimals: root.decimals
							stepSize: root.stepSize
							from: stopValue.dataItem.valid && root.startValueIsGreater ? stopValue.dataItem.value + stepSize : dataItem.defaultMin
							to: stopValue.dataItem.valid && !root.startValueIsGreater ? stopValue.dataItem.value - stepSize : dataItem.defaultMax
							toErrorText: root.startValueIsGreater ? "" : CommonWords.value_must_be_lower_than_stop_value
							fromErrorText: root.startValueIsGreater ? CommonWords.value_must_be_greater_than_stop_value : ""
						}
					}

					ListItemComponent {
						id: quietHoursStartValue

						dataItem: VeQuickItem { uid: bindPrefix + "/QuietHoursStartValue" }
						preferredVisible: dataItem.valid

						ListSpinBox {
							text: CommonWords.start_value_during_quiet_hours
							dataItem: listItemComponent.dataItem
							suffix: root.unit
							decimals: root.decimals
							stepSize: root.stepSize
							from: quietHoursStopValue.dataItem.valid && root.startValueIsGreater ? quietHoursStopValue.dataItem.value + stepSize : dataItem.defaultMin
							to: quietHoursStopValue.dataItem.valid && !root.startValueIsGreater ? quietHoursStopValue.dataItem.value - stepSize : dataItem.defaultMax
							toErrorText: root.startValueIsGreater ? "" : CommonWords.value_must_be_lower_than_stop_value
							fromErrorText: root.startValueIsGreater ? CommonWords.value_must_be_greater_than_stop_value : ""
						}
					}

					ListItemComponent {
						dataItem: VeQuickItem { uid: bindPrefix + "/StartTimer" }
						preferredVisible: dataItem.valid

						ListSpinBox {
							text: startTimeDescription
							dataItem: listItemComponent.dataItem
							suffix: root.timeUnit
						}
					}

					ListItemComponent {
						id: stopValue

						dataItem: VeQuickItem { uid: bindPrefix + "/StopValue" }
						preferredVisible: dataItem.valid

						ListSpinBox {
							text: stopValueDescription
							dataItem: listItemComponent.dataItem
							suffix: root.unit
							decimals: root.decimals
							stepSize: root.stepSize
							to: startValue.dataItem.valid && root.startValueIsGreater ? startValue.dataItem.value - stepSize : dataItem.defaultMax
							from: startValue.dataItem.valid && !root.startValueIsGreater ? startValue.dataItem.value + stepSize : dataItem.defaultMin
							toErrorText: root.startValueIsGreater ? CommonWords.value_must_be_lower_than_start_value : ""
							fromErrorText: root.startValueIsGreater ? "" : CommonWords.value_must_be_greater_than_start_value
						}
					}

					ListItemComponent {
						id: quietHoursStopValue

						dataItem: VeQuickItem { uid: bindPrefix + "/QuietHoursStopValue" }
						preferredVisible: dataItem.valid

						ListSpinBox {
							text: CommonWords.stop_value_during_quiet_hours
							dataItem: listItemComponent.dataItem
							suffix: root.unit
							decimals: root.decimals
							stepSize: root.stepSize
							to: quietHoursStartValue.dataItem.valid && root.startValueIsGreater ? quietHoursStartValue.dataItem.value - stepSize : dataItem.defaultMax
							from: quietHoursStartValue.dataItem.valid && !root.startValueIsGreater ? quietHoursStartValue.dataItem.value + stepSize : dataItem.defaultMin
							toErrorText: root.startValueIsGreater ? CommonWords.value_must_be_lower_than_start_value : ""
							fromErrorText: root.startValueIsGreater ? "" : CommonWords.value_must_be_greater_than_start_value
						}
					}

					ListItemComponent {
						dataItem: VeQuickItem { uid: bindPrefix + "/StopTimer" }
						preferredVisible: dataItem.valid

						ListSpinBox {
							text: stopTimeDescription
							dataItem: listItemComponent.dataItem
							suffix: root.timeUnit
						}
					}

					ListItemComponent {
						dataItem: VeQuickItem { uid: bindPrefix + "/PreventStartValue" }
						preferredVisible: dataItem.valid

						ListSpinBox {
							text: preventStartValueDescription
							dataItem: listItemComponent.dataItem
							suffix: root.unit
							decimals: root.decimals
							stepSize: root.stepSize
							from: stopValue.dataItem.valid && root.startValueIsGreater ? stopValue.dataItem.value + stepSize : dataItem.defaultMin
							to: stopValue.dataItem.valid && !root.startValueIsGreater ? stopValue.dataItem.value - stepSize : dataItem.defaultMax
						}
					}

					ListItemComponent {
						preferredVisible: root.supportsWarmup

						ListSwitch {
							//% "Skip generator warm-up"
							text: qsTrId("settings_generator_condition_skip_warmup")
							dataItem.uid: bindPrefix + "/SkipWarmup"
						}
					}

					ListItemComponent {
						preferredVisible: showTankServices

						ListSwitch {
							//% "Trigger warning when the generator is stopped"
							text: qsTrId("settings_generator_condition_tank_level_enable_warning")
							dataItem.uid: bindPrefix + "/WarningEnabled"
						}
					}
				}
			}
		}
	}
}
