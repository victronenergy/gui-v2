/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponentModel {
	id: root

	required property string bindPrefix
	readonly property bool locked: lock.valid && lock.value

	readonly property VeQuickItem lock: VeQuickItem {
		uid: root.bindPrefix + "/Settings/Battery/Locked"
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/NominalVoltage" }

		ListRadioButtonGroup {
			//% "Nominal voltage"
			text: qsTrId("batterysettingsbattery_nominal_voltage")
			dataItem: listItemComponent.dataItem
			optionModel: [
				//% "12 volt"
				{ display: qsTrId("batterysettingsbattery_12_volt"), value: 12 },
				//% "24 volt"
				{ display: qsTrId("batterysettingsbattery_24_volt"), value: 24 },
				//% "48 volt"
				{ display: qsTrId("batterysettingsbattery_48_volt"), value: 48 },
			]
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/Capacity" }

		ListSpinBox {
			//% "Capacity"
			text: qsTrId("batterysettingsbattery_capacity")
			interactive: dataItem.valid && !root.locked
			dataItem: listItemComponent.dataItem
			suffix: "Ah"
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/ChargedVoltage" }

		ListSpinBox {
			//% "Charged voltage"
			text: qsTrId("batterysettingsbattery_charged_voltage")
			interactive: dataItem.valid && !root.locked
			dataItem: listItemComponent.dataItem
			suffix: "V"
			decimals: 1
			stepSize: 0.1
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/TailCurrent" }

		ListSpinBox {
			//% "Tail current"
			text: qsTrId("batterysettingsbattery_tail_current")
			interactive: dataItem.valid && !root.locked
			dataItem: listItemComponent.dataItem
			suffix: "%"
			decimals: 1
			stepSize: 0.1
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/ChargedDetectionTime" }

		ListSpinBox {
			//% "Charged detection time"
			text: qsTrId("batterysettingsbattery_charged_detection_time")
			interactive: dataItem.valid && !root.locked
			dataItem: listItemComponent.dataItem
			suffix: "min"
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/PeukertExponent" }

		ListSpinBox {
			//% "Peukert exponent"
			text: qsTrId("batterysettingsbattery_peukert_exponent")
			interactive: dataItem.valid && !root.locked
			dataItem: listItemComponent.dataItem
			decimals: 2
			stepSize: 0.01
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/ChargeEfficiency" }

		ListSpinBox {
			//% "Charge efficiency factor"
			text: qsTrId("batterysettingsbattery_charge_efficiency_factor")
			interactive: dataItem.valid && !root.locked
			dataItem: listItemComponent.dataItem
			suffix: "%"
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/CurrentThreshold" }

		ListSpinBox {
			//% "Current threshold"
			text: qsTrId("batterysettingsbattery_current_threshold")
			interactive: dataItem.valid && !root.locked
			dataItem: listItemComponent.dataItem
			suffix: Units.defaultUnitString(VenusOS.Units_Amp)
			decimals: 2
			stepSize: 0.01
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/TTGAveragingPeriod" }

		ListSpinBox {
			//% "Time-to-go averaging period"
			text: qsTrId("batterysettingsbattery_time_to_go_averaging_period")
			interactive: dataItem.valid && !root.locked
			dataItem: listItemComponent.dataItem
			suffix: "min"
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid && dataItem.value !== 0
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/DischargeFloorLinkedToRelay" }

		PrimaryListLabel {
			//% "Note that changing the Time-to-go discharge floor setting also changes the Low state-of-charge setting in the relay menu."
			text: qsTrId("batterysettingsbattery_time_to_go_discharge_note")
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/DischargeFloor" }

		ListSpinBox {
			//% "Time-to-go discharge floor"
			text: qsTrId("batterysettingsbattery_time_to_go_discharge_floor")
			interactive: dataItem.valid && !root.locked
			dataItem: listItemComponent.dataItem
			suffix: "%"
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/CurrentOffset" }

		ListText {
			//% "Current offset"
			text: qsTrId("batterysettingsbattery_current_offset")
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/Synchronize" }

		ListButton {
			//% "Synchronise state-of-charge to 100%"
			text: qsTrId("batterysettingsbattery_synchronise_state_of_charge_to_100%")
			//: Trigger a synchronisation of the battery SOC
			//% "Sync"
			secondaryText: qsTrId("batterysettingsbattery_sync")
			interactive: !root.locked
			onClicked: listItemComponent.dataItem.setValue(1)
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/Battery/ZeroCurrent" }

		ListButton {
			//% "Calibrate zero current"
			text: qsTrId("batterysettingsbattery_calibrate_zero_current")
			//% "Set to 0"
			secondaryText: qsTrId("batterysettingsbattery_set_to_0")
			onClicked: listItemComponent.dataItem.setValue(1)
		}
	}
}

