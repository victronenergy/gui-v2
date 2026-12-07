/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

StatusBarButton {
	id: root

	contentItem: Item {
		// The same space each side of the logo as each side of an icon in a button.
		implicitWidth: installerLogo.width + Theme.geometry_statusBar_button_height - Theme.geometry_icon_size_medium
		implicitHeight: installerLogo.height

		InstallerLogo {
			id: installerLogo

			objectName: "installerLogo"
			anchors.centerIn: parent
			source: Services.installerInformation?.logo ?? ""
			maximumWidth: Theme.geometry_statusBar_installerLogo_maximumWidth
			maximumHeight: Theme.geometry_statusBar_installerLogo_maximumHeight
		}
	}

	onClicked: Global.dialogLayer?.open(installerDialogComponent)

	Component {
		id: installerDialogComponent

		InstallerDialog {}
	}
}
