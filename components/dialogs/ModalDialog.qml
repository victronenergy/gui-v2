/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Victron.VenusOS

/*
	A generic modal dialog that appears over all other UI layers.

	If the contentItem contains focusable UI controls, the contentItem should extend
	ModalDialog.FocusableContentItem, so that the contentItem can receive the Enter/Return/Escape
	shortcuts for accepting/rejecting the dialog, and also move the focus between the header and
	footer. Set its 'dialog' property to the ModalDialog that owns it.
*/
T.Dialog {
	id: root

	property string secondaryTitle
	property int titleTextFormat: Text.AutoText
	property color backgroundColor: Theme.color_background_secondary
	property real borderWidth: Theme.geometry_modalDialog_border_width
	property real backgroundTopRadius: Theme.geometry_modalDialog_topCorners_radius
	property real backgroundBottomRadius: Theme.geometry_modalDialog_bottomCorners_radius
	property Item acceptButtonBackground
	property var acceptButtonForegroundColor // var so that it can be left unset / undefined
	property int dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_SetAndCancel
	property bool canAccept: true
	property bool headerShowsTitles: true

	readonly property real defaultY: Theme.screenSize === Theme.Portrait
			? (Theme.geometry_screen_height - height)
			: (Theme.geometry_screen_height - height) / 2

	// Optional functions: called when accept/reject is attempted.
	// These should return true if the accept/reject can be executed, and false otherwise.
	property var tryAccept
	property var tryReject

	readonly property alias acceptButton: doneButton
	property string acceptText: dialogDoneOptions === VenusOS.ModalDialog_DoneOptions_SetAndCancel
			  //% "Set"
			? qsTrId("modaldialog_set")
			: CommonWords.ok

	property string rejectText: dialogDoneOptions === VenusOS.ModalDialog_DoneOptions_OkOnly
			? ""
			: rejectTextCancel

	readonly property string rejectTextCancel: CommonWords.cancel

	readonly property Item focusedInputItem: root.visible && Theme.virtualKeyboardOpened
			? (root.contentItem.Window.activeFocusItem as TextField ??
				root.contentItem.Window.activeFocusItem as TextInput ??
				// root.contentItem.Window.activeFocusItem as TextArea ?? // not used
				root.contentItem.Window.activeFocusItem as TextEdit)
			: null
	onFocusedInputItemChanged: dialogStateGroup.updateState()

	property DialogShadow shadow

	function handleAccept() {
		if (!root.canAccept || (!!root.tryAccept && !root.tryAccept())) {
			return
		}
		root.accept()
	}

	function handleReject() {
		if (!!root.tryReject && !root.tryReject()) {
			return
		}
		root.reject()
	}

	// Base type for contentItem of child dialogs.
	// Inline components cannot see the ids of the enclosing file, so the dialog must be passed in
	// explicitly; otherwise 'root' would resolve to whatever 'root' is in the instantiating file.
	component FocusableContentItem : FocusScope {
		required property ModalDialog dialog

		// Give the initial focus to this content item so that child UI controls will receive focus.
		focus: true

		implicitWidth: Theme.geometry_modalDialog_width
		implicitHeight: Theme.geometry_modalDialog_contentItem_defaultHeight

		KeyNavigation.down: Global.keyNavigationEnabled ? (dialog?.footer ?? null) : null
		Keys.onEscapePressed: dialog?.handleReject()
		Keys.enabled: Global.keyNavigationEnabled

		// If a text field is focused and the Qt/native VKB is shown, and the user clicks outside of
		// the focused item, then close the VKB (by removing the focus).
		MouseArea {
			anchors.fill: parent
			enabled: !!dialog?.focusedInputItem
			onClicked: dialog.focusedInputItem.focus = false
		}
	}

	// Use x/y positioning instead of anchors, so that the dialog can be moved for the VKB and by
	// the DialogDragger.
	x: (Theme.geometry_screen_width - width) / 2
	y: root.defaultY

	/*
	If you only specify implicitWidth & implicitHeight here, and shrink the browser (or desktop app) window from 100% -> 0%,
	the dialog scales correctly with the rest of the app down to ~60%, and then scales down at a faster rate than the
	rest of the app. Specifying 'width' and 'height' instead of only 'implicitWidth' and 'implicitHeight' for ModalDialog
	makes it scale properly when you shrink the window. See https://bugreports.qt.io/browse/QTBUG-127068
	*/
	width: Math.min(
		Theme.geometry_screen_width,
		Math.max(
			implicitBackgroundWidth + leftInset + rightInset,
			implicitContentWidth + leftPadding + rightPadding))
	height: Math.min(
		Theme.geometry_screen_height,
		Math.max(
			implicitBackgroundHeight + topInset + bottomInset,
			implicitContentHeight + topPadding + bottomPadding + implicitHeaderHeight + implicitFooterHeight))
	modal: true
	topPadding: topInset + Theme.geometry_modalDialog_topPadding
	bottomPadding: bottomInset + Theme.geometry_modalDialog_bottomPadding

	// When "cancel" is the only action available, allow auto-closing with ESC or external clicks.
	// Otherwise, force the user to explicitly cancel with a button click (or drag away in portrait).
	closePolicy: root.dialogDoneOptions === VenusOS.ModalDialog_DoneOptions_CancelOnly
			? T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
			: T.Popup.NoAutoClose

	// Ideally, focus would be false and the user could enable key navigation while the dialog was
	// open, by pressing a navigation key. However, if focus=false to begin with, then no key events
	// would be received. So, just enable it when the dialog is opened, if key nav is enabled.
	focus: Global.keyNavigationEnabled

	// Only provide transitions if animations are enabled. Ideally the transitions would always be
	// set but with 'enabled' set to only run when needed, but due to QTBUG-142410 the enabled value
	// is not respected.
	enter: Global.animationEnabled ? enterTransition : null
	exit: Global.animationEnabled ? exitTransition : null

	Transition {
		id: enterTransition
		NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: Theme.animation_page_fade_duration }
	}
	Transition {
		id: exitTransition
		NumberAnimation {
			loops: Qt.platform.os == "wasm" ? 0 : 1 // workaround wasm crash, see https://bugreports.qt.io/browse/QTBUG-121382
			property: "opacity"; from: 1.0; to: 0.0; duration: Theme.animation_page_fade_duration
		}
	}

	background: Rectangle {
		implicitWidth: Theme.geometry_modalDialog_width
		implicitHeight: Theme.geometry_modalDialog_height
		topLeftRadius: root.backgroundTopRadius
		topRightRadius: root.backgroundTopRadius
		bottomLeftRadius: root.backgroundBottomRadius
		bottomRightRadius: root.backgroundBottomRadius
		color: root.backgroundColor
		border.color: Theme.color_modalDialog_border
		border.width: root.borderWidth

		DialogShadow {
			id: dialogShadow
			anchors {
				centerIn: parent
				// Move the shadow upwards to account for the shadow offset in portrait when the
				// dialog is at the bottom of the screen.
				verticalCenterOffset: Theme.screenSize === Theme.Portrait ? -(root.y / 2) : 0
			}

			// Increase the shadow height beyond the screen, in case the dialog moves upwards to
			// make space for the VKB.
			height: (Screen.height * 2) / Global.scalingRatio

			Component.onCompleted: root.shadow = dialogShadow
		}
	}

	header: Loader {
		width: Math.max(implicitWidth, Theme.geometry_modalDialog_width)
		height: Math.max(implicitHeight, Theme.geometry_modalDialog_header_height)
		sourceComponent: Theme.screenSize === Theme.Portrait ? portraitHeaderComponent : landscapeHeaderComponent

		Component {
			id: landscapeHeaderComponent

			ColumnLayout {
				visible: root.headerShowsTitles
				spacing: Theme.geometry_modalDialog_header_spacing

				Label {
					horizontalAlignment: Text.AlignHCenter
					font.pixelSize: Theme.font_dialog_secondaryTitle_size
					text: root.secondaryTitle
					textFormat: root.titleTextFormat
					elide: Text.ElideRight
					visible: text.length > 0
					Layout.fillWidth: true
					Layout.topMargin: Theme.geometry_modalDialog_header_verticalPadding
				}

				Label {
					horizontalAlignment: Text.AlignHCenter
					font.pixelSize: root.secondaryTitle.length ? Theme.font_dialog_header_smallSize : Theme.font_dialog_header_largeSize
					text: root.title
					textFormat: root.titleTextFormat
					elide: Text.ElideRight
					Layout.fillWidth: true
				}
			}
		}

		Component {
			id: portraitHeaderComponent

			DialogHeader_Portrait {
				dialogDoneOptions: root.dialogDoneOptions
				title: root.headerShowsTitles ? root.title : ""
				titleTextFormat: root.titleTextFormat
				secondaryTitle: root.headerShowsTitles ? root.secondaryTitle : ""

				// Allow the dialog to be cancelled by dragging it off-screen. It would be better to
				// put this in the background, but on mobile the dialog background does not receive
				// the mouse drag events.
				DialogDragger {
					anchors.fill: parent
					z: -1 // avoid interfering with clicks on RoundCloseButton in the header.
					dialog: root
					shadow: root.shadow
				}

				onCloseButtonClicked: root.handleReject()
			}
		}
	}

	footer: FocusScope {
		visible: root.dialogDoneOptions !== VenusOS.ModalDialog_DoneOptions_NoOptions
		implicitHeight: visible ? Theme.geometry_modalDialog_footer_height : 0
		focus: false

		// Do not allow enter/return to accept the dialog when the footer buttons are
		// focused, as it would be confusing as to whether the Enter/Return key is
		// accepting the dialog or pressing the Cancel button to reject the dialog.
		Keys.onEscapePressed: root.handleReject()
		Keys.enabled: Global.keyNavigationEnabled

		SeparatorBar {
			id: footerTopSeparator
			anchors {
				top: parent.top
				left: parent.left
				leftMargin: root.background.border.width
				right: parent.right
				rightMargin: root.background.border.width
			}
			visible: Theme.screenSize !== Theme.Portrait
		}
		Button {
			id: rejectButton
			anchors {
				left: parent.left
				right: footerMidSeparator.left
				top: footerTopSeparator.bottom
				bottom: parent.bottom
				bottomMargin: root.background.border.width
			}
			font.pixelSize: Theme.font_size_body2
			color: Theme.color_font_primary
			spacing: 0
			visible: root.dialogDoneOptions !== VenusOS.ModalDialog_DoneOptions_OkOnly
					&& Theme.screenSize !== Theme.Portrait
			enabled: visible
			focus: enabled
			text: root.rejectText

			onClicked: root.handleReject()
		}

		SeparatorBar {
			id: footerMidSeparator
			visible: rejectButton.visible
			anchors {
				horizontalCenter: parent.horizontalCenter
				bottom: parent.bottom
				bottomMargin: root.background.border.width
				top: footerTopSeparator.bottom
			}
			width: Theme.geometry_modalDialog_footer_midSeparator_width
		}

		Button {
			id: doneButton
			anchors {
				left: rejectButton.visible ? footerMidSeparator.right : parent.left
				right: parent.right
				rightMargin: root.background.border.width
				top: footerTopSeparator.bottom
				bottom: parent.bottom
				bottomMargin: root.background.border.width
			}
			focus: enabled && !rejectButton.enabled
			font.pixelSize: Theme.font_dialog_acceptButton_size
			color: root.acceptButtonForegroundColor !== undefined ? root.acceptButtonForegroundColor
				: checked ? Theme.color_button_down_text
				: Theme.color_font_primary
			spacing: 0
			text: root.acceptText
			enabled: root.canAccept

			// In portrait layout, the accept button fills the width of the dialog, and has a
			// coloured background.
			leftInset: Theme.geometry_modalDialog_acceptButton_horizontalInset
			rightInset: Theme.geometry_modalDialog_acceptButton_horizontalInset
			topInset: Theme.geometry_modalDialog_acceptButton_topInset
			bottomInset: Theme.geometry_modalDialog_acceptButton_bottomInset
			flat: Theme.screenSize !== Theme.Portrait
			checked: !flat

			KeyNavigation.left: rejectButton
			onClicked: root.handleAccept()

			Binding {
				when: !!root.acceptButtonBackground
				target: doneButton
				property: "background"
				value: root.acceptButtonBackground
			}
		}
	}

	readonly property StateGroup _dialogStateGroup: StateGroup {
		id: dialogStateGroup

		property real initialFocusedItemY

		// To ensure the focused text field is not hidden behind the VKB, move the dialog when a
		// text field is focused, and the Qt VKB (on GX) or the native mobile VKB (on Wasm) appears.
		function updateState() {
			if (!root.focusedInputItem) {
				state = ""
				return
			}

			// Find the global y position of the focused input item.
			initialFocusedItemY = Global.main.y + root.contentItem.y + root.focusedInputItem.mapToItem(root.contentItem, 0, 0).y
			state = "focused"
		}

		states: State {
			name: "focused"

			PropertyChanges {
				root.y: Math.min(root.defaultY,
						Theme.visualViewportBottom
							- dialogStateGroup.initialFocusedItemY
							- root.focusedInputItem.height
							- Theme.geometry_inputPanel_topMargin)
			}
		}

		transitions: [
			Transition {
				enabled: Global.animationEnabled

				NumberAnimation {
					property: "y"
					duration: Theme.animation_inputPanel_slide_duration
					easing.type: Easing.InOutQuad
				}
			}
		]

		// Similarly to _preventScrollOnIos() in WasmVirtualKeyboardHandler: after the dialog y
		// settles, re-click the active text field to avoid the visualViewport auto-scroll on iOS.
		readonly property Connections _yChangeListener: Connections {
			target: root
			enabled: Qt.platform.os === "wasm" && dialogStateGroup.state === "focused"

			function onYChanged() {
				delayedClick.restart()
			}
		}
		readonly property Timer delayedClick: Timer {
			id: delayedClick

			interval: 250
			onTriggered: UiConfig.mouseClick(root.focusedInputItem)
		}
	}

	Component.onCompleted: {
		if (Global.main && Global.main.requiresRotation) {
			// we cannot manually position the header or footer.
			// just reject the dialog for now.
			// TODO: use eglfs and rotate the entire surface.
			// See: issue #2702.
			Qt.callLater(reject)
		}
	}
}
