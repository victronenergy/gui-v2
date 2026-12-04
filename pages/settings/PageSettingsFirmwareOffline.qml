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
				ListFirmwareCheckButton {
					//% "Check for updates on SD/USB"
					text: qsTrId("settings_firmware_check_for_updates_on_sd_usb")
					updateType: VenusOS.Firmware_UpdateType_Offline
				}
			}

			ListItemComponent {
				id: installUpdate
				preferredVisible: !!Global.firmwareUpdate.offlineAvailableVersion && !Global.firmwareUpdate.checkingForUpdate

				ListButton {
					//% "Firmware found"
					text: qsTrId("settings_firmware_found")
					secondaryText: {
						if (Global.firmwareUpdate.state === FirmwareUpdater.DownloadingAndInstalling) {
							//: %1 = firmware version
							//% "Installing %1"
							return qsTrId("settings_firmware_offline_installing").arg(Global.firmwareUpdate.offlineAvailableVersion)
						} else {
							return CommonWords.update_to_version.arg(Global.firmwareUpdate.offlineAvailableVersion)
						}
					}

					interactive: !Global.firmwareUpdate.busy
					writeAccessLevel: VenusOS.User_AccessType_User
					onClicked: {
						Global.firmwareUpdate.installUpdate(VenusOS.Firmware_UpdateType_Offline)
					}
				}
			}

			ListItemComponent {
				preferredVisible: installUpdate.preferredVisible
						&& Services.settings.canAccess(VenusOS.User_AccessType_SuperUser)

				ListText {
					//% "Firmware build date/time"
					text: qsTrId("settings_firmware_build_date_time")
					dataItem.uid: Services.platform.serviceUid + "/Firmware/Offline/AvailableBuild"
				}
			}

			ListItemComponent {
				ListMountStateButton {
					interactive: mounted && Global.firmwareUpdate.state !== FirmwareUpdater.DownloadingAndInstalling
				}
			}
		}
	}
}
