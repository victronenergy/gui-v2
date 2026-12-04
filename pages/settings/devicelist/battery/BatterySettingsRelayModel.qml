/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponentModel {
	id: root

	property string bindPrefix

	/* Show setting depending on the mode */
	function showSetting() {
		for (var i = 0; i < arguments.length; i++) {
			if (arguments[i] === modeItem.value)
				return true;
		}
		return false
	}

	readonly property VeQuickItem modeItem: VeQuickItem {
		uid: root.bindPrefix + "/Settings/Relay/Mode"
	}

	ListItemComponent {
		dataItem: root.modeItem
		preferredVisible: dataItem.valid

		ListRadioButtonGroup {
			id: mode
			//% "Relay function"
			text: qsTrId("batterysettingrelay_relay_function")
			dataItem: listItemComponent.dataItem
			optionModel: [
				//: Relay function is 'alarm'
				//% "Alarm"
				{ display: qsTrId("batterysettingrelay_alarm"), value: 0 },
				//% "Charger or generator start/stop"
				{ display: qsTrId("batterysettingrelay_charger_or_generator_start_stop"), value: 1 },
				//% "Manual control"
				{ display: qsTrId("batterysettingrelay_manual_control"), value: 2 },
				//% "Always open (don't use the relay)"
				{ display: qsTrId("batterysettingrelay_always_open_dont_use_the_relay"), value: 3 },
			]
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Relay/0/State" }
		preferredVisible: dataItem.valid

		ListSwitch {
			text: CommonWords.state
			dataItem: listItemComponent.dataItem
			interactive: root.modeItem.valid && root.modeItem.value === 2
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/DischargeFloorLinkedToRelay" }
		preferredVisible: dataItem.valid && dataItem.value !== 0 && lowSoc.effectiveVisible

		PrimaryListLabel {
			//% "Note that changing the Low state-of-charge setting also changes the Time-to-go discharge floor setting in the battery menu."
			text: qsTrId("batterysettingrelay_low_state_of_charge_setting_note")
		}
	}

	ListItemRangeComponent {
		id: lowSoc
		firstDataUid: root.bindPrefix + "/Settings/Relay/LowSoc"
		secondDataUid: root.bindPrefix + "/Settings/Relay/LowSocClear"
		preferredVisible: dataValid && showSetting(0, 1)

		ListRangeSlider {
			text: CommonWords.low_state_of_charge
			suffix: "%"
			firstColor: Theme.color_critical
			secondColor: Theme.color_success
			firstDataItem: listItemComponent.firstDataItem
			secondDataItem: listItemComponent.secondDataItem
		}
	}

	ListItemRangeComponent {
		firstDataUid: root.bindPrefix + "/Settings/Relay/LowVoltage"
		secondDataUid: root.bindPrefix + "/Settings/Relay/LowVoltageClear"
		preferredVisible: dataValid && showSetting(0, 1)

		ListRangeSlider {
			text: CommonWords.low_battery_voltage
			suffix: "V"
			decimals: 1
			stepSize: 0.1
			firstColor: Theme.color_critical
			secondColor: Theme.color_success
			firstDataItem: listItemComponent.firstDataItem
			secondDataItem: listItemComponent.secondDataItem
		}
	}

	ListItemRangeComponent {
		firstDataUid: root.bindPrefix + "/Settings/Relay/HighVoltageClear"
		secondDataUid: root.bindPrefix + "/Settings/Relay/HighVoltage"
		preferredVisible: dataValid && showSetting(0)

		ListRangeSlider {
			text: CommonWords.high_battery_voltage
			suffix: "V"
			decimals: 1
			stepSize: 0.1
			firstColor: Theme.color_success
			secondColor: Theme.color_critical
			firstDataItem: listItemComponent.firstDataItem
			secondDataItem: listItemComponent.secondDataItem
		}
	}

	ListItemRangeComponent {
		firstDataUid: root.bindPrefix + "/Settings/Relay/LowStarterVoltage"
		secondDataUid: root.bindPrefix + "/Settings/Relay/LowStarterVoltageClear"
		preferredVisible: dataValid && showSetting(0)

		ListRangeSlider {
			text: CommonWords.low_starter_battery_voltage
			suffix: "V"
			decimals: 1
			stepSize: 0.1
			firstColor: Theme.color_critical
			secondColor: Theme.color_success
			firstDataItem: listItemComponent.firstDataItem
			secondDataItem: listItemComponent.secondDataItem
		}
	}

	ListItemRangeComponent {
		firstDataUid: root.bindPrefix + "/Settings/Relay/HighStarterVoltageClear"
		secondDataUid: root.bindPrefix + "/Settings/Relay/HighStarterVoltage"
		preferredVisible: dataValid && showSetting(0)

		ListRangeSlider {
			text: CommonWords.high_starter_battery_voltage
			suffix: "V"
			decimals: 1
			stepSize: 0.1
			firstColor: Theme.color_success
			secondColor: Theme.color_critical
			firstDataItem: listItemComponent.firstDataItem
			secondDataItem: listItemComponent.secondDataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Relay/FuseBlown" }
		preferredVisible: dataItem.valid && showSetting(0)

		ListSwitch {
			//% "Fuse blown"
			text: qsTrId("batterysettingrelay_fuse_blown")
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemRangeComponent {
		firstDataUid: root.bindPrefix + "/Settings/Relay/LowBatteryTemperature"
		secondDataUid: root.bindPrefix + "/Settings/Relay/LowBatteryTemperatureClear"
		sourceUnit: VenusOS.Units_Temperature_Kelvin
		displayUnit: Services.settings.temperatureUnit
		preferredVisible: dataValid && showSetting(0)

		ListRangeSlider {
			text: CommonWords.low_battery_temperature
			suffix: Services.settings.temperatureUnitSuffix
			firstColor: Theme.color_critical
			secondColor: Theme.color_success
			firstDataItem: listItemComponent.firstDataItem
			secondDataItem: listItemComponent.secondDataItem
		}
	}

	ListItemRangeComponent {
		firstDataUid: root.bindPrefix + "/Settings/Relay/HighBatteryTemperatureClear"
		secondDataUid: root.bindPrefix + "/Settings/Relay/HighBatteryTemperature"
		sourceUnit: VenusOS.Units_Temperature_Kelvin
		displayUnit: Services.settings.temperatureUnit
		preferredVisible: dataValid && showSetting(0)

		ListRangeSlider {
			text: CommonWords.high_battery_temperature
			suffix: Services.settings.temperatureUnitSuffix
			firstColor: Theme.color_success
			secondColor: Theme.color_critical
			firstDataItem: listItemComponent.firstDataItem
			secondDataItem: listItemComponent.secondDataItem
		}
	}
}
