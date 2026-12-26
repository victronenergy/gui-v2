/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS
import QtTest

TestCase {
	id: root

	readonly property string supportUid: "mock/com.victronenergy.settings/Settings/System/RemoteSupport"
	readonly property string untilUid: supportUid + "Until"
	readonly property int day: 24 * 60 * 60
	readonly property int clock: 1800273600 // 2027-01-18 12:00 UTC

	// The value of RemoteSupportUntil at the moment that RemoteSupport changes.
	property var untilWhenChanged

	name: "RemoteSupportTest"
	when: windowShown

	ListRemoteSupportRadioButtonGroup {
		id: remoteSupport
		dataItem.uid: root.supportUid
	}

	VeQuickItem {
		uid: root.supportUid
		onValueChanged: root.untilWhenChanged = MockManager.value(root.untilUid)
	}

	QtObject {
		id: dialogLayer

		property ModalWarningDialog dialog

		function open(component) {
			dialog = root.createTemporaryObject(component, root)
		}
	}

	QtObject {
		id: pageManager

		property int popCount

		function popPage() {
			popCount++
		}
	}

	function initTestCase() {
		Global.dialogLayer = dialogLayer
		Global.pageManager = pageManager
		tryVerify(() => !!Services.settings)
	}

	function init() {
		// Unit tests load no mock configuration, so the clock and the time zone are not set.
		ClockTime.systemTimeZone = "Europe/Amsterdam"
		ClockTime.clockTime = clock
	}

	function cleanup() {
		MockManager.setValue(supportUid + "IpAndPort", undefined)
	}

	function setState(support, until) {
		MockManager.setValue(untilUid, until)
		MockManager.setValue(supportUid, support)
		untilWhenChanged = undefined
		pageManager.popCount = 0
	}

	function test_state_data() {
		const until = 1800919800 // 2027-01-25 23:30 UTC
		return [
			{ tag: "off", support: 0, until: 0, index: 0, text: CommonWords.off },
			{ tag: "end time", support: 1, until: until, index: -1, text: qsTrId("settings_remote_support_on_until") },
			{ tag: "always on", support: 1, until: -1, index: 3, text: qsTrId("settings_remote_support_always_on") },
			{ tag: "end time not set yet", support: 1, until: 0, index: -1, text: CommonWords.on },
		]
	}

	function test_state(data) {
		if (data.until > 0) {
			// Unit tests have no translations, so the text has no %1 and only this warning has the date.
			ignoreWarning("QString::arg: Argument missing: settings_remote_support_on_until, 2027-01-26")
		}
		setState(data.support, data.until)
		compare(remoteSupport.currentIndex, data.index)
		compare(remoteSupport.secondaryText, data.text)
	}

	function test_caption_data() {
		return [
			{ tag: "off", support: 0, ipAndPort: "203.0.113.10;12345", caption: "" },
			{ tag: "no address yet", support: 1, ipAndPort: undefined, caption: qsTrId("settings_remote_support_tunnel_offline") },
			{ tag: "tunnel offline", support: 1, ipAndPort: "0", caption: qsTrId("settings_remote_support_tunnel_offline") },
			{ tag: "tunnel online", support: 1, ipAndPort: "203.0.113.10;12345", caption: qsTrId("settings_remote_support_tunnel_online") },
		]
	}

	function test_caption(data) {
		if (data.tag === "tunnel online") {
			// As in test_state(), only this warning has the address.
			ignoreWarning("QString::arg: Argument missing: settings_remote_support_tunnel_online, " + data.ipAndPort)
		}
		MockManager.setValue(supportUid + "IpAndPort", data.ipAndPort)
		setState(data.support, -1)
		compare(remoteSupport.caption, data.caption)
	}

	function test_duration_data() {
		return [
			{ tag: "1 week", index: 1, days: 7 },
			{ tag: "1 month", index: 2, days: 30 },
		]
	}

	function test_duration(data) {
		setState(0, 0)
		remoteSupport.optionClicked(data.index)
		compare(MockManager.value(supportUid), 1)
		compare(untilWhenChanged, clock + data.days * day)
		compare(pageManager.popCount, 1)
	}

	function test_off() {
		setState(1, -1)
		remoteSupport.optionClicked(0)
		compare(MockManager.value(supportUid), 0)
		compare(pageManager.popCount, 1)
	}

	function test_alwaysOn_data() {
		return [
			{ tag: "cancel", accept: false, support: 0, until: undefined },
			{ tag: "ok", accept: true, support: 1, until: -1 },
		]
	}

	function test_alwaysOn(data) {
		setState(0, 0)
		remoteSupport.optionClicked(3)
		compare(MockManager.value(supportUid), 0)
		data.accept ? dialogLayer.dialog.accept() : dialogLayer.dialog.reject()
		compare(MockManager.value(supportUid), data.support)
		compare(untilWhenChanged, data.until)
		compare(pageManager.popCount, data.accept ? 1 : 0)
	}
}
