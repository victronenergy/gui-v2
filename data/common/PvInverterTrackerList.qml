/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides the ids of the MPPT trackers of an SMA PV inverter, in numeric order.

	Other PV inverters can publish the same /Pv/<id> paths, but get no tracker ids, so that their
	UI does not change.
*/
QtObject {
	id: root

	required property string serviceUid
	required property int productId

	// VE_PROD_ID_PV_INVERTER_SMA, as defined in dbus-fronius (products.h).
	readonly property int smaProductId: 0xA143
	readonly property bool isSma: productId === smaProductId

	readonly property var trackerIds: isSma ? _trackerIds : []

	property var _trackerIds: []

	readonly property VeQItemTableModel _childModel: VeQItemTableModel {
		uids: root.isSma && root.serviceUid ? [root.serviceUid + "/Pv"] : []
		flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
	}

	readonly property Instantiator _children: Instantiator {
		model: root._childModel

		delegate: QtObject {
			required property string uid

			readonly property string childId: uid.substring(uid.lastIndexOf("/") + 1)
			readonly property bool isTracker: /^\d+$/.test(childId)
			readonly property int trackerId: isTracker ? parseInt(childId, 10) : -1
		}

		onObjectAdded: (index, child) => root._updateTrackerIds()

		// The removed child can still be in the list at this point, so it is left out explicitly.
		onObjectRemoved: (index, child) => root._updateTrackerIds(child)
	}

	function _updateTrackerIds(removedChild) {
		const ids = []
		for (let i = 0; i < _children.count; ++i) {
			const child = _children.objectAt(i)
			if (child !== removedChild && child.isTracker) {
				ids.push(child.trackerId)
			}
		}
		ids.sort((a, b) => a - b)

		// Only assign if the ids changed, so that the table is not rebuilt for other changes.
		if (ids.join(",") !== _trackerIds.join(",")) {
			_trackerIds = ids
		}
	}
}
