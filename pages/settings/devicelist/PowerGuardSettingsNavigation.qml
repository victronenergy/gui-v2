/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListQuantityGroupNavigation {
	id: root

	required property string bindPrefix

	readonly property bool _anyPhaseLimited: l1.limited || l2.limited || l3.limited
	readonly property bool _showLimits: active.value !== 0 && (powerLimit.limited || _anyPhaseLimited)
	readonly property bool _showPhases: _showLimits && _anyPhaseLimited
	readonly property bool _isSinglePhase: [l1, l2, l3].filter(l => l.valid).length === 1
	readonly property bool _hasLimits: powerLimit.valid || l1.valid || l2.valid || l3.valid
	readonly property string _notLimitedSummary: CommonWords.not_limited

	function getPhaseDisplayText(phase, value) {
		const displayValue = Units.getCombinedDisplayText(VenusOS.Units_Amp, value === -1 ? NaN : value )
		return root._isSinglePhase ? displayValue : phase + " " + displayValue
	}

	preferredVisible: active.valid || _hasLimits

	// The switch on the sub-page is only shown to super users, so without any limits the page would
	// be empty for other users.
	interactive: _hasLimits || Services.settings.canAccess(VenusOS.User_AccessType_SuperUser)

	quantityModel: QuantityObjectModel {
		filterType: QuantityObjectModel.HasValue
		QuantityObject { object: root._showLimits ? null : root; key: "_notLimitedSummary" }
		QuantityObject { object: root._showLimits && powerLimit.limited ? powerLimit : null; key: "displayText" }
		QuantityObject { object: root._showPhases && l1.valid ? l1 : null; key: "displayText" }
		QuantityObject { object: root._showPhases && l2.valid ? l2 : null; key: "displayText" }
		QuantityObject { object: root._showPhases && l3.valid ? l3 : null; key: "displayText" }
	}

	onClicked: {
		Global.pageManager.pushPage(powerguardOptionsComponent, {
			title: text,
		})
	}

	component LimitSpinBoxComponent: ListItemComponent {

		property string text
		property string suffix: Units.defaultUnitString(VenusOS.Units_Amp)
		property int decimals: 1
		property bool limitsEnabled: true

		preferredVisible: dataItem.valid

		ListSpinBox {
			id: listSpinBox
			text: listItemComponent.text
			dataItem: listItemComponent.dataItem
			// Users who cannot see the switch are not shown limits that are not in use.
			secondaryText: dataItem.value !== -1 && (listItemComponent.limitsEnabled || !readOnly)
							? Units.formatNumber(value, decimals) + suffix
							: readOnly ? CommonWords.not_limited : "--"
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			readOnly: !userHasWriteAccess
			suffix: listItemComponent.suffix
			decimals: listItemComponent.decimals
		}
	}

	Component {
		id: powerguardOptionsComponent

		Page {
			id: powerguardOptionsPage

			GradientListView {
				model: ListItemComponentModel {
					ListItemComponent {
						dataItem: active
						preferredVisible: dataItem.valid
						showAccessLevel: VenusOS.User_AccessType_SuperUser

						ListSwitch {
							text: CommonWords.enable
							dataItem: listItemComponent.dataItem
							writeAccessLevel: VenusOS.User_AccessType_SuperUser
						}
					}

					LimitSpinBoxComponent {
						text: CommonWords.power_watts
						dataItem: powerLimit
						limitsEnabled: active.value !== 0
						suffix: Units.defaultUnitString(VenusOS.Units_Watt)
						decimals: 0
					}

					LimitSpinBoxComponent {
						//% "L1 current"
						text: root._isSinglePhase ? CommonWords.current_amps : qsTrId("powerguard_l1_current_limit")
						dataItem: l1
						limitsEnabled: active.value !== 0
					}

					LimitSpinBoxComponent {
						//% "L2 current"
						text: root._isSinglePhase ? CommonWords.current_amps : qsTrId("powerguard_l2_current_limit")
						dataItem: l2
						limitsEnabled: active.value !== 0
					}

					LimitSpinBoxComponent {
						//% "L3 current"
						text: root._isSinglePhase ? CommonWords.current_amps : qsTrId("powerguard_l3_current_limit")
						dataItem: l3
						limitsEnabled: active.value !== 0
					}
				}
			}
		}
	}

	VeQuickItem {
		id: active
		uid: root.bindPrefix + "/Active"
	}
	VeQuickItem {
		id: powerLimit
		readonly property bool limited: valid && value !== -1
		readonly property string displayText: Units.getCombinedDisplayText(VenusOS.Units_Watt, value === -1 ? NaN : value)
		uid: root.bindPrefix + "/Ac/Power"
	}
	VeQuickItem {
		id: l1
		readonly property bool limited: valid && value !== -1
		readonly property string displayText: getPhaseDisplayText("L1", value)
		uid: root.bindPrefix + "/Ac/L1/Current"
	}
	VeQuickItem {
		id: l2
		readonly property bool limited: valid && value !== -1
		readonly property string displayText: getPhaseDisplayText("L2", value)
		uid: root.bindPrefix + "/Ac/L2/Current"
	}
	VeQuickItem {
		id: l3
		readonly property bool limited: valid && value !== -1
		readonly property string displayText: getPhaseDisplayText("L3", value)
		uid: root.bindPrefix + "/Ac/L3/Current"
	}
}
