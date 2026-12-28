/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

QtObject {
	id: root

	readonly property string onlineAvailableVersion: _onlineVersion.value || ""
	readonly property string offlineAvailableVersion: _offlineVersion.value || ""
	readonly property bool busy: state > FirmwareUpdater.Idle
	readonly property var state: _stateItem.value
	readonly property bool checkingForUpdate: root.updateCheckTimer.running || root.asyncValueTimer.running

	//: The default beta release feed, as opposed to the other beta release feeds
	//% "Regular beta"
	readonly property string _defaultBetaFeedText: qsTrId("settings_firmware_beta_feed_default")

	// The options come from the beta feed list that check-updates.sh writes. The default feed,
	// candidate, is an option even before the first check, and keeps its translated name.
	readonly property var betaFeedOptions: {
		const options = [{ display: root._defaultBetaFeedText, value: "", secondaryText: "" }]
		for (const line of (_betaFeedList.value || "").split("\n")) {
			const [id, version, name, description, link] = line.split("\t")
			// In a web browser, BackendConnection.openUrl() puts the link in a script, so only an http
			// or https link without whitespace, quotes or backslashes is kept.
			const url = /^https?:\/\/[^\s"'\\]+$/.test(link) ? link : undefined
			if (id === "candidate") {
				Object.assign(options[0], { secondaryText: version, caption: description, url })
			} else if (id) {
				options.push({ display: name || id, value: id, secondaryText: version, caption: description, url })
			}
		}
		return options
	}

	// The list is empty only when check-updates.sh cannot read the candidate feed from the update server.
	readonly property bool betaFeedsUnavailable: _betaFeedList.valid && !_betaFeedList.value

	// If the user performs a check using one feed, and gets a result,
	// and then changes their feed and performs a check again,
	// the result can be that the onlineAvailableVersion becomes invalid,
	// which would bypass our handling of a change of valid value.
	// We need to detect this case, and handle it appropriately,
	// but only in the case where the system transitions from
	// busy to !busy while checkingForUpdate is true.
	property bool _availableVersionInvalidated: false

	// Also, if busy goes from true to false, but the available version value
	// stayed invalid (i.e. it never changed to invalid, but was always invalid)
	// it may mean that no newer version was found (and the update check finished)
	// OR it may mean that we received the state value update before the
	// availableVersion value was deserialised.
	// Thus, we cannot immediately assume that the update check has completed,
	// but must do so asynchronously.
	onBusyChanged: {
		if (!busy && checkingForUpdate) {
			if (_availableVersionInvalidated) {
				root.updateCheckTimer.stop()
				Qt.callLater(root._finishUpdateCheck)
				_availableVersionInvalidated = false
			} else if (!_onlineVersion.valid && !_offlineVersion.valid) {
				root.asyncValueTimer.start()
				root.updateCheckTimer.stop()
			}
		}
	}

	property int _updateType

	property Timer updateCheckTimer: Timer {
		repeat: false
		running: false
		interval: 15000 // give up after 15 seconds
		onTriggered: root._timeoutUpdateCheck()
	}

	property Timer asyncValueTimer: Timer {
		repeat: false
		running: false
		interval: 2000 // wait up to 2 seconds for value deserialisation
		onTriggered: Qt.callLater(root._finishUpdateCheck)
	}

	property VeQuickItem _stateItem: VeQuickItem {

		// Make sure notificationLayer is ready before reading the firmware state,
		// otherwise Global.showToastNotification() call inside onValueChanged signal handler will fail.
		uid: (Global.allPagesLoaded && !!Global.notificationLayer) ? Services.platform.serviceUid + "/Firmware/State" : ""

		onValueChanged: {
			if (uid === "" || !valid) {
				return
			}

			let msg = ""
			switch (value) {
			case FirmwareUpdater.Idle:
				break
			case FirmwareUpdater.UpdateFileNotFound:
				// If a new version is available, the online/offline version value will be available
				// together with the new state value, but the version may not be deserialized and
				// set until after the state change.  Also, an intermediate invalid value may be
				// set while waiting on the backend to supply the actual value.
				// So, wait asynchronously for a valid value to be provided.
				if (root.updateCheckTimer.running) {
					root.asyncValueTimer.start()
					root.updateCheckTimer.stop()
				}
				break
			case FirmwareUpdater.ErrorDuringChecking:
				// If the device has no internet connectivity, its state value
				// may be set to this value, even if the user didn't explicitly
				// request a check for update.
				// The `checkingForUpdate` value should only be true if a check
				// was triggered explicitly by the user via the ListFirmwareCheckButton.
				//% "Error while checking for firmware updates"
				let checkErrorMsg = qsTrId("settings_firmware_error_during_checking_for_updates")
				if (root.checkingForUpdate) {
					msg = checkErrorMsg
				} else {
					console.warn("/Firmware/State value set to ErrorDuringChecking by venus platform")
				}
				root.updateCheckTimer.stop()
				break
			case FirmwareUpdater.Checking:
				break
			case FirmwareUpdater.DownloadingAndInstalling:
				if (_onlineVersion.valid) {
					//: %1 = firmware version
					//% "Downloading and installing firmware %1..."
					msg = qsTrId("settings_firmware_downloading_and_installing").arg(_onlineVersion.value)
				} else if (_offlineVersion.valid) {
					//: %1 = firmware version
					//% "Installing %1..."
					msg = qsTrId("settings_firmware_installing").arg(_offlineVersion.value)
				} else {
					//% "Installing firmware..."
					msg = qsTrId("settings_firmware_installing_firmware")
				}
				root.updateCheckTimer.stop()
				break
			case FirmwareUpdater.ErrorDuringUpdating:
				//% "Error during firmware installation"
				msg = qsTrId("settings_firmware_error_during_installation")
				root.updateCheckTimer.stop()
				break
			case FirmwareUpdater.Rebooting:
				//% "Firmware installed, device rebooting"
				msg = qsTrId("settings_firmware_installed_rebooting")
				// Note: for WebAssembly, don't yet reload the page.
				// If we did the reload now, we would still get the wrong blob.
				// Instead, wait for the device to reboot (i.e. requires
				// a full disconnect/reconnect cycle) then react to the
				// updated build version we receive (reload the page).
				root.updateCheckTimer.stop()
				break
			default:
				break
			}

			if (msg) {
				// TODO confirm whether we need to show "icon-firmwareupdate-active" instead of the normal notification icon
				Global.showToastNotification(VenusOS.Notification_Info, msg, 10000)
			}
		}
	}

	// online updates
	property VeQuickItem _onlineCheckUpdate: VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Online/Check"
	}
	property VeQuickItem _onlineVersion: VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Online/AvailableVersion"
		onValidChanged: maybeFinishUpdateCheck(VenusOS.Firmware_UpdateType_Online, valid)
	}
	property VeQuickItem _onlineInstallUpdate: VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Online/Install"
	}

	property VeQuickItem _betaFeedList: VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/BetaFeeds/List"
	}

	// offline updates
	property VeQuickItem _offlineCheckUpdate: VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Offline/Check"
	}
	property VeQuickItem _offlineVersion: VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Offline/AvailableVersion"
		onValidChanged: maybeFinishUpdateCheck(VenusOS.Firmware_UpdateType_Offline, valid)
	}
	property VeQuickItem _offlineInstallUpdate: VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Offline/Install"
	}

	// installed build
	property VeQuickItem _firmwareInstalledBuild: VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Installed/Build"
		onValueChanged: {
			if (Qt.platform.os == "wasm" && value != null && value.length > 0) {
				if (Global.firmwareInstalledBuild.length > 0 &&
						Global.firmwareInstalledBuild != value) {
					console.warn("Firmware update detected, reloading page in 10 seconds"
						+ " (" + Global.firmwareInstalledBuild + " != " + value + ")")
					Global.firmwareInstalledBuildUpdated = true
				}
				Global.firmwareInstalledBuild = value
			}
		}

		// VRM sometimes won't provide the latest value to existing clients
		// after a device restart, and MQTT comms can be unreliable.
		// So, periodically force read the firmware installed build value.
		property Timer forceReadTimer: Timer {
			interval: 1000 * 60 * 10
			repeat: true
			running: Qt.platform.os == "wasm"
			onTriggered: root._firmwareInstalledBuild.getValue(true)
		}
	}

	// Returns the id of the beta feed with the name that the user typed in, or an empty string if
	// check-updates.sh does not accept that id. The user can leave out the "beta-" of the id.
	function betaFeedId(typedName) {
		const id = "beta-" + typedName.trim().toLowerCase().replace(/^beta-/, "")
		return /^beta-[a-z0-9-]+$/.test(id) ? id : ""
	}

	function maybeFinishUpdateCheck(updateType, valid) {
		if (_updateType === updateType && root.updateCheckTimer.running) {
			if (valid) {
				root.updateCheckTimer.stop()
				Qt.callLater(root._finishUpdateCheck)
			} else {
				// Don't immediately assume that the update check is finished,
				// in case this invalid value is transient.
				// Instead, handle this invalid value case in onBusyChanged.
				root._availableVersionInvalidated = true
			}
		}
	}

	function checkForUpdate(updateType) {
		_updateType = updateType
		root._availableVersionInvalidated = false
		root.asyncValueTimer.stop()
		root.updateCheckTimer.start()
		if (updateType === VenusOS.Firmware_UpdateType_Online) {
			_onlineCheckUpdate.setValue(1)
		} else if (updateType === VenusOS.Firmware_UpdateType_Offline) {
			_offlineCheckUpdate.setValue(1)
		} else {
			console.warn("checkForUpdate(): unknown firmware update type:", updateType)
		}
	}

	function installUpdate(updateType) {
		_updateType = updateType
		if (updateType === VenusOS.Firmware_UpdateType_Online) {
			_onlineInstallUpdate.setValue(1)
		} else if (updateType === VenusOS.Firmware_UpdateType_Offline) {
			_offlineInstallUpdate.setValue(1)
		} else {
			console.warn("installUpdate(): unknown firmware update type:", updateType)
		}
	}

	function _finishUpdateCheck() {
		let msg = ""
		if (_updateType === VenusOS.Firmware_UpdateType_Online && onlineAvailableVersion.length === 0) {
			//% "No newer version available"
			msg = qsTrId("settings_firmware_no_newer_version_available")
		} else if (_updateType === VenusOS.Firmware_UpdateType_Offline && offlineAvailableVersion.length === 0) {
			//% "No firmware found"
			msg = qsTrId("settings_firmware_no_firmware_found")
		}
		if (msg) {
			Global.showToastNotification(VenusOS.Notification_Info, msg, 10000)
		}
	}

	function _timeoutUpdateCheck() {
		//% "Firmware check timed out"
		let msg = qsTrId("settings_firmware_check_timed_out")
		Global.showToastNotification(VenusOS.Notification_Info, msg, 10000)
	}
}
