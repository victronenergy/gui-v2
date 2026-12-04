/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property int hub4Mode

	VeQuickItem {
		id: doNotFeedInvOvervoltage
		uid: Services.system.veBus.serviceUid ? Services.system.veBus.serviceUid + "/Hub4/DoNotFeedInOvervoltage" : ""
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				id: acFeedin

				readonly property bool checked: dataItem.value === 0 // value is inverted, so 0=checked

				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/PreventFeedback" }
				preferredVisible: hub4Mode !== VenusOS.Ess_Hub4ModeState_Disabled

				ListSwitch {
					//% "AC-coupled PV - feed in excess"
					text: qsTrId("settings_ess_ac_coupled_pv")
					dataItem: listItemComponent.dataItem
					invertSourceValue: true
				}
			}

			ListItemComponent {
				id: feedInDc

				readonly property bool checked: dataItem.value === 1

				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/OvervoltageFeedIn" }
				preferredVisible: hub4Mode !== VenusOS.Ess_Hub4ModeState_Disabled
						&& doNotFeedInvOvervoltage.valid

				ListSwitch {
					//% "DC-coupled PV - feed in excess"
					text: qsTrId("settings_ess_dc_coupled_pv")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				id: restrictFeedIn

				readonly property bool checked: maxFeedInPower.dataItem.value >= 0

				preferredVisible: acFeedin.checked || feedInDc.checked

				ListSwitch {
					//% "Limit system feed-in"
					text: qsTrId("settings_ess_limit_system_feed_in")
					checked: restrictFeedIn.checked
					onClicked: {
						if (maxFeedInPower.dataItem.value < 0) {
							maxFeedInPower.dataItem.setValue(1000)
						} else if (maxFeedInPower.dataItem.value >= 0) {
							maxFeedInPower.dataItem.setValue(-1)
						}
					}
				}
			}

			ListItemComponent {
				id: maxFeedInPower

				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/MaxFeedInPower" }
				preferredVisible: restrictFeedIn.effectiveVisible && restrictFeedIn.checked

				ListSpinBox {
					//% "Maximum feed-in"
					text: qsTrId("settings_ess_max_feed_in")
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Watt)
					from: 0
					to: 300000
					stepSize: 100
				}
			}

			ListItemComponent {
				id: feedInLimitingActive

				dataItem: VeQuickItem { uid: BackendConnection.serviceUidForType("hub4") +"/PvPowerLimiterActive" }
				preferredVisible: hub4Mode !== VenusOS.Ess_Hub4ModeState_Disabled
						&& dataItem.valid

				ListText {
					//% "Feed-in limiting active"
					text: qsTrId("settings_ess_feed_in_limiting_active")
					dataItem: listItemComponent.dataItem
					secondaryText: CommonWords.yesOrNo(feedInLimitingActive.dataItem.value)
				}
			}
		}
	}
}
