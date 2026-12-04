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
				dataItem: VeQuickItem { uid: root.bindPrefix + "/SystemSwitch" }
				preferredVisible: dataItem.valid

				ListText {
					//% "System switch"
					text: qsTrId("lynxionio_system_switch")
					secondaryText: CommonWords.enabledOrDisabled(dataItem.value)
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.allow_to_charge
					dataItem.uid: root.bindPrefix + "/Io/AllowToCharge"
					secondaryText: CommonWords.yesOrNo(dataItem.value)
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.allow_to_discharge
					dataItem.uid: root.bindPrefix + "/Io/AllowToDischarge"
					secondaryText: CommonWords.yesOrNo(dataItem.value)
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Io/ExternalRelay" }
				preferredVisible: dataItem.valid

				ListText {
					//% "External relay"
					text: qsTrId("lynxionio_external_relay")
					secondaryText: CommonWords.activeOrInactive(dataItem.value)
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Io/ProgrammableContact" }
				preferredVisible: dataItem.valid

				ListText {
					//% "Programmable contact"
					text: qsTrId("lynxionio_programmable_contact")
					secondaryText: CommonWords.activeOrInactive(dataItem.value)
					dataItem: listItemComponent.dataItem
				}
			}
		}
	}
}
