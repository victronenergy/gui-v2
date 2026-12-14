/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS
import Victron.GuiPlugins

TestCase {
	id: root

	name: "PluginConfirmationDialogTest"
	when: windowShown
	// A dialog opens only in a visible window.
	visible: true
	width: 800
	height: 480

	property DialogLayer dialogLayer
	property var initialMain
	property int initialScreenSize

	Component {
		id: dialogLayerComponent

		DialogLayer {}
	}

	Component {
		id: dialogComponent

		PluginConfirmationDialog {
			title: "Turn off the pump?"
			description: "The tank will stop filling."
			acceptText: "Turn off"
			rejectText: "Keep running"
		}
	}

	SignalSpy {
		id: acceptedSpy

		signalName: "accepted"
	}

	SignalSpy {
		id: rejectedSpy

		signalName: "rejected"
	}

	function initTestCase() {
		root.initialMain = Global.main
		root.initialScreenSize = Theme.screenSize
		// DialogLayer watches Global.mainView, which is undefined until set. Set it
		// before creating the layer, to avoid a warning.
		Global.mainView = null
		dialogLayer = dialogLayerComponent.createObject(root)
		Global.dialogLayer = dialogLayer
	}

	function cleanupTestCase() {
		Global.dialogLayer = null
		dialogLayer.destroy()
	}

	function init() {
		failOnWarning(/TypeError/)
	}

	function cleanup() {
		if (dialogLayer.currentDialog) {
			dialogLayer.currentDialog.destroy()
		}
		tryVerify(function() { return dialogLayer.currentDialog === null })
		acceptedSpy.clear()
		rejectedSpy.clear()
		Theme.screenSize = root.initialScreenSize
		Global.main = root.initialMain
	}

	// Opens the dialog of a new PluginConfirmationDialog, and waits for it to be shown.
	function openNewDialog() {
		const confirmation = createTemporaryObject(dialogComponent, root)
		verify(confirmation !== null)
		acceptedSpy.target = confirmation
		rejectedSpy.target = confirmation
		confirmation.open()
		verify(dialogLayer.currentDialog !== null)
		tryVerify(function() { return dialogLayer.currentDialog.opened })
		return confirmation
	}

	function test_openShowsTheTexts() {
		openNewDialog()
		const dialog = dialogLayer.currentDialog
		compare(dialog.title, "Turn off the pump?")
		compare(dialog.description, "The tank will stop filling.")
		compare(dialog.acceptText, "Turn off")
		compare(dialog.rejectText, "Keep running")
	}

	function test_textChangesWhileShownUpdateTheDialog() {
		const confirmation = openNewDialog()
		confirmation.title = "Stop the pump?"
		confirmation.acceptText = "Stop"
		compare(dialogLayer.currentDialog.title, "Stop the pump?")
		compare(dialogLayer.currentDialog.acceptText, "Stop")
	}

	function test_acceptButtonEmitsAccepted() {
		const confirmation = openNewDialog()
		const dialog = dialogLayer.currentDialog
		mouseClick(dialog.acceptButton)
		compare(acceptedSpy.count, 1)
		compare(rejectedSpy.count, 0)
		tryVerify(function() { return dialogLayer.currentDialog === null })

		// Once the closed dialog is gone, open() shows a new one.
		confirmation.open()
		verify(dialogLayer.currentDialog !== null)
		verify(dialogLayer.currentDialog !== dialog)
		tryVerify(function() { return dialogLayer.currentDialog.opened })
	}

	function test_cancelEmitsRejected() {
		openNewDialog()
		// The cancel button and the portrait close button both call handleReject().
		dialogLayer.currentDialog.handleReject()
		compare(rejectedSpy.count, 1)
		compare(acceptedSpy.count, 0)
		tryVerify(function() { return dialogLayer.currentDialog === null })
	}

	// Returns the first descendant of item that is a DialogDragger, or null.
	function findDragger(item) {
		for (const child of item.children) {
			if (child instanceof DialogDragger) {
				return child
			}
			const dragger = findDragger(child)
			if (dragger) {
				return dragger
			}
		}
		return null
	}

	function test_dragAwayInPortraitEmitsRejected() {
		// The dialog can be dragged away only in portrait layout. The dragger measures the drag
		// against the height of the application window.
		Global.main = root.Window.window
		Theme.screenSize = Theme.Portrait
		openNewDialog()
		const dialog = dialogLayer.currentDialog
		const dragger = findDragger(dialog.header)
		verify(dragger !== null)

		// Drag the dialog down by more than a quarter of the window height, and let go.
		const x = dragger.width / 2
		mousePress(dragger, x, 1)
		mouseMove(dragger, x, 1 + Global.main.height / 3)
		mouseRelease(dragger, x, 1)
		tryCompare(rejectedSpy, "count", 1)
		compare(acceptedSpy.count, 0)
		tryVerify(function() { return dialogLayer.currentDialog === null })
	}

	function test_openWhileShownKeepsOneDialog() {
		const confirmation = openNewDialog()
		const dialog = dialogLayer.currentDialog
		confirmation.open()
		compare(dialogLayer.currentDialog, dialog)
		verify(dialog.opened)
	}

	function test_destroyingTheObjectClosesTheDialog() {
		const confirmation = dialogComponent.createObject(root)
		verify(confirmation !== null)
		confirmation.open()
		verify(dialogLayer.currentDialog !== null)
		tryVerify(function() { return dialogLayer.currentDialog.opened })

		confirmation.destroy()
		tryVerify(function() { return dialogLayer.currentDialog === null })
	}
}
