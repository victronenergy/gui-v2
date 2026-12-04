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
				ListSpinBox {
					//% "Capacity"
					text: qsTrId("devicelist_tanksetup_capacity")
					dataItem.uid: root.bindPrefix + "/Capacity"
					dataItem.sourceUnit: Units.unitToVeUnit(VenusOS.Units_Volume_CubicMetre)
					dataItem.displayUnit: Units.unitToVeUnit(Services.settings.volumeUnit)
					suffix: Units.defaultUnitString(Services.settings.volumeUnit)
					stepSize: Services.settings.volumeUnit === VenusOS.Units_Volume_CubicMetre
							  ? 0.005
							  : 1   // Litres, Gallons
					decimals: Units.defaultUnitDecimals(Services.settings.volumeUnit)
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/SenseType" }
				preferredVisible: dataItem.valid

				ListRadioButtonGroup {
					//% "Sensor type"
					text: qsTrId("devicelist_tanksetup_sensor_type")
					dataItem: listItemComponent.dataItem
					optionModel: [
						{ display: CommonWords.voltage, value: 1 },
						{ display: CommonWords.current_amps, value: 2 },
					]
				}
			}

			ListItemComponent {
				id: standard
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Standard" }
				preferredVisible: dataItem.valid

				ListRadioButtonGroup {
					//% "Standard"
					text: qsTrId("devicelist_tanksetup_standard")
					dataItem: listItemComponent.dataItem
					optionModel: [
						//% "European (0 to 180 ohm)"
						{ display: qsTrId("devicelist_tanksetup_european_(0_to_180_ohm)"), value: 0 },
						//% "US (240 to 30 ohm)"
						{ display: qsTrId("devicelist_tanksetup_us_(240_to_30_ohm)"), value: 1 },
						//% "Custom"
						{ display: qsTrId("devicelist_tanksetup_custom"), value: 2 },
					]
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/RawValueEmpty" }
				preferredVisible: dataItem.seen && (!standard.dataItem.valid || standard.dataItem.value === 2)

				ListSpinBox {
					//% "Sensor value when empty"
					text: qsTrId("devicelist_tanksetup_sensor_value_when_empty")
					suffix: rawUnit.value || ""
					decimals: rawUnit.displayDecimals
					stepSize: rawUnit.stepSize
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/RawValueFull" }
				preferredVisible: dataItem.seen && (!standard.dataItem.valid || standard.dataItem.value === 2)

				ListSpinBox {
					//% "Sensor value when full"
					text: qsTrId("devicelist_tanksetup_sensor_value_when_full")
					suffix: rawUnit.value || ""
					decimals: rawUnit.displayDecimals
					stepSize: rawUnit.stepSize
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				ListRadioButtonGroup {
					//% "Fluid type"
					text: qsTrId("devicelist_tanksetup_fluid_type")
					dataItem.uid: root.bindPrefix + "/FluidType"
					optionModel: Services.tanks.tankTypes.map(function(tankType) {
						return { display: VenusOS.tank_fluidTypeToText(tankType), value: tankType }
					})
				}
			}

			ListItemComponent {
				preferredVisible: dataItem.valid
				dataItem: VeQuickItem { uid: root.bindPrefix + "/ButaneRatio" }

				ListSpinBox {
					//% "Butane ratio"
					text: qsTrId("devicelist_tanksetup_butane_ratio")
					suffix: "%"
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				ListVolumeUnitRadioButtonGroup {}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Shape" }
				preferredVisible: dataItem.seen

				ListNavigation {
					//% "Custom shape"
					text: qsTrId("devicelist_tanksetup_custom_shape")

					onClicked: {
						Global.pageManager.pushPage("/pages/settings/devicelist/tank/PageTankShape.qml",
								{ "title": text, "bindPrefix": root.bindPrefix })
					}
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/FilterLength" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "Averaging time"
					text: qsTrId("devicelist_tanksetup_averaging_time")
					suffix: "s"
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/RawValue" }
				preferredVisible: dataItem.valid

				ListText {
					//% "Sensor value"
					text: qsTrId("devicelist_tanksetup_sensor_value")
					secondaryText: dataItem.valid ? Units.formatNumber(dataItem.value, rawUnit.displayDecimals) + (rawUnit.value || "") : "--"
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Alarms/Low/Enable" }
				preferredVisible: dataItem.seen

				ListNavigation {
					text: CommonWords.low_level_alarm
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/devicelist/tank/PageTankAlarm.qml",
								{ "title": text, "bindPrefix": root.bindPrefix + "/Alarms/Low" })
					}
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Alarms/High/Enable" }
				preferredVisible: dataItem.seen

				ListNavigation {
					text: CommonWords.high_level_alarm
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/devicelist/tank/PageTankAlarm.qml",
								{ "title": text, "bindPrefix": root.bindPrefix + "/Alarms/High" })
					}
				}
			}
		}
	}

	VeQuickItem {
		id: rawUnit

		// The possible values here are not well defined. The doco says: "can be V, and probably also mA and R or O."
		// At least one installation uses "cm".
		// Resistive tank sensors (European 0-180Ω, US 240-30Ω, Custom) publish "Ω" or
		// its ASCII equivalent "O". 1 decimal place and 0.1 Ω step are appropriate for
		// resistance values in the tens-to-hundreds-of-ohms range.
		readonly property int displayDecimals: {
			switch (value) {
			case "cm":
			case "Ω":
			case "O":
				return 1
			default:
				return 3
			}
		}

		readonly property real stepSize: {
			switch (value) {
			case "cm":
			case "Ω":
			case "O":
				return 0.1
			default:
				return 0.005
			}
		}

		uid: root.bindPrefix + "/RawUnit"
	}
}
