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

	// If true, a hidden button takes no space, so the shown buttons move together.
	// If false, each button keeps its space while it is hidden.
	property bool collapseHiddenButtons: false

	property int visibleButtonCount: Math.min(model.count,
			(buttonRow.width - firstLeftInset - lastRightInset) / Theme.geometry_statusBar_button_height)

	property bool showOverflowButton: root.visibleButtonCount < (root.model?.count ?? 0)

	readonly property var focusableButtons: {
			let buttons = []
			for (let i = 0; i < buttonRow.children.length; ++i) {
				const button = buttonRow.children[i]
				if (button instanceof StatusBarButton && button.visible && button.enabled) {
					buttons.push(button)
				}
			}
			return buttons.sort((a, b) => a.index - b.index)
		}
	readonly property Item firstFocusableButton: focusableButtons[0] ?? null
	readonly property Item lastFocusableButton: focusableButtons[focusableButtons.length - 1] ?? null

	// Insets that expand the clickable area of the buttons. The first and last insets apply to
	// the left-most and right-most visible buttons, and buttonInset to the edges between them.
	property real firstLeftInset
	property real lastRightInset
	property real buttonInset
	property real bottomInset: Theme.geometry_statusBar_spacing

	readonly property bool _cardsActive: Global.mainView?.cardsActive ?? false
	readonly property bool _interactive: Global.pageManager?.interactivity === VenusOS.PageManager_InteractionMode_Interactive
	readonly property bool _switchesAvailable: Services.ioChannels.groups.count > 0
			|| pluginSwitchCards.count > 0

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

	// Plugin cards for the Switches pane. The pane can be opened when it shows only these.
	GuiPluginIntegrationModel {
		id: pluginSwitchCards
		type: GuiPluginLoader.QuickAccessPaneCard
		cardType: GuiPluginLoader.SwitchesCard
	}

	function _row(index) {
			const first = root.model.firstModel
			return index < first.count ? first.get(index)
						: root.model.secondModel.integrationAt(index - first.count)
	}

	Row {
		id: buttonRow

		width: parent.width

		Repeater {
			id: buttonRepeater

			model: root.showOverflowButton // If we cannot show all available buttons...
				   ? root.visibleButtonCount - 1  // -1 to make space for the "More" button
				   : root.model?.count // show all available buttons

			delegate: StatusBarButton {
				id: button

				required property int index

				readonly property var row: root._row(index)
				readonly property bool paneOpened: Global.mainView.cardsActive &&
							(Global.mainView.cardsLoader?.source == row.url || Global.mainView.cardsLoader?.pluginUrl == row.url)
				readonly property bool available: row.buttonId !== "aux" || root._switchesAvailable || paneOpened
				readonly property bool shown: row.buttonId === "aux" ? (available && !root._cardsActive) || paneOpened
							: Global.allPagesLoaded && (!root._cardsActive || paneOpened)

				leftInset: index === 0 ? root.firstLeftInset : 0
				bottomInset: root.bottomInset
				// Without an active icon, the button keeps its icon while its pane is open.
				icon.source: paneOpened && String(row.iconActive).length > 0 ? row.iconActive : row.icon

				visible: shown || (!root.collapseHiddenButtons && available)
				enabled: shown && root._interactive
				// Fades the button out when the UI is idle.
				opacity: shown && root._interactive ? 1 : 0

				KeyNavigation.right: index >= 0 && index < buttonRepeater.count - 1
						? buttonRepeater.itemAt(index + 1)
						: moreButtonLoader.item

				onClicked: paneOpened ? Global.mainView.cardsLoader.hide()
									: Global.mainView.cardsLoader.show(row.buttonId ?? row.pluginName, row.url)
			}
		}

		Loader {
			id: moreButtonLoader

			sourceComponent: StatusBarButton {

				readonly property var openedPopupButton: root._popupButtons?.find(b => b.paneOpened) ?? null

				readonly property bool shown: Global.allPagesLoaded && !root._cardsActive || (openedPopupButton?.paneOpened ?? false)
				enabled: shown && root._interactive && visible
				opacity: shown && root._interactive && visible ? 1 : 0
				visible: root.showOverflowButton

				icon.source: openedPopupButton ? openedPopupButton.icon.source : "qrc:/images/icon_more_dots.svg"
				icon.cache: openedPopupButton ? false : true

				onClicked: {
					if (openedPopupButton?.paneOpened) {
						popupLoader.item.close()
						popupLoader.active = false
						Global.mainView.cardsLoader.hide()
					} else if (popupLoader.active) {
						popupLoader.item.close()
						popupLoader.active = false
					} else {
						popupLoader.active = true
						if (popupLoader.item) {
							popupLoader.item.open()
						}
					}
				}
			}
			enabled: status === Loader.Ready
		}
	}

	Loader {
		id: popupLoader
		active: false

		sourceComponent: T.Popup {
			id: overflowPopup

			parent: moreButtonLoader.item
			x: moreButtonLoader.item.leftInset
			y: moreButtonLoader.item.height + moreButtonLoader.item.bottomInset

			implicitWidth: implicitContentWidth + leftPadding + rightPadding
			implicitHeight: implicitContentHeight + topPadding + bottomPadding
			padding: Theme.geometry_button_border_width

			visible: !Global.mainView.cardsActive
			focus: Global.keyNavigationEnabled

			// Clicking the overflow button closes the popup, so do not also close it on that press.
			closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutsideParent

			property real _windowBottom: overflowPopup.parent?.Window.height ?? Theme.geometry_screen_height
			height: Math.min(implicitHeight,
					Math.max(0, _windowBottom - moreButtonLoader.height - Theme.geometry_comboBox_verticalPadding))

			contentItem: Column {
				spacing: 0

				Repeater {
					id: moreButtonsRepeater

					model: root.visibleButtonCount < root.model.count
						   ? root.model.count - (root.visibleButtonCount - 1)
						   : 0

					delegate: StatusBarButton {

						required property int index

						readonly property var row: root._row(index + (root.visibleButtonCount - 1))

						readonly property bool paneOpened: Global.mainView.cardsActive && Global.mainView.cardsLoader?.pluginUrl == row.url
						readonly property bool available: root._switchesAvailable || paneOpened
						readonly property bool shown: Global.allPagesLoaded && (!root._cardsActive || paneOpened)
						opacity: root._interactive ? 1 : 0

						icon.source: paneOpened && String(row.iconActive).length > 0 ? row.iconActive : row.icon

						KeyNavigation.down: index >= 0 && index < moreButtonsRepeater.count - 1
								? moreButtonsRepeater.itemAt(index + 1)
								: root.KeyNavigation.down

						onClicked: paneOpened ? Global.mainView.cardsLoader.hide()
											: Global.mainView.cardsLoader.show(row.pluginName, row.url)
					}
				}
			}

			background: Rectangle {
				color: Theme.color_background_secondary
			}
		}
	}
}
