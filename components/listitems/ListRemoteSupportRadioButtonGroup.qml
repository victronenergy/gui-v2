/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListRadioButtonGroup {
	id: root

	// The duration is in seconds: 0 turns Remote support off, and -1 leaves it on without an end time.
	function setDurationAndPop(duration) {
		if (duration !== 0) {
			// If Remote support is turned on without an end time, venus-access sets one 30 days ahead.
			// So, write the end time first.
			endTime.setValue(duration < 0 ? -1 : ClockTime.clockTime + duration)
		}
		dataItem.setValue(duration === 0 ? 0 : 1)
		Global.pageManager.popPage()
	}

	//% "Remote support"
	text: qsTrId("settings_remote_support")
	updateDataOnClick: false
	updateCurrentIndexOnClick: false // The options show the state in the settings, not the clicked option.
	popDestination: undefined // Keep the options page open while the confirmation dialog is open.
	optionModel: [
		{ display: CommonWords.off, value: 0 },
		//% "1 week"
		{ display: qsTrId("settings_remote_support_1_week"), value: 7 * 24 * 60 * 60 },
		//% "1 month"
		{ display: qsTrId("settings_remote_support_1_month"), value: 30 * 24 * 60 * 60 },
		//: Remote support stays on until the user turns it off
		//% "Always on"
		{ display: qsTrId("settings_remote_support_always_on"), value: -1 },
	]

	// When there is an end time, no option is selected: only the end time is stored, not the option
	// that was used to set it.
	currentIndex: dataItem.value !== 1 ? 0 : endTime.value === -1 ? 3 : -1
	defaultSecondaryText: endTime.value > 0
			//: %1 = the date on which Remote support turns off, such as 2027-01-25
			//% "On until %1"
			? qsTrId("settings_remote_support_on_until").arg(ClockTime.formatDeltaDate(endTime.value - ClockTime.clockTime, "yyyy-MM-dd"))
			: CommonWords.on
	caption: dataItem.value !== 1 ? ""
			: ipAndPort.value && ipAndPort.value !== "0" // It is "0" when the tunnel is closed.
				//: %1 = the IP address and port that Victron uses to reach this GX device, such as 203.0.113.10;12345
				//% "Tunnel online: %1"
				? qsTrId("settings_remote_support_tunnel_online").arg(ipAndPort.value)
				//% "Tunnel offline"
				: qsTrId("settings_remote_support_tunnel_offline")

	optionFooter: ListLink {
		//: Link to a web page that explains remote support
		//% "About remote support"
		text: qsTrId("settings_remote_support_about")
		url: "https://ve3.nl/gx-remote-support"
	}

	onOptionClicked: (index) => {
		const duration = optionModel[index].value
		if (duration < 0) {
			Global.dialogLayer.open(alwaysOnDialogComponent)
		} else {
			setDurationAndPop(duration)
		}
	}

	VeQuickItem {
		id: endTime
		uid: Services.settings.serviceUid + "/Settings/System/RemoteSupportUntil"
	}

	VeQuickItem {
		id: ipAndPort
		uid: Services.settings.serviceUid + "/Settings/System/RemoteSupportIpAndPort"
	}

	Component {
		id: alwaysOnDialogComponent

		ModalWarningDialog {
			//% "Keep remote support always on?"
			title: qsTrId("settings_remote_support_always_on_title")
			//% "For security, we recommend letting remote support turn itself off."
			description: qsTrId("settings_remote_support_always_on_description")
			dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
			onAccepted: root.setDurationAndPop(-1)
		}
	}
}
