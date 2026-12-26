/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VeUtil

/*
	Counts the services under the given uids whose value at childPath passes accept(), and finds the
	one with the lowest instance.

	A device that leaves an MQTT broker keeps its branch, with every value invalidated, so a count
	of the model's rows would still include it. gui-v2 counts only valid devices.
*/
Instantiator {
	id: root

	required property list<string> serviceUids   // e.g. "mqtt/solarcharger", whose children are services
	required property string childPath           // e.g. "/DeviceInstance"
	property var accept: (item) => item.valid

	// The number of services whose value passes accept().
	readonly property int matchCount: _matchCount
	property int _matchCount
	// The matching service with the lowest instance, e.g. "mqtt/acsystem/0", or "" for none.
	readonly property string firstMatchUid: _firstMatchUid
	property string _firstMatchUid

	function _update() {
		let matches = 0
		let firstUid = ""
		let firstInstance = Infinity
		for (let i = 0; i < count; ++i) {
			const item = objectAt(i) as VeQuickItem
			if (item && accept(item)) {
				++matches
				const instance = parseInt(item.serviceUid.split("/").pop())
				if (instance < firstInstance) {
					firstInstance = instance
					firstUid = item.serviceUid
				}
			}
		}
		_matchCount = matches
		_firstMatchUid = firstUid
	}

	model: VeQItemTableModel {
		uids: root.serviceUids
		flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
	}
	delegate: VeQuickItem {
		required property var model
		readonly property string serviceUid: model.uid
		uid: model.uid + root.childPath
		onValueChanged: Qt.callLater(root._update)
	}
	onObjectAdded: Qt.callLater(root._update)
	onObjectRemoved: Qt.callLater(root._update)
	onAcceptChanged: Qt.callLater(root._update)
}
