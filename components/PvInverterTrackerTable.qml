/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	A table of the voltage, current and power of each MPPT tracker of an SMA PV inverter.
*/
QuantityTable {
	id: root

	required property PvInverterTrackerList trackers

	model: root.trackers?.trackerIds ?? []
	header: root.count > 0 ? trackerHeaderComponent : null

	delegate: QuantityTable.TableRow {
		id: tableRow

		required property var modelData

		//: %1 = tracker number, starting at 1 (e.g. "MPPT 1")
		//% "MPPT %1"
		headerText: qsTrId("pvinverter_tracker_mppt_x").arg(tableRow.modelData + 1)
		model: QuantityObjectModel {
			QuantityObject { object: tracker; key: "voltage"; unit: VenusOS.Units_Volt_DC }
			QuantityObject { object: tracker; key: "current"; unit: VenusOS.Units_Amp }
			QuantityObject { object: tracker; key: "power"; unit: VenusOS.Units_Watt }
		}

		PvInverterTracker {
			id: tracker

			serviceUid: root.trackers?.serviceUid ?? ""
			trackerId: tableRow.modelData
		}
	}

	Component {
		id: trackerHeaderComponent

		QuantityTable.TableHeader {
			headerText: CommonWords.tracker
			model: [
				{ text: CommonWords.voltage, unit: VenusOS.Units_Volt_DC },
				{ text: CommonWords.current_amps, unit: VenusOS.Units_Amp },
				{ text: CommonWords.power_watts, unit: VenusOS.Units_Watt }
			]
		}
	}
}
