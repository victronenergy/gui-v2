/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Controls.impl as CP
import Victron.VenusOS

Page {
	id: root

	required property string bindPrefix
	required property Item settingsPage

	title: CommonWords.settings

	VeQuickItem {
		id: bmsControlled
		uid: root.bindPrefix + "/Settings/BmsPresent"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListOutputBatteryRadioButtonGroup {
					bindPrefix: root.bindPrefix
					settingsPage: root.settingsPage
				}
			}

			ListItemComponent {
				dataItem: bmsControlled
				preferredVisible: dataItem.valid

				ListText {
					text: CommonWords.bms_controlled
					secondaryText: CommonWords.yesOrNo(dataItem.value)
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				preferredVisible: bmsControlled.value === 1

				ListButton {
					text: CommonWords.bms_control
					secondaryText: CommonWords.reset
					onClicked: {
						bmsControlled.setValue(0)
					}
				}
			}

			ListItemComponent {
				preferredVisible: bmsControlled.value === 1

				ListInfoLabel {
					text: CommonWords.bms_control_info
				}
			}
		}
	}
}
