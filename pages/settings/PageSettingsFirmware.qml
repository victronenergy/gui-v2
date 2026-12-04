/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListText {
					text: CommonWords.firmware_version
					secondaryText: FirmwareVersion.versionText(dataItem.value, "venus")
					dataItem.uid: Services.platform.serviceUid + "/Firmware/Installed/Version"
				}
			}

			ListItemComponent {
				ListText {
					//% "Build date/time"
					text: qsTrId("settings_build_date_time")
					dataItem.uid: Services.platform.serviceUid + "/Firmware/Installed/Build"
				}
			}

			ListFirmwareImageTypeInstalledComponent { }

			ListItemComponent {
				ListNavigation {
					//% "Online updates"
					text: qsTrId("settings_online_updates")
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/PageSettingsFirmwareOnline.qml", { title: text })
					}
				}
			}

			ListItemComponent {
				preferredVisible: !Services.platform.isContainer

				ListNavigation {
					//% "Install firmware from SD/USB"
					text: qsTrId("settings_install_firmware_from_sd_usb")
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/PageSettingsFirmwareOffline.qml", { title: text })
					}
				}
			}

			ListItemComponent {
				preferredVisible: !Services.platform.isContainer

				ListNavigation {
					//% "Stored backup firmware"
					text: qsTrId("settings_stored_backup_firmware")
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/PageSettingsRootfsSelect.qml", { title: text })
					}
				}
			}

			ListItemComponent {
				preferredVisible: Services.platform.isContainer

				ListInfoLabel {
					//% "To update, pull a new container image."
					text: qsTrId("settings_firmware_container_update")
				}
			}
		}
	}
}
