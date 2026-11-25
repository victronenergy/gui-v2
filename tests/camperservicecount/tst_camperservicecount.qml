/*
 * Copyright (C) 2026 Victron Energy B.V.
 * See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS
import Victron.VeUtil

/*
	Tests the standalone RV app's ServiceCount (tools/camperview/qml), which the build copies here.

	The mock values are laid out as MQTT lays them out: "<type>/<instance>/<path>". A device that
	leaves the broker keeps its branch with its values invalidated, which the tests do by setting
	them to undefined.
*/
TestCase {
	id: root

	name: "CamperServiceCountTest"

	readonly property string prefix: "mock/com.victronenergy.camperservicecount"

	Component {
		id: solarCount
		ServiceCount {
			serviceUids: [root.prefix + "/solarcharger"]
			childPath: "/DeviceInstance"
		}
	}

	Component {
		id: pvCount
		ServiceCount {
			serviceUids: [root.prefix + "/pvinverter", root.prefix + "/solarcharger2"]
			childPath: "/DeviceInstance"
		}
	}

	Component {
		id: trackerCount
		ServiceCount {
			serviceUids: [root.prefix + "/multi"]
			childPath: "/NrOfTrackers"
			accept: (item) => item.valid && item.value > 0
		}
	}

	Component {
		id: inverterTrackerCount
		ServiceCount {
			serviceUids: [root.prefix + "/inverter"]
			childPath: "/NrOfTrackers"
			accept: (item) => item.valid && item.value > 0
		}
	}

	Component {
		id: acSystemCount
		ServiceCount {
			serviceUids: [root.prefix + "/acsystem"]
			childPath: "/Ac/ActiveIn/ActiveInput"
		}
	}

	function test_countsOnlyValidServices() {
		const type = prefix + "/solarcharger"
		MockManager.setValue(type + "/279/DeviceInstance", 279)
		MockManager.setValue(type + "/280/DeviceInstance", 280)

		const counter = solarCount.createObject(root)
		tryCompare(counter, "matchCount", 2)

		// The device leaves: its branch stays, so the model still has its row.
		MockManager.setValue(type + "/280/DeviceInstance", undefined)
		compare(counter.model.rowCount, 2)
		tryCompare(counter, "matchCount", 1)

		// It comes back.
		MockManager.setValue(type + "/280/DeviceInstance", 280)
		tryCompare(counter, "matchCount", 2)
		counter.destroy()
	}

	function test_countsServicesOfEachUid() {
		MockManager.setValue(prefix + "/pvinverter/20/DeviceInstance", 20)
		MockManager.setValue(prefix + "/solarcharger2/281/DeviceInstance", 281)

		const counter = pvCount.createObject(root)
		tryCompare(counter, "matchCount", 2)
		counter.destroy()
	}

	function test_accept() {
		const type = prefix + "/multi"
		MockManager.setValue(type + "/274/NrOfTrackers", 2)
		MockManager.setValue(type + "/275/NrOfTrackers", 0)

		const counter = trackerCount.createObject(root)
		tryCompare(counter, "matchCount", 1)

		MockManager.setValue(type + "/275/NrOfTrackers", 1)
		tryCompare(counter, "matchCount", 2)
		MockManager.setValue(type + "/274/NrOfTrackers", undefined)
		tryCompare(counter, "matchCount", 1)
		counter.destroy()
	}

	function test_recountsWhenAcceptChanges() {
		const type = prefix + "/inverter"
		MockManager.setValue(type + "/276/NrOfTrackers", 1)
		MockManager.setValue(type + "/277/NrOfTrackers", 3)

		const counter = inverterTrackerCount.createObject(root)
		tryCompare(counter, "matchCount", 2)

		counter.accept = (item) => item.valid && item.value > 2
		tryCompare(counter, "matchCount", 1)
		counter.destroy()
	}

	// The Multi RS system with the lowest instance is the one systemcalc uses.
	function test_firstMatchUid() {
		const type = prefix + "/acsystem"
		MockManager.setValue(type + "/12/Ac/ActiveIn/ActiveInput", 0)
		MockManager.setValue(type + "/3/Ac/ActiveIn/ActiveInput", 240)

		const counter = acSystemCount.createObject(root)
		tryCompare(counter, "firstMatchUid", type + "/3")

		// It leaves the broker.
		MockManager.setValue(type + "/3/Ac/ActiveIn/ActiveInput", undefined)
		tryCompare(counter, "firstMatchUid", type + "/12")
		MockManager.setValue(type + "/12/Ac/ActiveIn/ActiveInput", undefined)
		tryCompare(counter, "firstMatchUid", "")
		counter.destroy()
	}

	function test_matchCountIsReadOnly() {
		const counter = solarCount.createObject(root)
		let error = ""
		try {
			counter.matchCount = 5
		} catch (e) {
			error = e.message
		}
		verify(error.length > 0, "matchCount was writable")
		counter.destroy()
	}
}
