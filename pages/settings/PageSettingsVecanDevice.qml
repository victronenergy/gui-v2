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
				id: status
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Connected" }

				ListText {
					text: CommonWords.status
					secondaryText: CommonWords.onlineOrOffline(dataItem.value)
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.model_name
					dataItem.uid: root.bindPrefix + "/ModelName"
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.custom_name
					dataItem.uid: root.bindPrefix + "/CustomName"
				}
			}

			ListItemComponent {
				PrimaryListLabel {
					//% "Careful, for ESS systems, as well as systems with a managed battery, the CAN-bus device instance must remain configured to 0. See GX manual for more information."
					text: qsTrId("settings_vecan_instance_zero_warning")
				}
			}

			ListItemComponent {
				ListSpinBox {
					//% "VE.Can device instance"
					text: qsTrId("settings_vecan_device_instance")
					dataItem.uid: root.bindPrefix + "/DeviceInstance"
					enabled: status.dataItem.value === 1
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.manufacturer
					dataItem.uid: root.bindPrefix + "/Manufacturer"
				}
			}

			ListItemComponent {
				ListText {
					//% "Network address"
					text: qsTrId("settings_vecan_nad")
					dataItem.uid: root.bindPrefix + "/Nad"
				}
			}

			ListItemComponent {
				ListFirmwareVersion {
					bindPrefix: root.bindPrefix
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.serial_number
					dataItem.uid: root.bindPrefix + "/Serial"
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.unique_identity_number
					dataItem.uid: root.bindPrefix + "/N2kUniqueNumber"
				}
			}
		}
	}
}
