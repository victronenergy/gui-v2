/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Shows the PowerGuard consumption and production limits of a service, under a header. This is
	hidden if the service does not have any PowerGuard paths.
*/
SettingsColumn {
	id: root

	required property string serviceUid

	width: parent?.width ?? 0
	height: effectiveVisible ? implicitHeight : 0 // do not leave a gap in a ListView when hidden
	preferredVisible: powerguardConsumption.effectiveVisible || powerguardProduction.effectiveVisible
	visible: effectiveVisible
	bottomPadding: Theme.geometry_listItem_content_verticalMargin

	SettingsListHeader {
		//% "PowerGuard limits"
		text: qsTrId("device_page_powerguard_limits")
	}

	PowerGuardSettingsNavigation {
		id: powerguardConsumption
		//% "Consumption"
		text: qsTrId("device_page_powerguard_consumption")
		bindPrefix: root.serviceUid + "/PowerGuard/Consumption"
	}
	PowerGuardSettingsNavigation {
		id: powerguardProduction
		//% "Production"
		text: qsTrId("device_page_powerguard_production")
		bindPrefix: root.serviceUid + "/PowerGuard/Production"
	}
}
