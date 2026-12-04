/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix

	function name(index) {
		if (isNaN(+index))
			return index

		index = +index
		return "Phase L" + ((+index % 3) + 1) + ", device " + (Math.floor(index / 3) + 1) + " (" + index + ")"
	}

	VeQItemTableModel {
		id: tableModel

		uids: [root.bindPrefix + "/Devices"]
		flags: VeQItemTableModel.AddChildren |
			   VeQItemTableModel.AddNonLeaves |
			   VeQItemTableModel.DontAddItem
	}

	GradientListView {
		model: tableModel
		delegate: ListText {
			preferredVisible: dataItem.valid
			text: root.name(model.id)
			dataItem.uid: model.uid + "/SerialNumber"
		}
	}
}
