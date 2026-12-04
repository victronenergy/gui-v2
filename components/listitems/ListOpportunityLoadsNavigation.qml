/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListNavigation {
	id: root

	readonly property alias dataItem: opportunityLoadsMode

	topInset: Theme.geometry_listItem_itemSeparator_height
	//% "Opportunity Loads"
	text: qsTrId("pagesettingssystem_opportunity_loads")
	secondaryText: opportunityLoadsMode.value ? CommonWords.enabled : CommonWords.disabled
	preferredVisible: opportunityLoadsMode.valid
	onClicked: Global.pageManager.pushPage("/pages/settings/PageControllableLoads.qml", { title: text })

	VeQuickItem {
		id: opportunityLoadsMode
		uid: BackendConnection.serviceUidForType("platform") + "/Services/OpportunityLoads/Mode"
	}
}
