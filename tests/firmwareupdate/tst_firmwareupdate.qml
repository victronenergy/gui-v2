/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS

// Tests FirmwareUpdate's beta feed options. They come from a list that check-updates.sh writes, with
// a line per beta feed: id, version, name, description and link, separated by tabs.
TestCase {
	id: root

	name: "FirmwareUpdateTest"

	Component {
		id: firmwareUpdateComponent

		FirmwareUpdate {}
	}

	function listUid() {
		return Services.platform.serviceUid + "/Firmware/BetaFeeds/List"
	}

	function createFirmwareUpdate() {
		const firmwareUpdate = createTemporaryObject(firmwareUpdateComponent, root)
		verify(firmwareUpdate !== null)
		return firmwareUpdate
	}

	function compareOptions(actual, expected) {
		compare(actual.length, expected.length, "number of options")
		for (let i = 0; i < expected.length; ++i) {
			compare(Object.keys(actual[i]).sort(), Object.keys(expected[i]).sort(), "keys of option " + i)
			for (const key in expected[i]) {
				compare(actual[i][key], expected[i][key], key + " of option " + i)
			}
		}
	}

	function initTestCase() {
		tryVerify(function() { return Services.ready && Services.platform !== null }, 20000)
	}

	function cleanup() {
		// Make the list invalid, as before the first update check on Beta release.
		MockManager.setValue(listUid(), undefined)
	}

	// Before an update check lists the beta feeds, the regular beta is the only option.
	function test_noList() {
		const firmwareUpdate = createFirmwareUpdate()
		compareOptions(firmwareUpdate.betaFeedOptions, [
			{ display: firmwareUpdate._defaultBetaFeedText, value: "", secondaryText: "" }
		])
		verify(!firmwareUpdate.betaFeedsUnavailable)
	}

	// The list is empty when check-updates.sh cannot read the candidate feed from the update server.
	function test_emptyList() {
		const firmwareUpdate = createFirmwareUpdate()
		MockManager.setValue(listUid(), "")
		tryCompare(firmwareUpdate, "betaFeedsUnavailable", true)
		compare(firmwareUpdate.betaFeedOptions.length, 1)
	}

	// The regular beta, candidate, is the first option wherever it is in the list, and keeps its
	// translated name. A feed without a name shows its id.
	function test_list() {
		const firmwareUpdate = createFirmwareUpdate()
		MockManager.setValue(listUid(),
				"beta-xmas\tv3.81~1\tChristmas release\tWith presents\thttps://example.com/xmas\n"
				+ "candidate\tv3.80~10\tCandidate\tThe next release\thttps://example.com/candidate\n"
				+ "beta-noname\tv3.81~2\t\t\t")
		tryVerify(function() { return firmwareUpdate.betaFeedOptions.length === 3 })
		verify(!firmwareUpdate.betaFeedsUnavailable)
		compareOptions(firmwareUpdate.betaFeedOptions, [
			{ display: firmwareUpdate._defaultBetaFeedText, value: "", secondaryText: "v3.80~10",
				caption: "The next release", url: "https://example.com/candidate" },
			{ display: "Christmas release", value: "beta-xmas", secondaryText: "v3.81~1",
				caption: "With presents", url: "https://example.com/xmas" },
			{ display: "beta-noname", value: "beta-noname", secondaryText: "v3.81~2",
				caption: "", url: undefined },
		])
	}

	function test_link_data() {
		return [
			{ tag: "https", link: "https://example.com/feed?a=1&b=2", url: "https://example.com/feed?a=1&b=2" },
			{ tag: "http", link: "http://example.com", url: "http://example.com" },
			{ tag: "other scheme", link: "javascript:alert(1)", url: undefined },
			{ tag: "no scheme", link: "example.com", url: undefined },
			{ tag: "space", link: "https://example.com/a b", url: undefined },
			{ tag: "double quote", link: "https://example.com/\"", url: undefined },
			{ tag: "single quote", link: "https://example.com/'", url: undefined },
			{ tag: "backslash", link: "https://example.com/\\", url: undefined },
		]
	}

	// In a web browser, BackendConnection.openUrl() puts the link in a script, so only an http or
	// https link without whitespace, quotes or backslashes is kept.
	function test_link(data) {
		const firmwareUpdate = createFirmwareUpdate()
		MockManager.setValue(listUid(), "beta-test\tv3.81~1\tTest\t\t" + data.link)
		tryVerify(function() { return firmwareUpdate.betaFeedOptions.length === 2 })
		compare(firmwareUpdate.betaFeedOptions[1].url, data.url)
	}

	// The user can type in the name of a beta feed with or without "beta-", in upper or lower case.
	function test_betaFeedId_data() {
		return [
			{ tag: "without prefix", typedName: "xmas-2026", id: "beta-xmas-2026" },
			{ tag: "with prefix", typedName: "beta-xmas", id: "beta-xmas" },
			{ tag: "upper case and spaces", typedName: " Beta-XMAS ", id: "beta-xmas" },
			{ tag: "empty", typedName: "", id: "" },
			{ tag: "only the prefix", typedName: "beta-", id: "" },
			{ tag: "space inside", typedName: "x mas", id: "" },
			{ tag: "other character", typedName: "x/mas", id: "" },
		]
	}

	function test_betaFeedId(data) {
		compare(createFirmwareUpdate().betaFeedId(data.typedName), data.id)
	}
}
