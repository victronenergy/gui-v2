/*
** Copyright (C) 2024 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				id: signalk

				readonly property bool checked: dataItem.value === 1
				dataItem: VeQuickItem { uid: Services.platform.serviceUid + "/Services/SignalK/Enabled" }

				ListSwitch {
					//% "Signal K"
					text: qsTrId("settings_large_signal_k")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				preferredVisible: signalk.checked

				ListLink {
					//% "Access Signal K"
					text: qsTrId("settings_large_access_signal_k")
					url: BackendConnection.signalKUrl
				}
			}
		}
	}
}
