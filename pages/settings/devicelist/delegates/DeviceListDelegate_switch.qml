/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

DeviceListDelegate {
	id: root

	text: {
		if (device.customName) {
			return device.customName
		} else if (device.deviceInstance >= 0 && device.productName) {
			return `${device.productName} (${device.deviceInstance})`
		} else {
			return ""
		}
	}
	quantityModel: QuantityObjectModel {
		QuantityObject { object: stateItem; key: "textValue"; unit: VenusOS.Units_None }
	}

	onClicked: Global.openDevicePage(root.device.serviceUid)

	VeQuickItem {
		id: stateItem

		readonly property string textValue: VenusOS.switch_deviceStateToText(value)

		uid: root.device.serviceUid + "/State"
	}
}
