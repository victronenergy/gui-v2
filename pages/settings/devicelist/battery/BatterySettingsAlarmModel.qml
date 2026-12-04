/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponentModel {
	id: root

	property string bindPrefix

	ListItemRangeComponent {
		firstDataUid: root.bindPrefix + "/Settings/Alarm/LowSoc"
		secondDataUid: root.bindPrefix + "/Settings/Alarm/LowSocClear"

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
		firstDataUid: root.bindPrefix + "/Settings/Alarm/LowVoltage"
		secondDataUid: root.bindPrefix + "/Settings/Alarm/LowVoltageClear"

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
		firstDataUid: root.bindPrefix + "/Settings/Alarm/HighVoltageClear"
		secondDataUid: root.bindPrefix + "/Settings/Alarm/HighVoltage"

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
		firstDataUid: root.bindPrefix + "/Settings/Alarm/LowStarterVoltage"
		secondDataUid: root.bindPrefix + "/Settings/Alarm/LowStarterVoltageClear"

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
		firstDataUid: root.bindPrefix + "/Settings/Alarm/HighStarterVoltageClear"
		secondDataUid: root.bindPrefix + "/Settings/Alarm/HighStarterVoltage"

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

	ListItemRangeComponent {
		firstDataUid: root.bindPrefix + "/Settings/Alarm/LowBatteryTemperature"
		secondDataUid: root.bindPrefix + "/Settings/Alarm/LowBatteryTemperatureClear"
		sourceUnit: VenusOS.Units_Temperature_Kelvin
		displayUnit: Services.settings.temperatureUnit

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
		firstDataUid: root.bindPrefix + "/Settings/Alarm/HighBatteryTemperatureClear"
		secondDataUid: root.bindPrefix + "/Settings/Alarm/HighBatteryTemperature"
		sourceUnit: VenusOS.Units_Temperature_Kelvin
		displayUnit: Services.settings.temperatureUnit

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
