/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	required property Device device

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				dataItem: VeQuickItem { uid: root.device.serviceUid ? root.device.serviceUid + "/S2/0/RmSettings/MaxChargePower" : "" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "Maximum charging power"
					text: qsTrId("pagecontrollableloads_evcs_maximum_charging_power")
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Watt)
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.device.serviceUid ? root.device.serviceUid + "/S2/0/RmSettings/RememberEvPhases" : "" }
				preferredVisible: dataItem.valid

				ListSwitch {
					//% "Remember detected EV phases"
					text: qsTrId("pagecontrollableloads_evcs_remember_detected_ev_phases")
					dataItem: listItemComponent.dataItem
				}
			}
		}
	}
}
