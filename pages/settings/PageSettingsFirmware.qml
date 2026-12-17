/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	readonly property string _autoUpdateText: {
		switch (autoUpdateItem.value) {
		case VenusOS.Firmware_AutoUpdate_Disabled: return CommonWords.disabled
		case VenusOS.Firmware_AutoUpdate_CheckOnly: return CommonWords.firmware_check_only
		case VenusOS.Firmware_AutoUpdate_CheckAndUpdate: return CommonWords.firmware_check_and_update
		default: return ""
		}
	}

	// The chosen beta feed is shown by its id when the beta feed list does not include it.
	readonly property string _betaFeedName: Global.firmwareUpdate.betaFeedOptions.find(
			option => option.value === betaFeedItem.value)?.display || betaFeedItem.value || ""

	readonly property string _updateFeedText: {
		switch (releaseTypeItem.value) {
		case FirmwareUpdater.FirmwareRelease: return CommonWords.firmware_official_release
		case FirmwareUpdater.FirmwareCandidate:
			if (!betaFeedItem.value) {
				return CommonWords.firmware_beta_release
			}
			//: %1 = name of the chosen beta feed. Example: "Beta: 2026 Christmas release"
			//% "Beta: %1"
			return qsTrId("settings_firmware_beta_feed_chosen").arg(_betaFeedName)
		case FirmwareUpdater.FirmwareTesting: return CommonWords.firmware_testing_internal
		case FirmwareUpdater.FirmwareDevelop: return CommonWords.firmware_develop_internal
		default: return ""
		}
	}

	//: %1 = update feed, %2 = auto update setting
	//% "%1, %2"
	readonly property string _onlineUpdatesText: qsTrId("settings_online_updates_summary")
			.arg(_updateFeedText).arg(_autoUpdateText)

	VeQuickItem {
		id: autoUpdateItem
		uid: Services.settings.serviceUid + "/Settings/System/AutoUpdate"
	}

	VeQuickItem {
		id: releaseTypeItem
		uid: Services.settings.serviceUid + "/Settings/System/ReleaseType"
	}

	VeQuickItem {
		id: betaFeedItem
		uid: Services.settings.serviceUid + "/Settings/System/BetaFeed"
	}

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
					secondaryText: root._updateFeedText.length > 0 && root._autoUpdateText.length > 0 ? root._onlineUpdatesText : ""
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
