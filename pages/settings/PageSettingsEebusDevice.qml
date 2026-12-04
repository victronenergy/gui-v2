/*
** Copyright (C) 2026 Victron Energy B.V.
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
				ListSwitch {
					//% "Trusted"
					text: qsTrId("eebus_device_trusted")
					dataItem.uid: root.bindPrefix + "/Trusted"
					writeAccessLevel: VenusOS.User_AccessType_User
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.manufacturer
					dataItem.uid: root.bindPrefix + "/Brand"
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.model_name
					dataItem.uid: root.bindPrefix + "/Model"
				}
			}

			ListItemComponent {
				ListText {
					//% "Host"
					text: qsTrId("eebus_device_host")
					dataItem.uid: root.bindPrefix + "/Host"
				}
			}

			ListItemComponent {
				ListText {
					//% "SKI"
					text: qsTrId("eebus_device_ski")
					dataItem.uid: root.bindPrefix + "/Ski"
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.type
					dataItem.uid: root.bindPrefix + "/Type"
				}
			}

			ListItemComponent {
				ListSwitch {
					//% "Auto accept"
					text: qsTrId("eebus_device_auto_accept")
					dataItem.uid: root.bindPrefix + "/AutoAccept"
					interactive: false
				}
			}
		}
	}
}
