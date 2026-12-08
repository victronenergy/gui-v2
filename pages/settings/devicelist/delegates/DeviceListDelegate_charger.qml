/*
** Copyright (C) 2024 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

DeviceListDelegate {
	id: root

	quantityModel: QuantityObjectModel {
		QuantityObject { object: stateItem; key: "textValue"; unit: VenusOS.Units_None }
	}

	onClicked: Global.openDevicePage(root.device.serviceUid)

	VeQuickItem {
		id: stateItem

		readonly property string textValue: VenusOS.system_stateToText(value)

		uid: root.device.serviceUid + "/State"
	}
}
