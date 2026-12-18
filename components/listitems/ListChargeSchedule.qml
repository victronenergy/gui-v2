/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListNavigation {
	id: root

	property int scheduleNumber
	readonly property bool scheduleEnabled: itemDay.valid && itemDay.value >= 0
	readonly property string _scheduleSource: Services.settings.serviceUid + "/Settings/CGwacs/BatteryLife/Schedule/Charge/" + scheduleNumber

	property var _dayModel: [
		//% "Every day"
		{ display: qsTrId("cgwacs_battery_schedule_every_day"), value: 7 },
		//% "Weekdays"
		{ display: qsTrId("cgwacs_battery_schedule_weekdays"), value: 8 },
		//% "Weekends"
		{ display: qsTrId("cgwacs_battery_schedule_weekends"), value: 9 },
		//% "Monthly"
		{ display: qsTrId("cgwacs_battery_schedule_monthly"), value: 11 },
		//% "Monday"
		{ display: qsTrId("cgwacs_battery_schedule_monday"), value: 1 },
		//% "Tuesday"
		{ display: qsTrId("cgwacs_battery_schedule_tuesday"), value: 2 },
		//% "Wednesday"
		{ display: qsTrId("cgwacs_battery_schedule_wednesday"), value: 3 },
		//% "Thursday"
		{ display: qsTrId("cgwacs_battery_schedule_thursday"), value: 4 },
		//% "Friday"
		{ display: qsTrId("cgwacs_battery_schedule_friday"), value: 5 },
		//% "Saturday"
		{ display: qsTrId("cgwacs_battery_schedule_saturday"), value: 6 },
		//% "Sunday"
		{ display: qsTrId("cgwacs_battery_schedule_sunday"), value: 0 },
	]

	function dayNameForValue(v) {
		for (let i = 0; i < _dayModel.length; ++i) {
			const data = _dayModel[i]
			if (data.value === v) {
				return data.display
			}
		}
		return ""
	}

	// Negative values means disabled. We preserve the day by just flipping the sign.
	function toggleDay(v)
	{
		// Sunday (0) is special since -0 is equal, map it to -10 and vice versa.
		if (v === -10)
			return 0;
		if (v === 0)
			return -10;
		return -v
	}

	function getItemText()
	{
		if (itemDay.valid && itemDay.value >= 0) {
			const day = dayNameForValue(itemDay.value)
			const startTimeSeconds = startTime.value || 0
			const start = ClockTime.formatTime(Math.floor(startTimeSeconds / 3600), Math.floor(startTimeSeconds % 3600 / 60))
			const durationSecs = !duration.valid ? "--" : Utils.secondsToString(duration.value)
			if (!socLimit.vValid || socLimit.value >= 100) {
				//% "%1 %2 (%3)"
				return qsTrId("cgwacs_battery_schedule_format_no_soc").arg(day).arg(start).arg(durationSecs)
			}
			//% "%1 %2 (%3 or %4%)"
			return qsTrId("cgwacs_battery_schedule_format_soc").arg(day).arg(start).arg(durationSecs).arg("" + socLimit.value)
		}
		return CommonWords.disabled
	}

	//% "Schedule %1"
	text: qsTrId("cgwacs_battery_schedule_name").arg(scheduleNumber + 1)
	secondaryText: getItemText()

	onClicked: Global.pageManager.pushPage(scheduledOptionsComponent, { title: text })

	VeQuickItem {
		id: itemDay
		uid: root._scheduleSource + "/Day"
	}

	VeQuickItem {
		id: startTime
		uid: root._scheduleSource + "/Start"
	}

	VeQuickItem {
		id: duration
		uid: root._scheduleSource + "/Duration"
	}

	VeQuickItem {
		id: socLimit
		uid: root._scheduleSource + "/Soc"
	}

	VeQuickItem {
		id: maxChargeCurrentControl
		uid: Services.system.serviceUid + "/Control/MaxChargeCurrent"
	}

	Component {
		id: scheduledOptionsComponent

		Page {
			id: scheduledOptionsPage

			GradientListView {
				model: ListItemComponentModel {
					ListItemComponent {
						ListSwitch {
							text: CommonWords.enabled
							checked: root.scheduleEnabled
							checkable: true
							writeAccessLevel: VenusOS.User_AccessType_User
							onCheckedChanged: {
								if (checked ^ itemDay.value >= 0) {
									itemDay.setValue(toggleDay(itemDay.value))
								}
							}
						}
					}

					ListItemComponent {
						preferredVisible: root.scheduleEnabled

						ListRadioButtonGroup {
							//% "Day"
							text: qsTrId("cgwacs_battery_schedule_day")
							dataItem.uid: root._scheduleSource + "/Day"
							//% "Not set"
							defaultSecondaryText: qsTrId("cgwacs_battery_schedule_day_not_set")
							optionModel: root._dayModel
						}
					}

					ListItemComponent {
						preferredVisible: root.scheduleEnabled

						ListTimeSelector {
							text: CommonWords.start_time
							dataItem.uid: root._scheduleSource + "/Start"
						}
					}

					ListItemComponent {
						preferredVisible: root.scheduleEnabled

						ListTimeSelector {
							//% "Duration"
							text: qsTrId("cgwacs_battery_schedule_duration")
							secondaryText: dataItem.value > 0 ? Utils.secondsToString(dataItem.value) : "--"
							dataItem.uid: root._scheduleSource + "/Duration"
							maximumHour: 9999
						}
					}

					ListItemComponent {
						preferredVisible: root.scheduleEnabled

						ListSpinBox {
							//% "SOC limit"
							text: qsTrId("cgwacs_battery_schedule_soc_limit")
							dataItem.uid: root._scheduleSource + "/Soc"
							suffix: "%"
							from: 5
							to: 100
							stepSize: 5
						}
					}

					ListItemComponent {
						preferredVisible: root.scheduleEnabled && socLimit.value < 100

						ListRadioButtonGroup {
							//% "Self-consumption above limit"
							text: qsTrId("cgwacs_battery_schedule_self_consumption_above_limit")
							dataItem.uid: root._scheduleSource + "/AllowDischarge"
							optionModel: [
								//% "PV"
								{ display: qsTrId("cgwacs_battery_schedule_pv"), value: 0 },
								//% "PV & Battery"
								{ display: qsTrId("cgwacs_battery_schedule_pv_and_battery"), value: 1 }
							]
						}
					}

					ListSwitch {
						id: maxChargePowerSwitch

						//% "Limit charge power"
						text: qsTrId("settings_ess_limit_charge_power")
						checked: maxChargePower.dataItem.value >= 0
						// The limit is applied through DVCC charge current control
						preferredVisible: itemEnabled.checked && maxChargeCurrentControl.valid && maxChargeCurrentControl.value
						onClicked: maxChargePower.dataItem.setValue(maxChargePower.dataItem.value < 0 ? 1000 : -1)
					}

					ListSpinBox {
						id: maxChargePower

						//% "Maximum charge power"
						text: qsTrId("settings_ess_max_charge_power")
						preferredVisible: maxChargePowerSwitch.visible && maxChargePowerSwitch.checked
						dataItem.uid: root._scheduleSource + "/MaxChargePower"
						suffix: Units.defaultUnitString(VenusOS.Units_Watt)
						from: 0
						to: 200000
						stepSize: 50
					}
				}
			}
		}
	}
}
