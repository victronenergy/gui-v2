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

	// True if the button can be used. Via VRM, it is always turned off.
	property bool available
	// The caption. Via VRM, the caption says instead that this is not available via VRM.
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

		MouseArea {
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

	// ListButton's own handler tells a user without write access, and otherwise does nothing via
	// VRM, as the button is turned off.
	Keys.onSpacePressed: {
		if (BackendConnection.vrm && root.userHasWriteAccess) {
			Global.showToastNotification(VenusOS.Notification_Info, root._notViaVrmText)
		}
	}
}
