/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	readonly property bool _updateAvailable: !!Global.firmwareUpdate.onlineAvailableVersion && !Global.firmwareUpdate.checkingForUpdate
	// The chosen beta feed is an option even when the beta feed list does not include it, so that its
	// id is shown instead of "Unknown".
	readonly property var _betaFeedOptions: !betaFeedItem.valid || Global.firmwareUpdate.betaFeedOptions.some(option => option.value === betaFeedItem.value)
		? Global.firmwareUpdate.betaFeedOptions
		: Global.firmwareUpdate.betaFeedOptions.concat({ display: betaFeedItem.value, value: betaFeedItem.value })

	// After the user picks a feed, check for updates, because the available version is still from the
	// old feed, and on Beta release the check also lists the beta feeds. Wait until the setting has
	// the picked value, because the check reads the setting, and until any running check has ended,
	// because a second check does not run at the same time.
	property VeQuickItem _pickedItem
	property var _pickedValue

	function _checkWhenSet(item, value) {
		_pickedItem = item
		_pickedValue = value
		_startPendingCheck()
	}

	function _startPendingCheck() {
		if (_pickedItem && _pickedItem.value === _pickedValue && !Global.firmwareUpdate.busy) {
			_pickedItem = null
			Global.firmwareUpdate.checkForUpdate(VenusOS.Firmware_UpdateType_Online)
		}
	}

	Connections {
		target: Global.firmwareUpdate

		// Let FirmwareUpdate handle the end of the previous check first.
		function onBusyChanged() {
			Qt.callLater(root._startPendingCheck)
		}
	}

	VeQuickItem {
		id: largeImageSupport
		uid: Services.platform.serviceUid + "/Firmware/LargeImageSupport"
	}

	VeQuickItem {
		id: releaseTypeItem
		uid: Services.settings.serviceUid + "/Settings/System/ReleaseType"
		onValueChanged: root._startPendingCheck()
	}

	VeQuickItem {
		id: betaFeedItem
		uid: Services.settings.serviceUid + "/Settings/System/BetaFeed"
		onValueChanged: root._startPendingCheck()
	}

	GradientListView {
		model: ListItemComponentModel {

			ListItemComponent {
				ListRadioButtonGroup {
					//% "Auto update"
					text: qsTrId("settings_auto_update")
					dataItem.uid: Services.settings.serviceUid + "/Settings/System/AutoUpdate"
					writeAccessLevel: VenusOS.User_AccessType_User
					optionModel: [
						{ display: CommonWords.disabled, value: VenusOS.Firmware_AutoUpdate_Disabled },
						{ display: CommonWords.firmware_check_only, value: VenusOS.Firmware_AutoUpdate_CheckOnly },
						{ display: CommonWords.firmware_check_and_update, value: VenusOS.Firmware_AutoUpdate_CheckAndUpdate, readOnly: Services.platform.isContainer }
					]
				}
			}

			ListItemComponent {
				ListRadioButtonGroup {
					//% "Update feed"
					text: qsTrId("settings_update_feed")
					dataItem: releaseTypeItem
					optionModel: [
						{ display: CommonWords.firmware_official_release, value: FirmwareUpdater.FirmwareRelease },
						{ display: CommonWords.firmware_beta_release, value: FirmwareUpdater.FirmwareCandidate },
						{ display: CommonWords.firmware_testing_internal, value: FirmwareUpdater.FirmwareTesting, readOnly: !Services.settings.canAccess(VenusOS.User_AccessType_Service) },
						{ display: CommonWords.firmware_develop_internal, value: FirmwareUpdater.FirmwareDevelop, readOnly: true },
					]

					onOptionClicked: function(index) {
						root._checkWhenSet(dataItem, optionModel[index].value)
					}
				}
			}

			ListItemComponent {
				// Only a GX that has the BetaFeed setting supports beta feeds other than the regular beta.
				preferredVisible: releaseTypeItem.value === FirmwareUpdater.FirmwareCandidate && betaFeedItem.valid

				ListRadioButtonGroup {
					//% "Beta release feed"
					text: qsTrId("settings_firmware_beta_feed")
					dataItem: betaFeedItem
					optionModel: root._betaFeedOptions
					showOptionCaptionSeparator: true
					optionFooter: SettingsColumn {
						width: parent.width

						PrimaryListLabel {
							preferredVisible: text.length > 0
							text: {
								if (Global.firmwareUpdate.state === FirmwareUpdater.Checking) {
									//% "Checking for beta feeds..."
									return qsTrId("settings_firmware_checking_for_beta_feeds")
								}
								if (Global.firmwareUpdate.betaFeedsUnavailable) {
									//% "Could not get the beta feeds. Check the internet connection, then try again."
									return qsTrId("settings_firmware_beta_feeds_unavailable")
								}
								return ""
							}
						}

						// A hidden beta feed is not in the beta feed list until the user chooses it by its name.
						ListTextField {
							//: Label of a field in which the user enters the name of a beta feed that is not in the list
							//% "Other beta feed"
							text: qsTrId("settings_firmware_other_beta_feed")
							//% "Enter name"
							placeholderText: qsTrId("settings_firmware_enter_beta_feed_name")
							//% "For testers: enter the name of the beta feed you were given."
							caption: qsTrId("settings_firmware_other_beta_feed_caption")
							inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
							// Only Enter chooses the typed feed. The field loses focus after the user selects a feed in
							// the list, and a half-typed name must not replace that feed.
							validateOnFocusLost: false
							validateInput: function() {
								if (!Global.firmwareUpdate.betaFeedId(secondaryText)) {
									//: "feed" is a beta feed, a source of firmware updates
									//% "A feed name can only contain the letters a-z, digits and hyphens."
									return Utils.validationResult(VenusOS.InputValidation_Result_Error, qsTrId("settings_firmware_feed_name_invalid"))
								}
								return Utils.validationResult(VenusOS.InputValidation_Result_OK)
							}
							saveInput: function() {
								const feedId = Global.firmwareUpdate.betaFeedId(secondaryText)
								secondaryText = ""
								betaFeedItem.setValue(feedId)
								root._checkWhenSet(betaFeedItem, feedId)
							}
						}
					}

					onOptionClicked: function(index) {
						root._checkWhenSet(dataItem, optionModel[index].value)
					}
				}
			}

			ListItemComponent {
				preferredVisible: largeImageSupport.value === 1 && !Services.platform.isContainer

				ListRadioButtonGroup {
					text: CommonWords.image_type
					dataItem.uid: Services.settings.serviceUid + "/Settings/System/ImageType"
					optionModel: [
						{ display: CommonWords.firmware_type_normal, value: FirmwareUpdater.ImageTypeNormal },
						{ display: CommonWords.firmware_type_large, value: FirmwareUpdater.ImageTypeLarge },
					]
				}
			}

			ListItemComponent {
				ListFirmwareCheckButton {
					//% "Check for updates"
					text: qsTrId("settings_firmware_check_for_updates")
					updateType: VenusOS.Firmware_UpdateType_Online
				}
			}

			ListItemComponent {
				preferredVisible: root._updateAvailable && !Services.platform.isContainer

				ListButton {
					//% "Update available"
					text: qsTrId("settings_firmware_update_available")
					secondaryText: {
						if (Global.firmwareUpdate.state === FirmwareUpdater.DownloadingAndInstalling) {
							if (progress.value) {
								//: Firmware update progress. %1 = firmware version, %2 = current update progress
								//% "Installing %1 %2%"
								return qsTrId("settings_firmware_online_installing_progress").arg(Global.firmwareUpdate.onlineAvailableVersion).arg(progress.value)
							}
							//: %1 = firmware version
							//% "Installing %1..."
							return qsTrId("settings_firmware_online_installing").arg(Global.firmwareUpdate.onlineAvailableVersion)
						} else {
							return CommonWords.update_to_version.arg(Global.firmwareUpdate.onlineAvailableVersion)
						}
					}

					interactive: !Global.firmwareUpdate.busy
					writeAccessLevel: VenusOS.User_AccessType_User
					onClicked: {
						Global.firmwareUpdate.installUpdate(VenusOS.Firmware_UpdateType_Online)
					}

					VeQuickItem {
						id: progress
						uid: Services.platform.serviceUid + "/Firmware/Progress"
					}
				}
			}

			ListItemComponent {
				preferredVisible: root._updateAvailable && Services.platform.isContainer

				ListInfoLabel {
					//: %1 = firmware version
					//% "%1 is available. To update, pull the new container image."
					text: qsTrId("settings_firmware_container_update_available").arg(Global.firmwareUpdate.onlineAvailableVersion)
				}
			}

			ListItemComponent {
				preferredVisible: root._updateAvailable
					&& Services.settings.canAccess(VenusOS.User_AccessType_SuperUser)

				ListText {
					//% "Update build date/time"
					text: qsTrId("settings_firmware_update_build_date_time")
					dataItem.uid: Services.platform.serviceUid + "/Firmware/Online/AvailableBuild"
				}
			}
		}
	}
}
