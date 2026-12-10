/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VeUtil

/*
	Counts the services under the given uids whose value at childPath passes accept().

	A device that leaves an MQTT broker keeps its branch, with every value invalidated, so a count
	of the model's rows would still include it. gui-v2 counts only valid devices.
*/
Instantiator {
	id: root

	required property list<string> serviceUids   // e.g. "mqtt/solarcharger", whose children are services
	required property string childPath           // e.g. "/DeviceInstance"
	property var accept: (item) => item.valid

	// The number of services whose value passes accept().
	property int matchCount

	function _update() {
		let matches = 0
		for (let i = 0; i < count; ++i) {
			const item = objectAt(i) as VeQuickItem
			if (item && accept(item)) {
				++matches
			}
		}
		matchCount = matches
	}

	model: VeQItemTableModel {
		uids: root.serviceUids
		flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
	}
	delegate: VeQuickItem {
		required property var model
		uid: model.uid + root.childPath
		onValueChanged: Qt.callLater(root._update)
	}
	onObjectAdded: Qt.callLater(root._update)
	onObjectRemoved: Qt.callLater(root._update)
}
