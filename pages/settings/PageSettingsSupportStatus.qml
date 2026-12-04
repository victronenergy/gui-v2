/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Controls.impl as CP
import QtQuick.Templates as T
import Victron.VenusOS

Page {
	id: root

	readonly property int fsModifiedState: fsModifiedStateItem.valid ? fsModifiedStateItem.value : -1
	readonly property int systemHooksState: systemHooksStateItem.valid ? systemHooksStateItem.value : -1
	readonly property bool isLatestReleaseFirmwareInstalled: firmwareInstalledVersionItem.valid && firmwareReleaseAvailableVersionItem.valid && firmwareInstalledVersionItem.value === firmwareReleaseAvailableVersionItem.value

	readonly property bool isClean: fsModifiedStateItem.value === VenusOS.ModificationChecks_FsModifiedState_Clean
		&& systemHooksStateItem.valid && !(systemHooksStateItem.value & VenusOS.ModificationChecks_SystemHooksState_HookLoadedAtStartup)
	readonly property bool isModified: fsModifiedStateItem.value === VenusOS.ModificationChecks_FsModifiedState_Modified
		|| (systemHooksStateItem.valid && (systemHooksStateItem.value & VenusOS.ModificationChecks_SystemHooksState_HookLoadedAtStartup))
	readonly property bool isRaspberry: modelItem.valid && modelItem.value.indexOf("Raspberry") !== -1
	readonly property bool isIntegrationRunning: modbusTcpItem.value !== 0
		|| (signalKItem.valid && signalKItem.value !== 0)
		|| (nodeRedItem.valid && nodeRedItem.value !== VenusOS.NodeRed_Mode_Disabled)

	function getSupportStateText() {
		if (isModified || isIntegrationRunning) {
			//% "Check items below"
			return qsTrId("pagesettingssupportstate_support_state_check_items")
		} else if (isRaspberry) {
			//% "Unsupported GX device"
			return qsTrId("pagesettingssupportstate_support_state_unsupported_gx_device")
		} else if (isClean) {
			//% "OK"
			return qsTrId("common_words_ok")
		} else {
			// fsModifiedStateItem.value is VenusOS.ModificationChecks_FsModifiedState_Unknown, but currently ignored
			//% "OK"
			return qsTrId("common_words_ok")
		}
	}

	function getSupportState() {
		if (isModified || isRaspberry) {
			// "Check items below" || "Unsupported GX device"
			return VenusOS.Alarm_Level_Alarm
		} else if (isIntegrationRunning) {
			// "Check items below"
			return VenusOS.Alarm_Level_Warning
		} else if (isClean) {
			// "OK"
			return VenusOS.Alarm_Level_OK
		} else {
			// "OK"
			return -1
		}
	}

	function scaleBytes(bytes) {
		if (bytes < 1024) {
			return bytes + " B"
		} else if (bytes < 1024 * 1024) {
			return (bytes / 1024).toFixed(1) + " KB"
		} else if (bytes < 1024 * 1024 * 1024) {
			return (bytes / 1024 / 1024).toFixed(1) + " MB"
		} else {
			return (bytes / 1024 / 1024 / 1024).toFixed(1) + " GB"
		}
	}

	function getFsModifiedStateText() {
		if (fsModifiedState === VenusOS.ModificationChecks_FsModifiedState_Clean) {
			//% "Clean"
			return qsTrId("pagesettingssupportstate_modifiedstate_clean")
		} else if (fsModifiedState === VenusOS.ModificationChecks_FsModifiedState_Modified) {
			//% "Modified"
			return qsTrId("pagesettingssupportstate_modifiedstate_modified")
		} else {
			//% "Not available on this device"
			return qsTrId("pagesettingssupportstate_modifiedstate_not_available_on_this_device")
		}
	}

	function getFsModifiedState() {
		if (fsModifiedState === VenusOS.ModificationChecks_FsModifiedState_Clean) {
			// "Clean"
			return VenusOS.Alarm_Level_OK
		} else if (fsModifiedState === VenusOS.ModificationChecks_FsModifiedState_Modified) {
			// "Modified"
			return VenusOS.Alarm_Level_Alarm
		} else {
			// "Not available on this device"
			return -1
		}
	}

	function getSystemHooksState() {
		if ((systemHooksState === 0)) {
			//% "Not installed"
			return qsTrId("pagesettingssupportstate_custom_startup_not_installed")
		} else if (!(systemHooksState & VenusOS.ModificationChecks_SystemHooksState_HookLoadedAtStartup)){
			if ((systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcLocalDisabled)
				&& (systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcSLocalDisabled)) {
				//% "Installed but disabled (rc.local and rcS.local)"
				return qsTrId("pagesettingssupportstate_custom_startup_installed_but_disabled_rc_local_rcS_local")
			} else if ((systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcLocalDisabled)) {
				//% "Installed but disabled (rc.local)"
				return qsTrId("pagesettingssupportstate_custom_startup_installed_but_disabled_rc_local")
			} else if ((systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcSLocalDisabled)) {
				//% "Installed but disabled (rcS.local)"
				return qsTrId("pagesettingssupportstate_custom_startup_installed_but_disabled_rcS_local")
			} else {
				// If there is no rc.local or rcS.local, then the systemHooksState is 0 and "Not installed" is returned
				//% "Installed but disabled, enables at next boot"
				return qsTrId("pagesettingssupportstate_custom_startup_installed_but_disabled_but_enable_next_boot")
			}
		} else if (systemHooksState & VenusOS.ModificationChecks_SystemHooksState_HookLoadedAtStartup){
			if ((systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcLocal)
				&& (systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcSLocal)) {
				//% "Installed and enabled (rc.local and rcS.local)"
				return qsTrId("pagesettingssupportstate_custom_startup_installed_and_enabled_rc_local_rcS_local")
			} else if ((systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcLocal)) {
				//% "Installed and enabled (rc.local)"
				return qsTrId("pagesettingssupportstate_custom_startup_installed_and_enabled_rc_local")
			} else if ((systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcSLocal)) {
				//% "Installed and enabled (rcS.local)"
				return qsTrId("pagesettingssupportstate_custom_startup_installed_and_enabled_rcS_local")
			} else {
				//% "Installed and enabled, disables at next boot"
				return qsTrId("pagesettingssupportstate_custom_startup_installed_and_enabled_but_disable_next_boot")
			}
		} else {
			//% "Unknown: %1"
			return qsTrId("pagesettingssupportstate_custom_startup_unknown").arg(systemHooksState)
		}
	}

	function getLatestReleaseFirmwareInstalled() {
		if (firmwareStateItem.valid && firmwareStateItem.value === FirmwareUpdater.Checking) {
			//% "Checking..."
			return qsTrId("pagesettingssupportstate_firmware_checking")
		} else if (firmwareStateItem.valid && firmwareStateItem.value === FirmwareUpdater.ErrorDuringChecking && !firmwareReleaseAvailableVersionItem.valid) {
			//% "Error while checking for firmware updates"
			return qsTrId("pagesettingssupportstate_firmware_online_check_failed")
		} else if (isLatestReleaseFirmwareInstalled) {
			//% "Yes"
			return qsTrId("common_words_yes")
		} else if (firmwareReleaseAvailableVersionItem.valid) {
			//: %1 = firmware version
			//% "No, %1 is available"
			return qsTrId("pagesettingssupportstate_firmware_no_available").arg(firmwareReleaseAvailableVersionItem.value)
		} else {
			//% "Unknown"
			return qsTrId("pagesettingssupportstate_firmware_unknown")
		}
	}

	VeQuickItem {
		id: modelItem
		uid: Services.platform.serviceUid + "/Device/Model"
	}
	VeQuickItem {
		id: firmwareInstalledVersionItem
		uid: Services.platform.serviceUid + "/Firmware/Installed/Version"
	}
	VeQuickItem {
		id: firmwareProgressItem
		uid: Services.platform.serviceUid + "/Firmware/Progress"
	}
	VeQuickItem {
		id: firmwareReleaseAvailableVersionItem
		uid: Services.platform.serviceUid + "/Firmware/Release/AvailableVersion"
	}
	VeQuickItem {
		id: firmwareReleaseCheckItem
		uid: Services.platform.serviceUid + "/Firmware/Release/Check"
	}
	VeQuickItem {
		id: firmwareReleaseInstallItem
		uid: Services.platform.serviceUid + "/Firmware/Release/Install"
	}
	VeQuickItem {
		id: firmwareStateItem
		uid: Services.platform.serviceUid + "/Firmware/State"
	}
	VeQuickItem {
		id: actionItem
		uid: Services.platform.serviceUid + "/ModificationChecks/Action"
	}
	VeQuickItem {
		id: dataPartitionFreeSpaceItem
		uid: Services.platform.serviceUid + "/ModificationChecks/DataPartitionFreeSpace"
	}
	VeQuickItem {
		id: sshKeyForRootPresentItem
		uid: Services.platform.serviceUid + "/ModificationChecks/SshKeyForRootPresent"
	}
	VeQuickItem {
		id: fsModifiedStateItem
		uid: Services.platform.serviceUid + "/ModificationChecks/FsModifiedState"
	}
	VeQuickItem {
		id: systemHooksStateItem
		uid: Services.platform.serviceUid + "/ModificationChecks/SystemHooksState"
	}
	VeQuickItem {
		id: signalKItem
		uid: Services.platform.serviceUid + "/Services/SignalK/Enabled"
	}
	VeQuickItem {
		id: nodeRedItem
		uid: Services.platform.serviceUid + "/Services/NodeRed/Mode"
	}
	VeQuickItem {
		id: modbusTcpItem
		uid: Services.settings.serviceUid + "/Settings/Services/Modbus"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListTextStatus {
					//% "Support status"
					text: qsTrId("pagesettingssupportstate_support_status")
					secondaryText: getSupportStateText()
					alarmStatus: getSupportState()
				}
			}

			ListItemComponent {
				ListTextStatus {
					//% "Device model"
					text: qsTrId("pagesettingssupportstate_device_model")
					secondaryText: modelItem.value || ""
					alarmStatus: isRaspberry ? VenusOS.Alarm_Level_Alarm : -1
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: Services.platform.serviceUid + "/Device/HQSerialNumber" }
				preferredVisible: dataItem.valid && dataItem.value != ""

				ListText {
					// Value is missing on older devices, therefore do not use colors on that
					//% "HQ serial number"
					text: qsTrId("pagesettingssupportstate_hq_serial_number")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				ListTextStatus {
					id: dataPartitionFreeSpace
					//% "Data partition free space"
					text: qsTrId("pagesettingssupportstate_data_free_space")
					secondaryText: scaleBytes(dataPartitionFreeSpaceItem.value)
					alarmStatus: dataPartitionFreeSpaceItem.value < 1024 * 1024 * 10 ? VenusOS.Alarm_Level_Alarm : -1
				}
			}

			ListItemComponent {
				ListText {
					//% "User SSH key present"
					text: qsTrId("pagesettingssupportstate_user_ssh_key_present")
					secondaryText: sshKeyForRootPresentItem.value === 1 ? qsTrId("common_words_yes") : qsTrId("common_words_no")
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "Modifications"
					text: qsTrId("pagesettingssupportstate_modifications")
				}
			}

			ListItemComponent {
				ListTextStatus {
					//% "Custom startup scripts"
					text: qsTrId("pagesettingssupportstate_custom_startup_scripts")
					secondaryText: getSystemHooksState()
					alarmStatus: systemHooksState < 4 ? -1 : systemHooksState < 16 ? VenusOS.Alarm_Level_Warning : VenusOS.Alarm_Level_Alarm
				}
			}

			ListItemComponent {
				preferredVisible: (systemHooksState & VenusOS.ModificationChecks_SystemHooksState_HookLoadedAtStartup)

				ListButton {
					//% "Disable custom startup scripts"
					text: qsTrId("pagesettingssupportstate_disable_custom_startup_scripts")
					//% "Disable and reboot now"
					secondaryText: qsTrId("pagesettingssupportstate_disable_and_reboot_now")
					onClicked: Global.dialogLayer.open(confirmDisableCustomStartupDialogComponent)

					Component {
						id: confirmDisableCustomStartupDialogComponent

						ModalWarningDialog {
							//% "Disable custom startup scripts"
							title: qsTrId("pagesettingssupportstate_disable_custom_startup_scripts")
							//% "Press 'OK' to disable custom startup scripts and reboot"
							description: qsTrId("pagesettingssupportstate_disable_custom_startup_scripts_description")
							dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
							onClosed: {
								if (result === T.Dialog.Accepted) {
									actionItem.setValue(VenusOS.ModificationChecks_Action_SystemHooksDisable)
									Services.platform.reboot()
									Qt.callLater(Global.dialogLayer.open, modalRebootingDialogComponent)
								}
							}
						}
					}
				}
			}

			ListItemComponent {
				preferredVisible: !(systemHooksState & VenusOS.ModificationChecks_SystemHooksState_HookLoadedAtStartup)
					&& ((systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcLocalDisabled)
						|| (systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcSLocalDisabled))

				ListButton {
					//% "Re-enable custom startup scripts"
					text: qsTrId("pagesettingssupportstate_re_enable_custom_startup_scripts")
					//% "Re-enable and reboot now"
					secondaryText: qsTrId("pagesettingssupportstate_re_enable_and_reboot_now")
					onClicked: Global.dialogLayer.open(confirmReenableCustomStartupDialogComponent)

					Component {
						id: confirmReenableCustomStartupDialogComponent

						ModalWarningDialog {
							//% "Re-enable custom startup scripts"
							title: qsTrId("pagesettingssupportstate_reenable_and_reboot_now")
							//% "Press 'OK' to re-enable custom startup scripts and reboot"
							description: qsTrId("pagesettingssupportstate_press_ok_to_reenable_and_reboot")
							dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
							onClosed: {
								if (result === T.Dialog.Accepted) {
									actionItem.setValue(VenusOS.ModificationChecks_Action_SystemHooksEnable)
									Services.platform.reboot()
									Qt.callLater(Global.dialogLayer.open, modalRebootingDialogComponent)
								}
							}
						}
					}
				}
			}

			ListItemComponent {
				ListTextStatus {
					//% "Operating system partition status"
					text: qsTrId("pagesettingssupportstate_operating_system_partition_status")
					secondaryText: getFsModifiedStateText()
					alarmStatus: getFsModifiedState()
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "Firmware"
					text: qsTrId("pagesettingssupportstate_firmware")
				}
			}

			ListItemComponent {
				ListText {
					//% "Installed firmware version"
					text: qsTrId("pagesettingssupportstate_installed_firmware_version")
					secondaryText: FirmwareVersion.versionText(firmwareInstalledVersionItem.value, "venus")
				}
			}

			ListFirmwareImageTypeInstalledComponent {
				//% "Installed image type"
				text: qsTrId("pagesettingssupportstate_installed_image_type")
			}

			ListItemComponent {
				preferredVisible: !Services.platform.isContainer

				ListTextStatus {
					//% "Latest official firmware version installed?"
					text: qsTrId("pagesettingssupportstate_latest_official_firmware_installed")
					secondaryText: getLatestReleaseFirmwareInstalled()
					alarmStatus: !isLatestReleaseFirmwareInstalled ? VenusOS.Alarm_Level_Alarm : -1
				}
			}

			ListItemComponent {
				preferredVisible: !Services.platform.isContainer

				ListButton {
					//% "Update the firmware to fix the modified state"
					text: qsTrId("pagesettingssupportstate_update_firmware_to_fix_modified_state")
					secondaryText: {
						if (Global.firmwareUpdate.state === FirmwareUpdater.DownloadingAndInstalling) {
							if (firmwareProgressItem.value) {
								//: Firmware update firmwareProgressItem. %1 = firmware version, %2 = current update progress
								//% "Updating %1 %2%"
								return qsTrId("pagesettingssupportstate_updating_progress").arg(Global.firmwareUpdate.onlineAvailableVersion).arg(firmwareProgressItem.value)
							} else {
								//: %1 = firmware version
								//% "Updating %1..."
								return qsTrId("pagesettingssupportstate_updating").arg(Global.firmwareUpdate.onlineAvailableVersion)
							}
						} else {
							if (firmwareReleaseAvailableVersionItem.valid) {
								return CommonWords.update_to_version.arg(firmwareReleaseAvailableVersionItem.value)
							} else {
								//: Update the firmware version
								//% "Update"
								return qsTrId("pagesettingssupportstate_update")
							}
						}
					}

					interactive: !Global.firmwareUpdate.busy
					writeAccessLevel: VenusOS.User_AccessType_User
					onClicked: Global.dialogLayer.open(confirmUpdateDialogComponent)

					Component {
						id: confirmUpdateDialogComponent

						ModalWarningDialog {
							//% "Update the firmware to fix the modified state"
							title: qsTrId("pagesettingssupportstate_update_firmware_to_fix_modified_state")
							//% "This will download and update rootfs with the latest official firmware.<br>Internet connectivity is required.<br>Press 'OK' to continue."
							description: qsTrId("pagesettingssupportstate_update_firmware_to_fix_modified_state_description")
							dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
							onClosed: {
								if (result === T.Dialog.Accepted) {
									if ((systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcLocal)
										|| (systemHooksState & VenusOS.ModificationChecks_SystemHooksState_RcSLocal)) {
										// If custom startup scripts are enabled, ask the user to disable them first
										Qt.callLater(Global.dialogLayer.open, confirmRefreshDisableStartupScriptsDialog)
									} else {
										// Start the firmware re-install
										firmwareReleaseInstallItem.setValue(1)
									}
								}
							}
						}
					}

					Component {
						id: confirmRefreshDisableStartupScriptsDialog

						ModalWarningDialog {
							//% "Custom startup scripts"
							title: qsTrId("pagesettingssupportstate_custom_startup_scripts")
							//% "Disable also custom startup scripts?"
							description: qsTrId("pagesettingssupportstate_disable_also_custom_startup_scripts")
							dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
							//% "Yes"
							acceptText: qsTrId("common_words_yes")
							//% "No"
							rejectText: qsTrId("common_words_no")
							onClosed: {
								if (result === T.Dialog.Accepted) {
									actionItem.setValue(VenusOS.ModificationChecks_Action_SystemHooksDisable)
								}

								// Start the firmware re-install
								firmwareReleaseInstallItem.setValue(1)
							}
						}
					}
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "Integrations"
					text: qsTrId("pagesettingssupportstate_integrations")
				}
			}

			ListItemComponent {
				ListTextStatus {
					id: modbusTcp
					//% "Modbus TCP server"
					text: qsTrId("pagesettingssupportstate_modbus_tcp_server")
					secondaryText: modbusTcpItem.value ? CommonWords.enabled : CommonWords.disabled
					alarmStatus: modbusTcpItem.value ? VenusOS.Alarm_Level_Warning : -1
				}
			}

			ListItemComponent {
				preferredVisible: signalKItem.valid

				ListTextStatus {
					//% "Signal K"
					text: qsTrId("pagesettingssupportstate_signal_k")
					secondaryText: signalKItem.valid && signalKItem.value ? CommonWords.enabled : CommonWords.disabled
					alarmStatus: signalKItem.valid && signalKItem.value ? VenusOS.Alarm_Level_Warning : -1
				}
			}

			ListItemComponent {
				preferredVisible: nodeRedItem.valid

				ListTextStatus {
					//% "Node-RED"
					text: qsTrId("pagesettingssupportstate_node_red")
					secondaryText: nodeRedItem.valid && nodeRedItem.value === VenusOS.NodeRed_Mode_Disabled
						? CommonWords.disabled : nodeRedItem.value === VenusOS.NodeRed_Mode_Enabled
							//% "Enabled (safe mode)"
							? CommonWords.enabled : qsTrId("settings_large_enabled_safe_mode")
					alarmStatus: nodeRedItem.valid && nodeRedItem.value !== VenusOS.NodeRed_Mode_Disabled ? VenusOS.Alarm_Level_Warning : -1
				}
			}

			ListItemComponent {
				PrimaryListLabel {
					id: warningDescriptionLabel
					//% "Items with a warning icon are supported and provided by Victron Energy, but using them incorrectly can affect system stability. In case of troubleshooting, disable those first."
					text: qsTrId("pagesettingssupportstate_items_with_warning_icon_description")
					color: Theme.color_font_secondary
					leftPadding: warningIcon.x + warningIcon.width + warningIcon.x/2

					CP.IconImage {
						id: warningIcon

						x: Theme.geometry_listItem_content_horizontalMargin
						y: warningDescriptionLabel.topPadding
						source: "qrc:/images/icon_warning_32.svg"
						color: Theme.color_warning
					}
				}
			}
		}
	}

	Component {
		id: modalRebootingDialogComponent

		ModalRebootingDialog { }
	}

	Component.onCompleted: {
		// Check for latest official firmware release
		if (firmwareReleaseCheckItem.valid && firmwareReleaseCheckItem.value === 0) {
			firmwareReleaseCheckItem.setValue(2)
		}

		// Run system integrity check when the page is opened
		actionItem.setValue(VenusOS.ModificationChecks_Action_StartCheck)
	}
}
