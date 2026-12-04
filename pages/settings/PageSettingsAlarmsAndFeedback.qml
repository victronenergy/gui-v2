/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	GradientListView {
		id: settingsListView

		model: ListItemComponentModel {
			ListItemComponent {
				dataItem: VeQuickItem { uid: Services.system.serviceUid + "/Buzzer/State" }
				preferredVisible: dataItem.valid

				ListSwitch {
					//% "Audible alarm"
					text: qsTrId("settings_audible_alarm")
					dataItem.uid: Services.settings.serviceUid + "/Settings/Alarm/Audible"
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/LEDs/Enable" }
				preferredVisible: dataItem.valid

				ListSwitch {
					//% "Enable status LEDs"
					text: qsTrId("settings_enable_status_leds")
					dataItem: listItemComponent.dataItem
				}
			}
		}
	}
}
