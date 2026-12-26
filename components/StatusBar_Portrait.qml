/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.impl as CP
import Victron.VenusOS

Item { // Doesn't need to be a FocusScope, as we don't need key navigation in portrait layout.
	id: root

	required property PageStack pageStack

	signal sidePanelToggled()

	implicitWidth: Theme.geometry_screen_width
	implicitHeight: Theme.geometry_statusBar_height

	RowLayout {
		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
			bottom: parent.bottom
		}
		spacing: 0

		StatusBarButton {
			id: backButton

			leftInset: Theme.geometry_statusBar_spacing
			bottomInset: Theme.geometry_statusBar_spacing
			icon.source: "qrc:/images/icon_back_32.svg"
			enabled: breadcrumbs.enabled
			visible: breadcrumbs.visible
			opacity: breadcrumbs.opacity

			Layout.alignment: Qt.AlignTop
			KeyNavigation.right: quickAccessView
			onClicked: Global.pageManager.popPage()
		}

		Breadcrumbs {
			id: breadcrumbs

			pageStack: root.pageStack
			Layout.fillWidth: true
			Layout.topMargin: ((backButton.height - height) / 2) - Theme.geometry_statusBar_spacing/2
			Layout.alignment: Qt.AlignTop
		}

		// The page's title, hidden while the installer's button is shown in its place.
		Label {
			leftPadding: Theme.geometry_statusBar_horizontalMargin
			rightPadding: Theme.geometry_statusBar_spacing
			verticalAlignment: Text.AlignVCenter
			font.pixelSize: Theme.font_size_body2
			fontSizeMode: Text.HorizontalFit
			text: Global.mainView?.currentPage?.title ?? ""
			textFormat: Text.PlainText
			visible: !breadcrumbs.visible && !installerButton.visible

			Layout.fillWidth: true
			Layout.alignment: Qt.AlignTop
			Layout.preferredHeight: Theme.geometry_statusBar_button_height
		}

		InstallerButton {
			id: installerButton

			// Expand clickable area on left and bottom edges.
			leftInset: Theme.geometry_statusBar_horizontalMargin
			bottomInset: Theme.geometry_statusBar_spacing
			// A plugin page with the same file name has a different URL.
			enabled: !breadcrumbs.visible && (Services.installerInformation?.valid ?? false)
					&& (Global.mainView?.swipeView?.currentItem?.url ?? "") === "qrc:/qt/qml/Victron/VenusOS/pages/BriefPage.qml"
			visible: enabled

			Layout.alignment: Qt.AlignTop
			KeyNavigation.right: notificationButton
		}

		// Keeps the buttons on the right while the installer's button is shown in place of the title.
		Item {
			visible: installerButton.visible
			Layout.fillWidth: true
		}

		StatusBarWeather {
			id: weather

			visible: active && !breadcrumbs.visible
			Layout.alignment: Qt.AlignTop
			Layout.preferredHeight: Theme.geometry_statusBar_button_height
		}

		StatusBarButton {
			id: notificationButton

			enabled: Services.notifications.statusBarNotificationIconVisible
			visible: !breadcrumbs.visible && enabled
			leftInset: Theme.geometry_statusBar_spacing
			rightInset: Theme.geometry_statusBar_spacing / 2
			bottomInset: Theme.geometry_statusBar_spacing
			color: Services.notifications.statusBarNotificationIconColor
			icon.source: Services.notifications.statusBarNotificationIconSource

			Layout.alignment: Qt.AlignTop
			KeyNavigation.right: quickAccessView.firstFocusableButton

			onClicked: Global.mainView.goToNotificationsPage()
		}

		QuickAccessView {
			id: quickAccessView

			model: Global.mainView?.cardsLoader.quickAccessModel ?? null

			// The installer button, the weather and the notification button keep their widths; the
			// title and the spacer shrink to make room for the buttons.
			visibleButtonCount: Math.min(3, quickAccessView.buttonCountForWidth(root.width
					- (installerButton.visible ? installerButton.implicitWidth : 0)
					- (weather.visible ? weather.implicitWidth : 0)
					- (notificationButton.visible ? notificationButton.implicitWidth : 0)))
			collapseHiddenButtons: true
			popupLayoutDirection: Qt.RightToLeft

			// Expand clickable area on all edges except the top.
			firstLeftInset: Theme.geometry_statusBar_spacing / 2
			lastRightInset: Theme.geometry_statusBar_horizontalMargin
			buttonInset: Theme.geometry_statusBar_spacing / 2
			visible: !breadcrumbs.visible

			Layout.alignment: Qt.AlignTop
		}
	}
}
