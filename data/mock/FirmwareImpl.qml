/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

// Simulates the firmware update checks and the installation of an update. A check on Beta release
// lists the beta feeds and finds the version of the chosen feed, or goes back to the regular beta if
// that feed does not exist. On the other update feeds there is no newer version, and no firmware is
// found on SD/USB.
Item {
	id: root

	// The beta feeds that a check on Beta release lists: id, version, name, description and link.
	readonly property var betaFeeds: [
		["candidate", "v3.80~12", "Candidate", "The beta of the next Venus OS release.", "https://example.com/candidate"],
		["beta-preview", "v3.81~3", "Feature preview", "New features to try out before they are in the regular beta.", "https://example.com/preview"],
		["beta-hotfix", "v3.71~1", "Hotfix", "A fix for a problem on some systems, before the next release.", ""],
	]

	// The beta feeds that a check on Beta release lists only when the BetaFeed setting is their id.
	readonly property var hiddenBetaFeeds: [
		["beta-hidden", "v3.82~1", "Hidden feed", "A feed for the people who know its name.", ""],
	]

	function setPlatformValue(path, value) {
		MockManager.setValue(Services.platform.serviceUid + path, value)
	}

	function platformValue(path) {
		return MockManager.value(Services.platform.serviceUid + path)
	}

	function busy() {
		return platformValue("/Firmware/State") > FirmwareUpdater.Idle
	}

	function startCheck(updateType) {
		// Reset the request, so that the next request changes the value.
		setPlatformValue("/Firmware/%1/Check".arg(updateType), 0)
		if (busy()) {
			return
		}
		setPlatformValue("/Firmware/%1/AvailableVersion".arg(updateType), undefined)
		setPlatformValue("/Firmware/%1/AvailableBuild".arg(updateType), undefined)
		setPlatformValue("/Firmware/State", FirmwareUpdater.Checking)
		checkTimer.online = updateType === "Online"
		checkTimer.start()
	}

	function startInstall() {
		setPlatformValue("/Firmware/Online/Install", 0)
		if (busy() || !platformValue("/Firmware/Online/AvailableVersion")) {
			return
		}
		installTimer.progress = 0
		setPlatformValue("/Firmware/State", FirmwareUpdater.DownloadingAndInstalling)
		installTimer.start()
	}

	VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Online/Check"
		onValueChanged: {
			if (value === 1) {
				Qt.callLater(root.startCheck, "Online")
			}
		}
	}

	VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Offline/Check"
		onValueChanged: {
			if (value === 1) {
				Qt.callLater(root.startCheck, "Offline")
			}
		}
	}

	VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Online/Install"
		onValueChanged: {
			if (value === 1) {
				Qt.callLater(root.startInstall)
			}
		}
	}

	Timer {
		id: checkTimer

		property bool online

		interval: 2000
		onTriggered: {
			const releaseType = MockManager.value(Services.settings.serviceUid + "/Settings/System/ReleaseType")
			if (online && releaseType === FirmwareUpdater.FirmwareCandidate) {
				// The BetaFeed setting is empty for the regular beta, which is the candidate feed.
				const betaFeed = MockManager.value(Services.settings.serviceUid + "/Settings/System/BetaFeed") || "candidate"
				const feeds = root.betaFeeds.concat(root.hiddenBetaFeeds.filter(feed => feed[0] === betaFeed))
				root.setPlatformValue("/Firmware/BetaFeeds/List", feeds.map(feed => feed.join("\t")).join("\n"))
				let feed = feeds.find(feed => feed[0] === betaFeed)
				if (!feed) {
					MockManager.setValue(Services.settings.serviceUid + "/Settings/System/BetaFeed", "")
					feed = root.betaFeeds[0]
				}
				root.setPlatformValue("/Firmware/Online/AvailableBuild", Qt.formatDateTime(new Date(), "yyyyMMddhhmmss"))
				root.setPlatformValue("/Firmware/Online/AvailableVersion", feed[1])
			}
			root.setPlatformValue("/Firmware/State", FirmwareUpdater.Idle)
		}
	}

	Timer {
		id: installTimer

		property int progress

		interval: 500
		repeat: true
		onTriggered: {
			progress += 10
			root.setPlatformValue("/Firmware/Progress", progress)
			if (progress >= 100) {
				stop()
				root.setPlatformValue("/Firmware/State", FirmwareUpdater.Rebooting)
				rebootTimer.start()
			}
		}
	}

	// After the reboot, the update is the installed firmware, and the old one is the backup.
	Timer {
		id: rebootTimer

		interval: 3000
		onTriggered: {
			root.setPlatformValue("/Firmware/Backup/AvailableVersion", root.platformValue("/Firmware/Installed/Version"))
			root.setPlatformValue("/Firmware/Backup/AvailableBuild", root.platformValue("/Firmware/Installed/Build"))
			root.setPlatformValue("/Firmware/Installed/Version", root.platformValue("/Firmware/Online/AvailableVersion"))
			root.setPlatformValue("/Firmware/Installed/Build", root.platformValue("/Firmware/Online/AvailableBuild"))
			root.setPlatformValue("/Firmware/Online/AvailableVersion", undefined)
			root.setPlatformValue("/Firmware/Online/AvailableBuild", undefined)
			root.setPlatformValue("/Firmware/Progress", undefined)
			root.setPlatformValue("/Firmware/State", FirmwareUpdater.Idle)
		}
	}
}
