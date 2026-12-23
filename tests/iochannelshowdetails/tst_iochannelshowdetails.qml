/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS
import QtTest

TestCase {
	id: root

	name: "IOChannelShowDetailsTest"

	readonly property string showUiUid: "mock/com.victronenergy.test.a/SwitchableOutput/1/Settings/ShowUIControl"
	readonly property string capabilitiesUid: "mock/com.victronenergy.test.a/SwitchableOutput/Capabilities"

	ListIOChannelShowDetails {
		id: showDetails
		capabilitiesUid: root.capabilitiesUid
		showUiUid: root.showUiUid
	}

	function test_calculatedShowUiControlValue_data() {
		return [
			// Toggling a platform switch on.
			{
				tag: "Off, turn on Local",
				currentValue: VenusOS.IOChannel_ShowUI_Off,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Local,
			},
			{
				tag: "Off, turn on Remote",
				currentValue: VenusOS.IOChannel_ShowUI_Off,
				platformBit: VenusOS.IOChannel_ShowUI_Remote,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Remote,
			},
			{
				tag: "Off, turn on Watch",
				currentValue: VenusOS.IOChannel_ShowUI_Off,
				platformBit: VenusOS.IOChannel_ShowUI_Watch,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Watch,
			},
			{
				tag: "Local, turn on Remote",
				currentValue: VenusOS.IOChannel_ShowUI_Local,
				platformBit: VenusOS.IOChannel_ShowUI_Remote,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Local | VenusOS.IOChannel_ShowUI_Remote,
			},
			{
				tag: "Remote, turn on Watch",
				currentValue: VenusOS.IOChannel_ShowUI_Remote,
				platformBit: VenusOS.IOChannel_ShowUI_Watch,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Remote | VenusOS.IOChannel_ShowUI_Watch,
			},
			{
				tag: "Local+Remote, turn on Watch -> Always",
				currentValue: VenusOS.IOChannel_ShowUI_Local | VenusOS.IOChannel_ShowUI_Remote,
				platformBit: VenusOS.IOChannel_ShowUI_Watch,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Always,
			},
			{
				tag: "Local+Watch, turn on Remote -> Always",
				currentValue: VenusOS.IOChannel_ShowUI_Local | VenusOS.IOChannel_ShowUI_Watch,
				platformBit: VenusOS.IOChannel_ShowUI_Remote,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Always,
			},
			{
				tag: "Remote+Watch, turn on Local -> Always",
				currentValue: VenusOS.IOChannel_ShowUI_Remote | VenusOS.IOChannel_ShowUI_Watch,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Always,
			},

			// Toggling a platform switch off.
			{
				tag: "Always, turn off Local",
				currentValue: VenusOS.IOChannel_ShowUI_Always,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Remote | VenusOS.IOChannel_ShowUI_Watch,
			},
			{
				tag: "Always, turn off Remote",
				currentValue: VenusOS.IOChannel_ShowUI_Always,
				platformBit: VenusOS.IOChannel_ShowUI_Remote,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Local | VenusOS.IOChannel_ShowUI_Watch,
			},
			{
				tag: "Always, turn off Watch",
				currentValue: VenusOS.IOChannel_ShowUI_Always,
				platformBit: VenusOS.IOChannel_ShowUI_Watch,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Local | VenusOS.IOChannel_ShowUI_Remote,
			},
			{
				tag: "AllPlatforms, turn off Local",
				currentValue: VenusOS.IOChannel_ShowUI_AllPlatforms,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Remote | VenusOS.IOChannel_ShowUI_Watch,
			},
			{
				tag: "Always+AllPlatforms, turn off Remote",
				currentValue: VenusOS.IOChannel_ShowUI_Always | VenusOS.IOChannel_ShowUI_AllPlatforms,
				platformBit: VenusOS.IOChannel_ShowUI_Remote,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Local | VenusOS.IOChannel_ShowUI_Watch,
			},
			{
				tag: "Local+Remote, turn off Local",
				currentValue: VenusOS.IOChannel_ShowUI_Local | VenusOS.IOChannel_ShowUI_Remote,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Remote,
			},
			{
				tag: "Remote+Watch, turn off Watch",
				currentValue: VenusOS.IOChannel_ShowUI_Remote | VenusOS.IOChannel_ShowUI_Watch,
				platformBit: VenusOS.IOChannel_ShowUI_Watch,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Remote,
			},
			{
				tag: "Local, turn off Local -> Off",
				currentValue: VenusOS.IOChannel_ShowUI_Local,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Off,
			},
			{
				tag: "Watch, turn off Watch -> Off",
				currentValue: VenusOS.IOChannel_ShowUI_Watch,
				platformBit: VenusOS.IOChannel_ShowUI_Watch,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Off,
			},
		]
	}

	function test_calculatedShowUiControlValue(data) {
		MockManager.setValue(root.capabilitiesUid, VenusOS.IOChannel_Capability_Watch)
		MockManager.setValue(root.showUiUid, data.currentValue)
		compare(showDetails.calculatedShowUiControlValue(data.platformBit, data.switchCurrentlyOn), data.expected)
	}

	// Services without the Watch capability (e.g. dbus-switch v0.11, which has no
	// /SwitchableOutput/Capabilities) reject any value that contains the Watch bit.
	function test_calculatedShowUiControlValue_withoutWatchCapability_data() {
		return [
			{
				tag: "No capabilities path, Always, turn off Local",
				capabilities: undefined,
				currentValue: VenusOS.IOChannel_ShowUI_Always,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Remote,
			},
			{
				tag: "No capabilities path, Always, turn off Remote",
				capabilities: undefined,
				currentValue: VenusOS.IOChannel_ShowUI_Always,
				platformBit: VenusOS.IOChannel_ShowUI_Remote,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Local,
			},
			{
				tag: "No capabilities path, Local, turn off Local -> Off",
				capabilities: undefined,
				currentValue: VenusOS.IOChannel_ShowUI_Local,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Off,
			},
			{
				tag: "No capabilities path, Off, turn on Local",
				capabilities: undefined,
				currentValue: VenusOS.IOChannel_ShowUI_Off,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Local,
			},
			{
				tag: "No capabilities path, Local, turn on Remote -> Always",
				capabilities: undefined,
				currentValue: VenusOS.IOChannel_ShowUI_Local,
				platformBit: VenusOS.IOChannel_ShowUI_Remote,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Always,
			},
			{
				tag: "No capabilities path, Remote, turn on Local -> Always",
				capabilities: undefined,
				currentValue: VenusOS.IOChannel_ShowUI_Remote,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Always,
			},
			{
				tag: "No capabilities path, Local+Watch, turn off Local -> Off",
				capabilities: undefined,
				currentValue: VenusOS.IOChannel_ShowUI_Local | VenusOS.IOChannel_ShowUI_Watch,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Off,
			},
			{
				tag: "No capabilities path, Watch, turn on Local",
				capabilities: undefined,
				currentValue: VenusOS.IOChannel_ShowUI_Watch,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Local,
			},
			{
				tag: "Capabilities=None, Always, turn off Local",
				capabilities: VenusOS.IOChannel_Capability_None,
				currentValue: VenusOS.IOChannel_ShowUI_Always,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Remote,
			},
			{
				tag: "Capabilities=None, Always, turn off Remote",
				capabilities: VenusOS.IOChannel_Capability_None,
				currentValue: VenusOS.IOChannel_ShowUI_Always,
				platformBit: VenusOS.IOChannel_ShowUI_Remote,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Local,
			},
			{
				tag: "Capabilities=None, Local, turn off Local -> Off",
				capabilities: VenusOS.IOChannel_Capability_None,
				currentValue: VenusOS.IOChannel_ShowUI_Local,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Off,
			},
			{
				tag: "Capabilities=None, Off, turn on Local",
				capabilities: VenusOS.IOChannel_Capability_None,
				currentValue: VenusOS.IOChannel_ShowUI_Off,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Local,
			},
			{
				tag: "Capabilities=None, Local, turn on Remote -> Always",
				capabilities: VenusOS.IOChannel_Capability_None,
				currentValue: VenusOS.IOChannel_ShowUI_Local,
				platformBit: VenusOS.IOChannel_ShowUI_Remote,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Always,
			},
			{
				tag: "Capabilities=None, Remote, turn on Local -> Always",
				capabilities: VenusOS.IOChannel_Capability_None,
				currentValue: VenusOS.IOChannel_ShowUI_Remote,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Always,
			},
			{
				tag: "Capabilities=None, Local+Watch, turn off Local -> Off",
				capabilities: VenusOS.IOChannel_Capability_None,
				currentValue: VenusOS.IOChannel_ShowUI_Local | VenusOS.IOChannel_ShowUI_Watch,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: true,
				expected: VenusOS.IOChannel_ShowUI_Off,
			},
			{
				tag: "Capabilities=None, Watch, turn on Local",
				capabilities: VenusOS.IOChannel_Capability_None,
				currentValue: VenusOS.IOChannel_ShowUI_Watch,
				platformBit: VenusOS.IOChannel_ShowUI_Local,
				switchCurrentlyOn: false,
				expected: VenusOS.IOChannel_ShowUI_Local,
			},
		]
	}

	function test_calculatedShowUiControlValue_withoutWatchCapability(data) {
		MockManager.setValue(root.capabilitiesUid, data.capabilities)
		MockManager.setValue(root.showUiUid, data.currentValue)
		compare(showDetails.calculatedShowUiControlValue(data.platformBit, data.switchCurrentlyOn), data.expected)
	}

	function test_offOnRoundTrip_data() {
		return [
			{ tag: "No capabilities path, Local", capabilities: undefined, platformBit: VenusOS.IOChannel_ShowUI_Local },
			{ tag: "No capabilities path, Remote", capabilities: undefined, platformBit: VenusOS.IOChannel_ShowUI_Remote },
			{ tag: "Watch capability, Local", capabilities: VenusOS.IOChannel_Capability_Watch, platformBit: VenusOS.IOChannel_ShowUI_Local },
			{ tag: "Watch capability, Remote", capabilities: VenusOS.IOChannel_Capability_Watch, platformBit: VenusOS.IOChannel_ShowUI_Remote },
			{ tag: "Watch capability, Watch", capabilities: VenusOS.IOChannel_Capability_Watch, platformBit: VenusOS.IOChannel_ShowUI_Watch },
		]
	}

	// Turning a platform off and on again restores Always.
	function test_offOnRoundTrip(data) {
		MockManager.setValue(root.capabilitiesUid, data.capabilities)
		MockManager.setValue(root.showUiUid, VenusOS.IOChannel_ShowUI_Always)
		MockManager.setValue(root.showUiUid, showDetails.calculatedShowUiControlValue(data.platformBit, true))
		verify(!(MockManager.value(root.showUiUid) & (VenusOS.IOChannel_ShowUI_Always | data.platformBit)))
		compare(showDetails.calculatedShowUiControlValue(data.platformBit, false), VenusOS.IOChannel_ShowUI_Always)
	}
}
