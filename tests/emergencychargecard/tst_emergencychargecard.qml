/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS

TestCase {
	id: root

	readonly property string dcdcUid: "mock/com.victronenergy.dcdc.tst_emergencycharge"
	readonly property string alternatorUid: "mock/com.victronenergy.alternator.tst_emergencycharge"

	property DialogLayer dialogLayer
	property var initialDialogLayer
	property bool initialAnimationEnabled

	name: "EmergencyChargeCardTest"
	when: windowShown
	// The card button and the dialogs are clicked, so they must be in a visible window.
	visible: true
	width: 800
	height: 480

	Device {
		id: dcdcDevice
		serviceUid: root.dcdcUid
	}

	Device {
		id: alternatorDevice
		serviceUid: root.alternatorUid
	}

	Component {
		id: dialogLayerComponent

		DialogLayer {}
	}

	Component {
		id: cardComponent

		EmergencyChargeCard {
			width: implicitWidth
			height: implicitHeight
		}
	}

	function initTestCase() {
		// Without animations, the dialogs open and close without waiting for transitions.
		initialAnimationEnabled = UiConfig.animationEnabled
		UiConfig.animationEnabled = false

		// DialogLayer watches Global.mainView, which is undefined until set. Set it
		// before creating the layer, to avoid a warning.
		Global.mainView = null
		initialDialogLayer = Global.dialogLayer
		dialogLayer = dialogLayerComponent.createObject(root)
		Global.dialogLayer = dialogLayer
	}

	function cleanupTestCase() {
		Global.dialogLayer = initialDialogLayer
		dialogLayer.destroy()
		UiConfig.animationEnabled = initialAnimationEnabled
	}

	function init() {
		failOnWarning(/TypeError|ReferenceError|Required property/)
		Global.keyNavigationEnabled = false
	}

	function cleanup() {
		// Close any dialog before its card is destroyed, as the dialog binds to the card.
		if (dialogLayer.currentDialog) {
			dialogLayer.currentDialog.destroy()
		}
		tryVerify(function() { return dialogLayer.currentDialog === null })
		Global.keyNavigationEnabled = false
	}

	// Sets the charger values, using defaults for any value not given.
	function setChargerValues(serviceUid, values) {
		const defaults = {
			"/CustomName": "Orion XS",
			"/ProductName": "Orion XS 12/12-50A",
			"/DeviceInstance": 1,
			"/Dc/In/I": 1.5,
			"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Available,
			"/EmergencyCharge/BatteryVoltage": 12,
			"/EmergencyCharge/ChargingCountdown": 0,
			"/EmergencyCharge/BlockedCountdown": 0,
		}
		for (const path in defaults) {
			const value = (values && values.hasOwnProperty(path)) ? values[path] : defaults[path]
			MockManager.setValue(serviceUid + path, value)
		}
	}

	function controlValue(serviceUid) {
		return MockManager.value(serviceUid + "/EmergencyCharge/Control")
	}

	function createCard(device) {
		const card = createTemporaryObject(cardComponent, root, { device: device })
		verify(card !== null)
		tryVerify(function() { return card.height > 0 && controlButton(card) !== null })
		return card
	}

	function findItem(item, predicate) {
		if (!item) {
			return null
		}
		if (predicate(item)) {
			return item
		}
		for (let i = 0; i < item.children.length; ++i) {
			const found = findItem(item.children[i], predicate)
			if (found) {
				return found
			}
		}
		return null
	}

	// The CardButton at the bottom of the card.
	function controlButton(card) {
		return findItem(card, function(item) {
			return item.flat === false
					&& item.borderWidth === 0
					&& item.backgroundColor !== undefined
					&& typeof item.clicked === "function"
		})
	}

	function voltageWarning(card) {
		const warningText = qsTrId("emergency_charge_card_battery_voltage_invalid")
		// The search is depth-first, so this finds the WarningIconLabel before its inner Label.
		return findItem(card, function(item) {
			return item.text === warningText && item.font !== undefined
		})
	}

	function understandCheckBox(dialog) {
		const checkText = qsTrId("emergencychargestartdialog_start_understand_check")
		return findItem(dialog.contentItem, function(item) {
			return item.checkable === true && item.text === checkText
		})
	}

	// Clicks the card button and waits for a dialog to be shown.
	function openDialogFromCard(card) {
		mouseClick(controlButton(card))
		verify(dialogLayer.currentDialog !== null)
		tryVerify(function() { return dialogLayer.currentDialog.opened })
		return dialogLayer.currentDialog
	}

	function test_cardState_data() {
		return [
			{
				tag: "not available",
				values: { "/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_NotAvailable },
				buttonEnabled: false,
				buttonText: CommonWords.emergency_charge,
				statusText: CommonWords.off,
				showsCurrent: false,
				showsWarning: false,
			},
			{
				tag: "available",
				values: {},
				buttonEnabled: true,
				buttonText: CommonWords.emergency_charge,
				statusText: CommonWords.off,
				showsCurrent: false,
				showsWarning: false,
			},
			{
				tag: "available, battery voltage not set",
				values: { "/EmergencyCharge/BatteryVoltage": null },
				buttonEnabled: false,
				buttonText: CommonWords.emergency_charge,
				statusText: CommonWords.off,
				showsCurrent: false,
				showsWarning: true,
			},
			{
				tag: "charging",
				values: {
					"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Charging,
					"/EmergencyCharge/ChargingCountdown": 600,
				},
				buttonEnabled: true,
				buttonText: CommonWords.stop_action,
				statusText: CommonWords.emergency_charge,
				showsCurrent: true,
				showsWarning: false,
			},
			{
				tag: "charging, battery voltage not set",
				values: {
					"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Charging,
					"/EmergencyCharge/ChargingCountdown": 600,
					"/EmergencyCharge/BatteryVoltage": null,
				},
				// A charge in progress can always be stopped.
				buttonEnabled: true,
				buttonText: CommonWords.stop_action,
				statusText: CommonWords.emergency_charge,
				showsCurrent: true,
				showsWarning: true,
			},
			{
				tag: "blocked",
				values: {
					"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Charging,
					"/EmergencyCharge/BlockedCountdown": 120,
				},
				buttonEnabled: true,
				buttonText: CommonWords.skip_action,
				statusText: qsTrId("emergency_charge_battery_ready"),
				showsCurrent: true,
				showsWarning: false,
			},
		]
	}

	function test_cardState(data) {
		setChargerValues(root.dcdcUid, data.values)
		const card = createCard(dcdcDevice)
		const button = controlButton(card)

		compare(card.title.text, "Orion XS")
		compare(button.enabled, data.buttonEnabled)
		compare(button.text, data.buttonText)
		compare(card.status.text, data.statusText)
		if (data.showsCurrent) {
			compare(card.statusQuantity.value, 1.5)
		} else {
			verify(isNaN(card.statusQuantity.value))
		}
		const warning = voltageWarning(card)
		verify(warning !== null)
		compare(warning.visible, data.showsWarning)
	}

	function test_chargeFromMainToStarter_data() {
		return [
			{ tag: "alternator", device: alternatorDevice, uid: root.alternatorUid, fromMain: true },
			{ tag: "dcdc", device: dcdcDevice, uid: root.dcdcUid, fromMain: false },
		]
	}

	function test_chargeFromMainToStarter(data) {
		setChargerValues(data.uid)
		const card = createCard(data.device)
		compare(card.chargeFromMainToStarter, data.fromMain)
	}

	function test_cardFollowsControlChanges() {
		setChargerValues(root.dcdcUid)
		const card = createCard(dcdcDevice)
		const button = controlButton(card)
		compare(button.text, CommonWords.emergency_charge)

		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/ChargingCountdown", 900)
		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/Control", VenusOS.EmergencyCharge_Control_Charging)
		compare(button.text, CommonWords.stop_action)
		compare(card.status.text, CommonWords.emergency_charge)

		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/ChargingCountdown", 0)
		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/BlockedCountdown", 300)
		compare(button.text, CommonWords.skip_action)
		compare(card.status.text, qsTrId("emergency_charge_battery_ready"))

		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/BlockedCountdown", 0)
		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/Control", VenusOS.EmergencyCharge_Control_Available)
		compare(button.text, CommonWords.emergency_charge)
		compare(card.status.text, CommonWords.off)
		verify(button.enabled)

		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/Control", VenusOS.EmergencyCharge_Control_NotAvailable)
		verify(!button.enabled)
	}

	function test_disabledButtonOpensNoDialog() {
		setChargerValues(root.dcdcUid, { "/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_NotAvailable })
		const card = createCard(dcdcDevice)
		mouseClick(controlButton(card))
		compare(dialogLayer.currentDialog, null)
		compare(controlValue(root.dcdcUid), VenusOS.EmergencyCharge_Control_NotAvailable)
	}

	function test_startCharge_data() {
		return test_chargeFromMainToStarter_data()
	}

	function test_startCharge(data) {
		setChargerValues(data.uid)
		const card = createCard(data.device)
		const dialog = openDialogFromCard(card)

		compare(dialog.title, qsTrId("emergencychargestartdialog_start"))
		compare(dialog.secondaryTitle, "Orion XS")
		compare(dialog.chargeFromMainToStarter, data.fromMain)
		compare(dialog.acceptText, CommonWords.start_action)

		// The charge cannot start until the user ticks the check box.
		verify(!dialog.canAccept)
		verify(!dialog.acceptButton.enabled)
		dialog.handleAccept()
		compare(controlValue(data.uid), VenusOS.EmergencyCharge_Control_Available)
		verify(dialog.opened)

		const checkBox = understandCheckBox(dialog)
		verify(checkBox !== null)
		mouseClick(checkBox)
		verify(checkBox.checked)
		verify(dialog.canAccept)
		verify(dialog.acceptButton.enabled)

		mouseClick(dialog.acceptButton)
		compare(controlValue(data.uid), VenusOS.EmergencyCharge_Control_Charging)
		tryVerify(function() { return dialogLayer.currentDialog === null })
		compare(controlButton(card).text, CommonWords.stop_action)
	}

	function test_startDialogCannotAcceptOnceUnavailable() {
		setChargerValues(root.dcdcUid)
		const card = createCard(dcdcDevice)
		const dialog = openDialogFromCard(card)
		mouseClick(understandCheckBox(dialog))
		verify(dialog.canAccept)

		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/Control", VenusOS.EmergencyCharge_Control_NotAvailable)
		verify(!dialog.canAccept)
		verify(!dialog.acceptButton.enabled)
		dialog.handleAccept()
		compare(controlValue(root.dcdcUid), VenusOS.EmergencyCharge_Control_NotAvailable)
	}

	function test_startDialogCancelKeepsChargeOff() {
		setChargerValues(root.dcdcUid)
		const card = createCard(dcdcDevice)
		const dialog = openDialogFromCard(card)
		mouseClick(understandCheckBox(dialog))

		dialog.handleReject()
		tryVerify(function() { return dialogLayer.currentDialog === null })
		compare(controlValue(root.dcdcUid), VenusOS.EmergencyCharge_Control_Available)
	}

	function test_stopCharge() {
		setChargerValues(root.dcdcUid, {
			"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Charging,
			"/EmergencyCharge/ChargingCountdown": 600,
		})
		const card = createCard(dcdcDevice)
		const dialog = openDialogFromCard(card)

		compare(dialog.title, qsTrId("emergency_charge_stop_emergency_charge"))
		compare(dialog.secondaryTitle, "Orion XS")
		compare(dialog.acceptText, CommonWords.stop_action)
		verify(dialog.acceptButton.enabled)

		mouseClick(dialog.acceptButton)
		compare(controlValue(root.dcdcUid), VenusOS.EmergencyCharge_Control_Available)
		tryVerify(function() { return dialogLayer.currentDialog === null })
		compare(controlButton(card).text, CommonWords.emergency_charge)
	}

	function test_stopDialogCancelKeepsCharging() {
		setChargerValues(root.dcdcUid, {
			"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Charging,
			"/EmergencyCharge/ChargingCountdown": 600,
		})
		const card = createCard(dcdcDevice)
		const dialog = openDialogFromCard(card)

		dialog.handleReject()
		tryVerify(function() { return dialogLayer.currentDialog === null })
		compare(controlValue(root.dcdcUid), VenusOS.EmergencyCharge_Control_Charging)
	}

	function test_stopDialogCannotAcceptOnceBlocked() {
		setChargerValues(root.dcdcUid, {
			"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Charging,
			"/EmergencyCharge/ChargingCountdown": 1,
		})
		const card = createCard(dcdcDevice)
		const dialog = openDialogFromCard(card)
		verify(dialog.canAccept)

		// The charge finished while the dialog was open, and the wait time started.
		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/ChargingCountdown", 0)
		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/BlockedCountdown", 300)
		verify(!dialog.canAccept)
		verify(!dialog.acceptButton.enabled)
		dialog.handleAccept()
		compare(controlValue(root.dcdcUid), VenusOS.EmergencyCharge_Control_Charging)
	}

	function test_skipWait_data() {
		return test_chargeFromMainToStarter_data()
	}

	function test_skipWait(data) {
		setChargerValues(data.uid, {
			"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Charging,
			"/EmergencyCharge/BlockedCountdown": 120,
		})
		const card = createCard(data.device)
		const dialog = openDialogFromCard(card)

		compare(dialog.title, qsTrId("emergency_charge_waiting"))
		compare(dialog.secondaryTitle, "Orion XS")
		compare(dialog.chargeFromMainToStarter, data.fromMain)
		compare(dialog.acceptText, CommonWords.skip_action)
		compare(dialog.dialogDoneOptions, VenusOS.ModalDialog_DoneOptions_OkOnly)

		mouseClick(dialog.acceptButton)
		compare(controlValue(data.uid), VenusOS.EmergencyCharge_Control_Available)
		tryVerify(function() { return dialogLayer.currentDialog === null })
	}

	function test_skipDialogDoesNothingOnceWaitIsOver() {
		setChargerValues(root.dcdcUid, {
			"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Charging,
			"/EmergencyCharge/BlockedCountdown": 1,
		})
		const card = createCard(dcdcDevice)
		const dialog = openDialogFromCard(card)

		// The wait ended while the dialog was open, and the charger became unavailable.
		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/BlockedCountdown", 0)
		MockManager.setValue(root.dcdcUid + "/EmergencyCharge/Control", VenusOS.EmergencyCharge_Control_NotAvailable)
		mouseClick(dialog.acceptButton)
		tryVerify(function() { return dialogLayer.currentDialog === null })
		compare(controlValue(root.dcdcUid), VenusOS.EmergencyCharge_Control_NotAvailable)
	}

	// The dialog content items need their 'dialog' set, so that Escape reaches the dialog.
	function test_escapeClosesDialog_data() {
		return [
			{
				tag: "start",
				values: {},
				control: VenusOS.EmergencyCharge_Control_Available,
			},
			{
				tag: "stop",
				values: {
					"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Charging,
					"/EmergencyCharge/ChargingCountdown": 600,
				},
				control: VenusOS.EmergencyCharge_Control_Charging,
			},
			{
				tag: "skip",
				values: {
					"/EmergencyCharge/Control": VenusOS.EmergencyCharge_Control_Charging,
					"/EmergencyCharge/BlockedCountdown": 120,
				},
				control: VenusOS.EmergencyCharge_Control_Charging,
			},
		]
	}

	function test_escapeClosesDialog(data) {
		Global.keyNavigationEnabled = true
		setChargerValues(root.dcdcUid, data.values)
		const card = createCard(dcdcDevice)
		const dialog = openDialogFromCard(card)
		verify(dialog.contentItem.dialog === dialog)
		tryVerify(function() { return dialog.contentItem.activeFocus })

		keyClick(Qt.Key_Escape)
		tryVerify(function() { return dialogLayer.currentDialog === null })
		compare(controlValue(root.dcdcUid), data.control)
	}
}
