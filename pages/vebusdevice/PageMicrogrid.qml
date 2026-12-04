/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	required property string bindPrefix

	//% "Microgrid"
	title: qsTrId("microgrid")

	function _generatePreset(size, median, lowerBound, upperBound, stepSize, decimals) {
		// Creates a set of values, close to the median value, within two stepSize to use as SpinBox presets.
		// It defines the functions bounds, compensates for median values at boundary edges and uses these
		// values to generate the specified neighbourhood values and outputs the values with decimal places.
		const from = Math.min(Math.max(lowerBound, median - (stepSize * Math.floor(size/2))), upperBound - (stepSize * (size - 1)))
		const to = Math.max(Math.min(upperBound, median + (stepSize * Math.floor(size/2))), lowerBound + (stepSize * (size - 1)))
		const array = Array.from({ length: ((to - from) / stepSize) + 1 }, (_, i) => (from + i * stepSize) )
		return array.map(function(v) { return { value: v.toFixed(decimals) } } )
	}

	component MicrogridModeListText: ListText {
		//% "Active mode"
		text: qsTrId("page_microgrid_active_mode")
		secondaryText: VenusOS.microgridModeToText(mode.value, externalControl.value)
	}

	component MicrogridListSpinBoxRangeComponent: ListItemComponent {
		id: spinBoxRangeComponent

		required property int decimals
		readonly property VeQuickItem dataItemFrom: VeQuickItem { decimals: spinBoxRangeComponent.decimals }
		readonly property VeQuickItem dataItemTo: VeQuickItem { decimals: spinBoxRangeComponent.decimals }
		readonly property VeQuickItem dataItemModifiedFrom: VeQuickItem {}
		readonly property VeQuickItem dataItemModifiedTo: VeQuickItem {}
	}

	component MicrogridListSpinBox: ListSpinBox {
		required property VeQuickItem dataItemModified
		property real customDefaultFrom: 0
		property real customDefaultTo: Global.int32Max

		readonly property bool _dataItemBoundsAreDefaults: dataItem.defaultMin === 0 && dataItem.defaultMax === Global.int32Max

		textFormat: Text.RichText // for super/sub support
		readOnly: !externalControl.valid || externalControl.value !== VenusOS.MicrogridExternalControl_Standalone

		from: _dataItemBoundsAreDefaults ? customDefaultFrom : dataItem.min
		to: _dataItemBoundsAreDefaults ? customDefaultTo : dataItem.max

		decimals: 2
		stepSize: 0.01
		presets: Array.from({ length: 5 }, (_, i) => from + i * (to - from)/4).map(function(v) { return { value: v.toFixed(decimals) } })
		buttonBorderColor: dataItemModified.value === 1 ? Theme.color_button_on_border_modified : FastUtils.invalidColor()
	}

	component MicrogridListQuantity: ListQuantity {
		textFormat: Text.RichText
		decimals: 2
		formatHints: Units.NoDecimalAdjustment
	}

	component ListValueRange: ListText {
		property int unitType: VenusOS.Units_None
		property alias dataItemFrom: dataItemFrom
		property alias dataItemTo: dataItemTo
		property alias quantityInfoFrom: fromInfo
		property alias quantityInfoTo: toInfo

		//: Describes a range from one quantity to another, e.g. "30W to 60W".
		//: The first argument is the first quantity, the second argument is the units of the first quantity,
		//: the third argument is the second quantity, the fourth argument is the units of the second quantity.
		//% "%1%2 to %3%4"
		secondaryText: qsTrId("page_microgrid_from_p1_to_p2").arg(fromInfo.number).arg(Units.defaultUnitString(unitType)).arg(toInfo.number).arg(Units.defaultUnitString(unitType))

		QuantityInfo {
			id: fromInfo

			unitType: parent && parent.unitType ? parent.unitType : VenusOS.Units_None
			value: dataItemFrom.valid ? dataItemFrom.value : NaN
			decimals: 2
			formatHints: Units.NoDecimalAdjustment
		}

		QuantityInfo {
			id: toInfo

			unitType: parent && parent.unitType ? parent.unitType : VenusOS.Units_None
			value: dataItemTo.valid ? dataItemTo.value : NaN
			decimals: 2
			formatHints: Units.NoDecimalAdjustment
		}

		VeQuickItem {
			id: dataItemFrom
		}

		VeQuickItem {
			id: dataItemTo
		}
	}

	GradientListView {
		model: loader.item

		Loader {
			id: loader

			sourceComponent: {
				if (!mode.valid) {
					return null
				}

				switch (mode.value) {
				case VenusOS.MicrogridMode_GridForming:
					return gridFormingModel
				case VenusOS.MicrogridMode_GridFollowing:
					return gridFollowingModel
				case VenusOS.MicrogridMode_HybridDroop:
					return hybridDroopModel
				default:
					return null
				}
			}
		}
	}

	Component {
		id: hybridDroopModel

		ListItemComponentModel {
			id: hybridDroopModelObject

			readonly property bool _showApplyAllParameters: externalControl.valid
					&& externalControl.value === VenusOS.MicrogridExternalControl_Standalone
								&& (p0.dataItemModified.value === 1
								|| f0.dataItemModified.value === 1
								|| fpDroop.dataItemModified.value === 1
								|| q0.dataItemModified.value === 1
								|| u0.dataItemModified.value === 1
								|| uqDroop.dataItemModified.value === 1
								|| p0Range.dataItemModifiedFrom.value === 1
								|| p0Range.dataItemModifiedTo.value === 1
								|| q0Range.dataItemModifiedFrom.value === 1
								|| q0Range.dataItemModifiedTo.value === 1)

			ListItemComponent {
				MicrogridModeListText {}
			}

			/* Chart feature is hidden, pending review. See issue #3099.
			ListDroopGraph {
				// reference values
				p0Value: p0.value
				p0LowerValue: p0Range.dataItemFrom.value
				p0UpperValue: p0Range.dataItemTo.value
				f0Value: f0.value
				fpDroop: fpDroop.value

				q0Value: q0.value
				q0LowerValue: q0Range.dataItemFrom.value
				q0UpperValue: q0Range.dataItemTo.value
				u0Value: u0.value
				uqDroop: uqDroop.value

				// operational values
				frequency: activeFrequency.value
				voltage: activeVoltage.value

				VeQuickItem {
					id: activeFrequency
					uid: root.bindPrefix + "/Ac/ActiveIn/L1/F"
				}
				VeQuickItem {
					id: activeVoltage
					uid: root.bindPrefix + "/Ac/ActiveIn/L1/V"
				}
			}
			*/

			ListItemComponent {
				SettingsListHeader {
					//% "Hybrid droop parameters"
					text: qsTrId("page_microgrid_hybrid_droop_parameters")
				}
			}

			ListItemComponent {
				id: p0

				readonly property VeQuickItem dataItemModified: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/P0/Modified" }
				dataItem: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/P0/Value" }

				MicrogridListSpinBox {
					//% "Reference active power (P<sub>0</sub>)"
					text: qsTrId("page_microgrid_reference_active_power_p0")
					dataItem: p0.dataItem
					dataItemModified: p0.dataItemModified
					from: p0Range.dataItemFrom.value
					to: p0Range.dataItemTo.value
					suffix: Units.defaultUnitString(VenusOS.Units_Percentage)
				}
			}

			ListItemComponent {
				id: f0

				readonly property VeQuickItem dataItemModified: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/F0/Modified" }
				dataItem: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/F0/Value" }

				MicrogridListSpinBox {
					//% "Reference frequency (f<sub>0</sub>)"
					text: qsTrId("page_microgrid_reference_frequency_f0")
					dataItem: f0.dataItem
					dataItemModified: f0.dataItemModified
					customDefaultFrom: 45
					customDefaultTo: 65
					presets: root._generatePreset(5, value, from, to, stepSize * 10, decimals)
					suffix: Units.defaultUnitString(VenusOS.Units_Hertz)
				}
			}

			ListItemComponent {
				id: fpDroop

				readonly property VeQuickItem dataItemModified: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/FPDroop/Modified" }
				dataItem: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/FPDroop/Value" }

				MicrogridListSpinBox {
					//% "Frequency droop slope (droop<sub>fP</sub>)"
					text: qsTrId("page_microgrid_frequency_droop_slope")
					dataItem: fpDroop.dataItem
					dataItemModified: fpDroop.dataItemModified
					customDefaultFrom: 1
					customDefaultTo: 20
					presets: root._generatePreset(5, value, from, to, stepSize * 50, decimals)
					suffix: Units.defaultUnitString(VenusOS.Units_Percentage)
				}
			}

			ListItemComponent {
				id: q0

				readonly property VeQuickItem dataItemModified: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/Q0/Modified" }
				dataItem: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/Q0/Value" }

				MicrogridListSpinBox {
					//% "Reference reactive power (Q<sub>0</sub>)"
					text: qsTrId("page_microgrid_reference_reactive_power")
					dataItem: q0.dataItem
					dataItemModified: q0.dataItemModified
					from: q0Range.dataItemFrom.value
					to: q0Range.dataItemTo.value
					suffix: Units.defaultUnitString(VenusOS.Units_Percentage)
				}
			}

			ListItemComponent {
				id: u0

				readonly property VeQuickItem dataItemModified: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/U0/Modified" }
				dataItem: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/U0/Value" }

				MicrogridListSpinBox {
					//% "Reference Voltage (U<sub>0</sub>)"
					text: qsTrId("page_microgrid_reference_voltage")
					dataItem: u0.dataItem
					dataItemModified: u0.dataItemModified

					// defaults should support 120V and 240V systems
					customDefaultFrom: 95
					customDefaultTo: 270
					presets: root._generatePreset(5, value, from, to, stepSize * 500, decimals)
					suffix: Units.defaultUnitString(VenusOS.Units_Volt_AC)
				}
			}

			ListItemComponent {
				id: uqDroop

				readonly property VeQuickItem dataItemModified: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/UQDroop/Modified" }
				dataItem: VeQuickItem { uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/UQDroop/Value" }

				MicrogridListSpinBox {
					//% "Voltage droop slope (droop<sub>UQ</sub>)"
					text: qsTrId("page_microgrid_voltage_droop_slope")
					dataItem: uqDroop.dataItem
					dataItemModified: uqDroop.dataItemModified
					customDefaultFrom: 1
					customDefaultTo: 20
					presets: root._generatePreset(5, value, from, to, stepSize * 50, decimals)
					suffix: Units.defaultUnitString(VenusOS.Units_Percentage)
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "Minimum and maximum parameters"
					text: qsTrId("page_microgrid_minimum_and_maximum_parameters")
				}
			}

			MicrogridListSpinBoxRangeComponent {
				id: p0Range

				decimals: 2
				dataItemFrom.uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/Pmin/Value"
				dataItemModifiedFrom.uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/Pmin/Modified"
				dataItemTo.uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/Pmax/Value"
				dataItemModifiedTo.uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/Pmax/Modified"

				ListSpinBoxRange {
					//% "Allowed active power range"
					text: qsTrId("page_microgrid_allowed_active_power_range")
					readOnly: !externalControl.valid || externalControl.value !== VenusOS.MicrogridExternalControl_Standalone

					dataItemFrom: p0Range.dataItemFrom
					dataItemModifiedFrom: p0Range.dataItemModifiedFrom
					rangeModelFrom.minimumValue: -200
					rangeModelFrom.maximumValue: 200
					rangeModelFrom.stepSize: 0.01

					dataItemTo: p0Range.dataItemTo
					dataItemModifiedTo: p0Range.dataItemModifiedTo
					rangeModelTo.minimumValue: -200
					rangeModelTo.maximumValue: 200
					rangeModelTo.stepSize: 0.01

					unit: VenusOS.Units_Percentage
					decimals: p0Range.decimals
				}
			}

			MicrogridListSpinBoxRangeComponent {
				id: q0Range

				decimals: 2
				dataItemFrom.uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/QMin/Value"
				dataItemModifiedFrom.uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/QMin/Modified"
				dataItemTo.uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/QMax/Value"
				dataItemModifiedTo.uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/QMax/Modified"

				ListSpinBoxRange {
					//% "Allowed reactive power range"
					text: qsTrId("page_microgrid_allowed_reactive_power_range")
					readOnly: !externalControl.valid || externalControl.value !== VenusOS.MicrogridExternalControl_Standalone

					dataItemFrom: q0Range.dataItemFrom
					dataItemModifiedFrom: q0Range.dataItemModifiedFrom
					rangeModelFrom.minimumValue: -70
					rangeModelFrom.maximumValue: 70
					rangeModelFrom.stepSize: 0.01

					dataItemTo: q0Range.dataItemTo
					dataItemModifiedTo: q0Range.dataItemModifiedTo
					rangeModelTo.minimumValue: -70
					rangeModelTo.maximumValue: 70
					rangeModelTo.stepSize: 0.01

					unit: VenusOS.Units_Percentage
					decimals: q0Range.decimals
				}
			}

			ListItemComponent {
				preferredVisible: hybridDroopModelObject._showApplyAllParameters

				SettingsListHeader {
					text: "" // Blank section padding
				}
			}

			ListItemComponent {
				preferredVisible: hybridDroopModelObject._showApplyAllParameters

				ListButton {
					//% "Apply all parameters"
					text: qsTrId("page_microgrid_apply_all_parameters")
					//% "Apply"
					secondaryText: qsTrId("page_microgrid_apply")

					buttonBorderColor: Theme.color_button_on_border_modified
					buttonBackgroundColor: Theme.color_button_on_background_modified
					buttonColor: Theme.color_button_on_background_modified_text

					onClicked: applyAll.setValue(1)

					VeQuickItem {
						id: applyAll
						uid: root.bindPrefix + "/MicroGrid/DroopModeParameters/ActivateAndStore"
					}
				}
			}
		}
	}

	Component {
		id: gridFollowingModel

		ListItemComponentModel {
			ListItemComponent {
				MicrogridModeListText {}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "P-Q direct drive settings"
					text: qsTrId("page_microgrid_p_q_direct_drive_settings")
				}
			}

			ListItemComponent {
				MicrogridListQuantity {
					//% "Active power setpoint (P)"
					text: qsTrId("page_microgrid_active_power_setpoint_p")
					dataItem.uid: root.bindPrefix + "/MicroGrid/DirectDrivePQ/P"
					unit: VenusOS.Units_Percentage
				}
			}

			ListItemComponent {
				MicrogridListQuantity {
					//% "Reactive power setpoint (Q)"
					text: qsTrId("page_microgrid_reactive_power_setpoint_q")
					dataItem.uid: root.bindPrefix + "/MicroGrid/DirectDrivePQ/Q"
					unit: VenusOS.Units_Percentage
				}
			}

			ListItemComponent {
				ListValueRange {
					//% "Allowed frequency range"
					text: qsTrId("page_microgrid_allowed_frequency_range")
					unitType: VenusOS.Units_Hertz
					dataItemFrom.uid: root.bindPrefix + "/MicroGrid/DirectDrivePQ/Fmin"
					dataItemTo.uid: root.bindPrefix + "/MicroGrid/DirectDrivePQ/Fmax"
				}
			}

			ListItemComponent {
				ListValueRange {
					//% "Allowed voltage range"
					text: qsTrId("page_microgrid_allowed_voltage_range")
					unitType: VenusOS.Units_Volt_AC
					dataItemFrom.uid: root.bindPrefix + "/MicroGrid/DirectDrivePQ/Umin"
					dataItemTo.uid: root.bindPrefix + "/MicroGrid/DirectDrivePQ/Umax"
				}
			}
		}
	}

	Component {
		id: gridFormingModel

		ListItemComponentModel {
			ListItemComponent {
				MicrogridModeListText {}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "V-f direct drive settings"
					text: qsTrId("page_microgrid_v_f_direct_drive_settings")
				}
			}

			ListItemComponent {
				MicrogridListQuantity {
					//% "Voltage setpoint (U)"
					text: qsTrId("page_microgrid_voltage_setpoint")
					dataItem.uid: root.bindPrefix + "/MicroGrid/DirectDriveVf/U"
					unit: VenusOS.Units_Volt_AC
				}
			}

			ListItemComponent {
				MicrogridListQuantity {
					//% "Frequency setpoint (f)"
					text: qsTrId("page_microgrid_frequency_setpoint")
					dataItem.uid: root.bindPrefix + "/MicroGrid/DirectDriveVf/F"
					unit: VenusOS.Units_Hertz
				}
			}
		}
	}

	VeQuickItem {
		id: mode
		uid: root.bindPrefix + "/MicroGrid/Mode"
	}

	VeQuickItem {
		id: externalControl
		uid: root.bindPrefix + "/MicroGrid/ExternalControl"
	}

	VeQuickItem {
		id: microgridError

		uid: root.bindPrefix + "/MicroGrid/Error"
		onValueChanged: {
			if (valid && value !== 0) {
				Global.showToastNotification(VenusOS.Notification_Warning, VenusOS.microgrid_errorToText(value), 10000)
			}
		}
	}
}
