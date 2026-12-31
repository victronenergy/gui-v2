/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS
import QtTest

TestCase {
	id: root

	name: "PvInverterTrackersTest"
	when: windowShown
	width: 800
	height: 480
	visible: true

	readonly property int smaProductId: 0xA143

	// Each test uses its own service, so that no data is shared between tests.
	property int serviceCount

	Component {
		id: listComponent
		PvInverterTrackerList {}
	}

	Component {
		id: trackerComponent
		PvInverterTracker {}
	}

	Component {
		id: tableComponent
		PvInverterTrackerTable {
			width: 800
		}
	}

	Component {
		id: pvInverterComponent
		PvInverter {}
	}

	function newServiceUid() {
		return "mock/com.victronenergy.pvinverter.tracker_test_" + (++serviceCount)
	}

	function addTracker(serviceUid, id, voltage, current, power) {
		MockManager.setValue(serviceUid + "/Pv/" + id + "/V", voltage)
		if (current !== undefined) {
			MockManager.setValue(serviceUid + "/Pv/" + id + "/I", current)
		}
		MockManager.setValue(serviceUid + "/Pv/" + id + "/P", power)
	}

	function createList(serviceUid, productId) {
		return createTemporaryObject(listComponent, root, { serviceUid: serviceUid, productId: productId })
	}

	function cleanupTestCase() {
		MockManager.removeServices("pvinverter")
	}

	function test_trackerIds_data() {
		return [
			{ tag: "one tracker", ids: [0] },
			{ tag: "two trackers", ids: [0, 1] },
			{ tag: "six trackers", ids: [0, 1, 2, 3, 4, 5] },
			{ tag: "eleven trackers, numeric order", ids: [10, 2, 0, 9, 1, 3, 4, 5, 6, 7, 8] },
		]
	}

	function test_trackerIds(data) {
		const serviceUid = newServiceUid()
		for (const id of data.ids) {
			addTracker(serviceUid, id, 400, 2, 800)
		}
		const list = createList(serviceUid, smaProductId)
		tryCompare(list.trackerIds, "length", data.ids.length)
		compare(list.trackerIds, data.ids.slice().sort((a, b) => a - b))
	}

	function test_hidden_data() {
		return [
			{ tag: "Fronius with tracker data", productId: 0xA142, hasTrackers: true },
			{ tag: "generic SunSpec with tracker data", productId: 0xA144, hasTrackers: true },
			{ tag: "ABB with tracker data", productId: 0xA145, hasTrackers: true },
			{ tag: "SolarEdge with tracker data", productId: 0xA146, hasTrackers: true },
			{ tag: "SMA without tracker data", productId: smaProductId, hasTrackers: false },
		]
	}

	function test_hidden(data) {
		const serviceUid = newServiceUid()
		MockManager.setValue(serviceUid + "/Ac/Power", 1000)
		if (data.hasTrackers) {
			addTracker(serviceUid, 0, 400, undefined, 500)
			addTracker(serviceUid, 1, 410, undefined, 500)
		}
		const list = createList(serviceUid, data.productId)
		const table = createTemporaryObject(tableComponent, root, { trackers: list })
		wait(0)
		compare(list.trackerIds.length, 0)
		compare(table.count, 0)
		compare(table.headerItem, null)
		compare(table.implicitHeight, 0)
	}

	function test_values() {
		const serviceUid = newServiceUid()
		addTracker(serviceUid, 0, 320, 8.5, 2720)
		const tracker = createTemporaryObject(trackerComponent, root, { serviceUid: serviceUid, trackerId: 0 })
		compare(tracker.voltage, 320)
		compare(tracker.current, 8.5)
		compare(tracker.power, 2720)

		addTracker(serviceUid, 0, 310, 8, 2480)
		tryCompare(tracker, "voltage", 310)
		compare(tracker.current, 8)
		compare(tracker.power, 2480)

		// Values that become invalid must not keep the previous reading.
		addTracker(serviceUid, 0, null, null, null)
		tryVerify(() => isNaN(tracker.voltage))
		verify(isNaN(tracker.current))
		verify(isNaN(tracker.power))
	}

	function test_missingCurrentIsNotCalculated() {
		const serviceUid = newServiceUid()
		addTracker(serviceUid, 0, 400, undefined, 800)
		const tracker = createTemporaryObject(trackerComponent, root, { serviceUid: serviceUid, trackerId: 0 })
		compare(tracker.voltage, 400)
		compare(tracker.power, 800)
		verify(isNaN(tracker.current))
	}

	function test_tableRowsFollowTrackers() {
		const serviceUid = newServiceUid()
		MockManager.setValue(serviceUid + "/Ac/Power", 1000)
		const list = createList(serviceUid, smaProductId)
		const table = createTemporaryObject(tableComponent, root, { trackers: list })
		compare(table.count, 0)

		addTracker(serviceUid, 0, 400, 2, 800)
		addTracker(serviceUid, 1, 410, 2, 820)
		tryCompare(table, "count", 2)
		verify(table.headerItem)
		tryVerify(() => table.itemAtIndex(1) !== null)
		compare(table.itemAtIndex(0).modelData, 0)
		compare(table.itemAtIndex(1).modelData, 1)

		// The row keeps the tracker number of its path when an earlier tracker disappears.
		MockManager.removeValue(serviceUid + "/Pv/0")
		tryCompare(table, "count", 1)
		tryVerify(() => table.itemAtIndex(0)?.modelData === 1)
	}

	function test_productIdBecomesKnownLater() {
		const serviceUid = newServiceUid()
		addTracker(serviceUid, 0, 400, 2, 800)
		const list = createList(serviceUid, 0)
		compare(list.trackerIds.length, 0)
		list.productId = smaProductId
		tryCompare(list.trackerIds, "length", 1)
	}

	function test_serviceRemoved() {
		const serviceUid = newServiceUid()
		addTracker(serviceUid, 0, 400, 2, 800)
		const list = createList(serviceUid, smaProductId)
		const table = createTemporaryObject(tableComponent, root, { trackers: list })
		tryCompare(table, "count", 1)

		MockManager.removeValue(serviceUid)
		tryCompare(table, "count", 0)
	}

	function test_acValuesUnaffected() {
		const serviceUid = newServiceUid()
		MockManager.setValue(serviceUid + "/Ac/Power", 5200)
		MockManager.setValue(serviceUid + "/Ac/L1/Power", 5200)
		MockManager.setValue(serviceUid + "/Ac/L1/Voltage", 230)
		MockManager.setValue(serviceUid + "/Ac/L1/Current", 22.6)
		addTracker(serviceUid, 0, 320, 8.5, 2720)
		addTracker(serviceUid, 1, 310, 8, 2480)

		const pvInverter = createTemporaryObject(pvInverterComponent, root, { serviceUid: serviceUid })
		tryCompare(pvInverter, "power", 5200)
		compare(pvInverter.voltage, 230)
		compare(pvInverter.current, 22.6)
		compare(pvInverter.phases.count, 1)
	}
}
