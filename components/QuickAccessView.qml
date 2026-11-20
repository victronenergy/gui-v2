/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Templates as T
import Victron.VenusOS

FocusScope {
	id: root

	required property CombinedListModel model

	property bool collapseHiddenButtons: false

	// The direction in which the overflow popup adds columns when its buttons do not fit in one column.
	// Use Qt.RightToLeft when the view is at the right of the screen, so that the popup grows to the
	// left, away from the screen edge.
	property int popupLayoutDirection: Qt.LeftToRight

	// Includes the overflow button when it is shown.
	property int visibleButtonCount: Math.min(_buttonCount, buttonCountForWidth(buttonRow.width))

	property bool showOverflowButton: root.visibleButtonCount < root._buttonCount

	readonly property var focusableButtons: _visibleButtons.filter(button => button.enabled)
	readonly property Item firstFocusableButton: focusableButtons[0] ?? null
	readonly property Item lastFocusableButton: focusableButtons[focusableButtons.length - 1] ?? null

	// Insets that enlarge the buttons' clickable areas. buttonInset applies between buttons.
	property real firstLeftInset
	property real lastRightInset
	property real buttonInset
	property real bottomInset: Theme.geometry_statusBar_spacing

	readonly property bool _cardsActive: Global.mainView?.cardsActive ?? false
	readonly property bool _interactive: Global.pageManager?.interactivity === VenusOS.PageManager_InteractionMode_Interactive
	readonly property bool _switchesAvailable: Services.ioChannels.groups.count > 0
			|| pluginSwitchCards.count > 0

	readonly property int _switchesPaneIndex: {
		const first = model?.firstModel
		for (let i = 0; i < (first?.count ?? 0); ++i) {
			if (first.get(i).buttonId === "aux") {
				return i
			}
		}
		return -1
	}
	// The Switches button stays while its pane is open, so that the pane can be closed.
	readonly property bool _omitSwitchesButton: _switchesPaneIndex >= 0 && !_switchesAvailable
			&& !_paneOpened(model.firstModel.get(_switchesPaneIndex))
	readonly property int _buttonCount: (model?.count ?? 0) - (_omitSwitchesButton ? 1 : 0)

	readonly property var _visibleButtons: {
		let buttons = []
		for (let i = 0; i < buttonRow.children.length; ++i) {
			const button = buttonRow.children[i]
			if (button instanceof StatusBarButton && button.visible) {
				buttons.push(button)
			}
		}
		buttons.sort((a, b) => a.index - b.index)
		if (moreButtonLoader.visible && moreButtonLoader.item) {
			buttons.push(moreButtonLoader.item)
		}
		return buttons
	}

	readonly property var _popupButtons: {
		let buttons = []
		const slots = popupLoader.item?.contentItem.children
		for (let i = 0; i < slots?.length; ++i) {
			if (slots[i] instanceof StatusBarButton) {
				buttons.push(slots[i])
			}
		}
		return buttons.sort((a, b) => a.index - b.index)
	}

	implicitWidth: buttonRow.implicitWidth
	implicitHeight: Theme.geometry_statusBar_button_height

	GuiPluginIntegrationModel {
		id: pluginSwitchCards
		type: GuiPluginLoader.QuickAccessPaneCard
		cardType: GuiPluginLoader.SwitchesCard
	}

	// The number of buttons, including the overflow button, that fit in the given width. It is at
	// least one, so that a button is shown even when none fits.
	function buttonCountForWidth(width) {
		return Math.max(1, Math.floor((width - firstLeftInset - lastRightInset + 2 * buttonInset)
				/ (Theme.geometry_statusBar_button_height + 2 * buttonInset)))
	}

	function _paneForButton(index) {
			const modelIndex = _omitSwitchesButton && index >= _switchesPaneIndex ? index + 1 : index
			const first = root.model.firstModel
			return modelIndex < first.count ? first.get(modelIndex)
						: root.model.secondModel.integrationAt(modelIndex - first.count)
	}

	function _paneOpened(pane) {
		return _cardsActive
				&& (Global.mainView.cardsLoader?.source == pane.url || Global.mainView.cardsLoader?.pluginUrl == pane.url)
	}

	function _leftInset(button) {
		return _visibleButtons[0] === button ? firstLeftInset : buttonInset
	}

	function _rightInset(button) {
		return _visibleButtons[_visibleButtons.length - 1] === button ? lastRightInset : buttonInset
	}

	component QuickAccessButton: StatusBarButton {
		property Item view
		property var pane

		readonly property bool paneOpened: view._paneOpened(pane)
		readonly property bool shown: (pane.buttonId === "aux" || Global.allPagesLoaded)
				&& (!view._cardsActive || paneOpened)

		implicitWidth: implicitBackgroundWidth + leftInset + rightInset
		icon.source: paneOpened ? pane.iconActive : pane.icon
		enabled: shown && view._interactive
		opacity: shown && view._interactive ? 1 : 0

		onClicked: paneOpened ? Global.mainView.cardsLoader.hide()
				: Global.mainView.cardsLoader.show(pane.buttonId ?? pane.pluginName, pane.url)
	}

	// A binding on the popup's visible would reopen the popup when the pane closes, or when the UI
	// leaves idle mode.
	on_CardsActiveChanged: {
		if (_cardsActive) {
			popupLoader.item?.close()
		}
	}
	on_InteractiveChanged: {
		if (!_interactive) {
			popupLoader.item?.close()
		}
	}

	Row {
		id: buttonRow

		width: parent.width

		Repeater {
			id: buttonRepeater

			model: root.showOverflowButton ? root.visibleButtonCount - 1 : root._buttonCount

			delegate: QuickAccessButton {
				id: button

				required property int index

				view: root
				pane: root._paneForButton(index)
				leftInset: root._leftInset(button)
				rightInset: root._rightInset(button)
				bottomInset: root.bottomInset
				visible: shown || !root.collapseHiddenButtons

				KeyNavigation.right: index >= 0 && index < buttonRepeater.count - 1
						? buttonRepeater.itemAt(index + 1)
						: root.showOverflowButton ? moreButtonLoader.item : root.KeyNavigation.right
			}
		}

		Loader {
			id: moreButtonLoader

			visible: root.showOverflowButton
			enabled: status === Loader.Ready

			sourceComponent: StatusBarButton {
				id: moreButton

				// Read from the model, because the popup's buttons do not exist until the popup is opened.
				readonly property var openedPopupPane: {
					if (!root.showOverflowButton) {
						return null
					}
					for (let i = root.visibleButtonCount - 1; i < root._buttonCount; ++i) {
						const pane = root._paneForButton(i)
						if (root._paneOpened(pane)) {
							return pane
						}
					}
					return null
				}

				readonly property bool shown: Global.allPagesLoaded && !root._cardsActive || openedPopupPane !== null

				implicitWidth: implicitBackgroundWidth + leftInset + rightInset
				leftInset: root._leftInset(moreButton)
				rightInset: root._rightInset(moreButton)
				enabled: shown && root._interactive && root.showOverflowButton
				opacity: shown && root._interactive ? 1 : 0

				icon.source: openedPopupPane ? openedPopupPane.iconActive : "qrc:/images/icon_more_dots.svg"
				icon.cache: openedPopupPane === null

				KeyNavigation.right: root.KeyNavigation.right

				onClicked: {
					if (openedPopupPane) {
						popupLoader.item?.close()
						popupLoader.active = false
						Global.mainView.cardsLoader.hide()
					} else if (popupLoader.item?.opened) {
						popupLoader.item.close()
					} else {
						popupLoader.active = true
						popupLoader.item?.open()
					}
				}
			}
		}
	}

	Loader {
		id: popupLoader
		active: false

		sourceComponent: T.Popup {
			id: overflowPopup

			property real _windowBottom: overflowPopup.parent?.Window.height ?? Theme.geometry_screen_height
			readonly property int _buttonsPerColumn: Math.max(1, Math.floor(
					(_windowBottom - y - Theme.geometry_comboBox_verticalPadding - topPadding - bottomPadding)
					/ Theme.geometry_statusBar_button_height))

			function _buttonAt(index) {
				return index >= 0 && index < moreButtonsRepeater.count ? moreButtonsRepeater.itemAt(index) : null
			}

			parent: moreButtonLoader.item
			x: root.popupLayoutDirection === Qt.RightToLeft
					? moreButtonLoader.item.width - moreButtonLoader.item.rightInset - width
					: moreButtonLoader.item.leftInset
			y: moreButtonLoader.item.height + moreButtonLoader.item.bottomInset

			implicitWidth: implicitContentWidth + leftPadding + rightPadding
			implicitHeight: implicitContentHeight + topPadding + bottomPadding
			padding: Theme.geometry_button_border_width

			focus: Global.keyNavigationEnabled

			// A press on the overflow button must not close the popup, or the button's click would
			// then reopen it.
			closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutsideParent

			onOpened: {
				if (Global.keyNavigationEnabled) {
					root._popupButtons.find(b => b.enabled)?.forceActiveFocus()
				}
			}
			onClosed: {
				if (Global.keyNavigationEnabled && !(Global.mainView?.cardsActive ?? false)) {
					moreButtonLoader.item?.forceActiveFocus()
				}
			}

			contentItem: Grid {
				flow: Grid.TopToBottom
				layoutDirection: root.popupLayoutDirection
				rows: overflowPopup._buttonsPerColumn

				// A button at the top of a column has no button above it, so Up closes the popup.
				Keys.onUpPressed: overflowPopup.close()

				Repeater {
					id: moreButtonsRepeater

					model: root.visibleButtonCount < root._buttonCount
						   ? root._buttonCount - (root.visibleButtonCount - 1)
						   : 0

					delegate: QuickAccessButton {
						required property int index

						readonly property bool _atColumnTop: index % overflowPopup._buttonsPerColumn === 0
						readonly property bool _atColumnBottom: (index + 1) % overflowPopup._buttonsPerColumn === 0
						readonly property Item _nextColumnButton: overflowPopup._buttonAt(index + overflowPopup._buttonsPerColumn)
						readonly property Item _previousColumnButton: overflowPopup._buttonAt(index - overflowPopup._buttonsPerColumn)

						view: root
						pane: root._paneForButton(index + (root.visibleButtonCount - 1))
						visible: shown

						KeyNavigation.up: _atColumnTop ? null : overflowPopup._buttonAt(index - 1)
						KeyNavigation.down: _atColumnBottom ? null : overflowPopup._buttonAt(index + 1)
						KeyNavigation.left: root.popupLayoutDirection === Qt.RightToLeft ? _nextColumnButton : _previousColumnButton
						KeyNavigation.right: root.popupLayoutDirection === Qt.RightToLeft ? _previousColumnButton : _nextColumnButton
					}
				}
			}

			background: Rectangle {
				color: Theme.color_background_secondary
			}
		}
	}
}
