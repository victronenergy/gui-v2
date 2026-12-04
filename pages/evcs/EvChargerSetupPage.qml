/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	required property string bindPrefix

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListAcInPositionRadioButtonGroup {
					bindPrefix: root.bindPrefix
				}
			}

			ListItemComponent {
				ListSwitch {
					//% "Autostart"
					text: qsTrId("evcs_autostart")
					dataItem.uid: root.bindPrefix + "/AutoStart"
				}
			}

			ListItemComponent {
				preferredVisible: dataItem.valid
				dataItem: VeQuickItem { uid: root.bindPrefix + "/EnableDisplay" }

				ListSwitch {
					//% "Lock charger display"
					text: qsTrId("evcs_lock_charger_display")
					dataItem: listItemComponent.dataItem
					invertSourceValue: true
				}
			}
		}
	}
}
