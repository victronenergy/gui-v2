/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property bool _autoUpdateDisabled: autoUpdate.value !== 1
	property bool _switchingEnabled: backupVersionItem.valid
	property bool _rebooting

	VeQuickItem {
		id: autoUpdate
		uid: Services.settings.serviceUid + "/Settings/System/AutoUpdate"
	}
	VeQuickItem {
		id: securityProfile
		uid: Services.settings.serviceUid + "/Settings/System/SecurityProfile"
	}
	VeQuickItem {
		id: currentVersionItem
		uid: Services.platform.serviceUid + "/Firmware/Installed/Version"
	}
	VeQuickItem {
		id: currentBuildItem
		uid: Services.platform.serviceUid + "/Firmware/Installed/Build"
	}
	VeQuickItem {
		id: backupVersionItem
		uid: Services.platform.serviceUid + "/Firmware/Backup/AvailableVersion"
	}
	VeQuickItem {
		id: backupBuildItem
		uid: Services.platform.serviceUid + "/Firmware/Backup/AvailableBuild"
	}
	VeQuickItem {
		id: activateBackup
		uid: Services.platform.serviceUid + "/Firmware/Backup/Activate"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				PrimaryListLabel {
					//% "This option allows you to switch between the current and the previous firmware version. No internet or sdcard needed."
					text: qsTrId("settings_firmware_version_switch_option")
				}
			}

			ListItemComponent {
				id: backupVersion
				preferredVisible: root._switchingEnabled

				ListButton {
					//: %1 = backup version, %2 = backup version build number
					//% "Firmware %1 (%2)"
					text: qsTrId("settings_firmware_backup_version").arg(backupVersionItem.value).arg(backupBuildItem.value)
					secondaryText: root._autoUpdateDisabled
						 //: Boot the system to a particular firmware version
						 //% "Boot"
					   ? qsTrId("settings_firmware_boot_to_version")
					   : CommonWords.disabled

					onClicked: {
						if (securityProfile.value === VenusOS.Security_Profile_Indeterminate) {
							//% "Switching firmware version is not possible without \"Local network security profile\" in "
							//% "\"Settings / General\" being selected."
							Global.showToastNotification(VenusOS.Notification_Info, qsTrId("settings_firmware_switching_not_possible_indeterminate_profile"), 10000)
							return
						}

						if (root._autoUpdateDisabled) {
							text = ""
							root._rebooting = true
							// TODO confirm whether we need to show "icon-restart-active" instead of the normal notification icon
							//: %1 = backup version
							//% "Rebooting to %1"
							Global.showToastNotification(VenusOS.Notification_Info, qsTrId("settings_firmware_rebooting_to").arg(backupVersionItem.value), 50000)
							activateBackup.setValue(1)
						} else {
							//% "Switching firmware version is not possible when auto update is set to \"Check and update\". Set auto update to \"Disabled\" or \"Check only\" to enable this option."
							Global.showToastNotification(VenusOS.Notification_Info, qsTrId("settings_firmware_switching_not_possible"), 10000)
						}
					}
				}
			}

			ListItemComponent {
				id: currentVersion
				preferredVisible: currentVersionItem.valid && root._switchingEnabled

				ListText {
					//: %1 = current firmware version, %2 = current firmware build number
					//% "Firmware %1 (%2)"
					text: qsTrId("settings_firmware_current_version").arg(currentVersionItem.value).arg(currentBuildItem.value)
					secondaryText: CommonWords.running_status
				}
			}

			ListItemComponent {
				preferredVisible: !currentVersion.effectiveVisible && !backupVersion.effectiveVisible && !root._rebooting

				ListText {
					//% "Backup firmware not available"
					text: qsTrId("settings_firmware_backup_not_available")
				}
			}
		}
	}
}
