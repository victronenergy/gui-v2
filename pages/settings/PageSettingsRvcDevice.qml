/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix
	readonly property bool isLocalSender: manufacturer.value === 358 && vrmInstance.dataItem.valid

	VeQuickItem {
		id: manufacturer
		uid: root.bindPrefix + "/Manufacturer"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListText {
					text: CommonWords.model_name
					dataItem.uid: root.bindPrefix + "/ModelName"
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.manufacturer
					dataItem.uid: root.bindPrefix + "/ManufacturerName"
				}
			}

			ListItemComponent {
				ListText {
					//% "Source address"
					text: qsTrId("settings_rvc_source_address")
					secondaryText: Utils.toHexFormat(dataItem.value)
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
					dataItem.uid: root.bindPrefix + "/RvcUniqueNumber"
				}
			}

			ListItemComponent {
				id: vrmInstance

				dataItem: VeQuickItem { uid: root.bindPrefix + "/VrmInstance" }
				preferredVisible: root.isLocalSender

				ListText {
					text: CommonWords.vrm_instance
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				preferredVisible: root.isLocalSender
						&& Services.settings.canAccess(VenusOS.User_AccessType_Installer)

				ListNavigation {
					//% "Configuration"
					text: qsTrId("settings_rvc_configuration")
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/PageSettingsRvcDeviceConfiguration.qml",
							{ bindPrefix: root.bindPrefix, title: text })
					}
				}
			}
		}
	}
}
