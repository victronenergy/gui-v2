/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	The button that adds or updates an app, with a caption under it.

	Apps cannot be added or updated via VRM yet. Via VRM, the button is turned off, its caption
	says so, and pressing it shows a toast that says so.
*/
ListButton {
	id: root

	// True if the button can be pressed, apart from via VRM.
	property bool available
	// The caption, apart from via VRM.
	property string caption

	//% "Not available via VRM currently."
	readonly property string _notViaVrmText: qsTrId("appuploadbutton_not_via_vrm")

	interactive: available && !BackendConnection.vrm

	contentItem: ListButtonCaptionContent {
		listItem: root
		caption: BackendConnection.vrm ? root._notViaVrmText : root.caption
	}

	background: ListSettingBackground {
		color: root.flat ? "transparent" : Theme.color_listItem_background
		indicatorColor: root.backgroundIndicatorColor
		focus: BackendConnection.vrm

		Keys.onSpacePressed: notAvailablePressArea.clicked(null)
		Keys.enabled: Global.keyNavigationEnabled

		MouseArea {
			id: notAvailablePressArea

			anchors.fill: parent
			enabled: !root.clickable && (BackendConnection.vrm || !root.userHasWriteAccess)
			onClicked: {
				// A user without write access is told that first, as by any other ListButton.
				if (root.checkWriteAccessLevel() && BackendConnection.vrm) {
					Global.showToastNotification(VenusOS.Notification_Info, root._notViaVrmText)
				}
			}
		}
	}
}
