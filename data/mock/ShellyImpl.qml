/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Mimics dbus-shelly, which creates a separate service for each enabled Shelly device channel.

	For each com.victronenergy.shelly/Devices/<serial>/<channel>/Enabled=1 path, this creates a
	service that is then shown in the Devices list:
	- switch channel: com.victronenergy.switch.shelly_<serial>_<channel>
	- energy meter channel (em, em1, pm1): com.victronenergy.<role>.shelly_<serial>_<channel>, where
	  the role defaults to "acload". Writing a new /Role moves the meter to a service of that type.
	- input channel: com.victronenergy.digitalinput.shelly_<serial>_<channel>
	- light channel (rgbw, rgb, light): a switch service with an RGB+W colour dimmer, RGB colour
	  dimmer or brightness dimmer output

	A channel without a /Type is treated as a switch. The service is removed when the channel is
	disabled, or when the Shelly integration is disabled.
*/
Item {
	id: root

	readonly property string shellyServiceUid: BackendConnection.serviceUidForType("shelly")
	readonly property bool shellyEnabled: shellyServiceEnabled.value === 1

	// Device instances for each channel, keyed by the channel uid, so that a channel keeps its
	// device instance when it is disabled and enabled again. dbus-shelly uses <class>:50 as the
	// default ClassAndVrmInstance, so start from 50.
	property var _deviceInstances: ({})
	property int _nextDeviceInstance: 50

	function deviceInstanceForChannel(channelUid) {
		if (_deviceInstances[channelUid] === undefined) {
			_deviceInstances[channelUid] = _nextDeviceInstance++
		}
		return _deviceInstances[channelUid]
	}

	VeQuickItem {
		id: shellyServiceEnabled
		uid: Services.settings.serviceUid + "/Settings/Services/Shelly"
	}

	Instantiator {
		model: VeQItemSortTableModel {
			dynamicSortFilter: true
			filterFlags: VeQItemSortTableModel.FilterInvalid
			filterRole: VeQItemTableModel.UniqueIdRole
			filterRegExp: "/Devices/[^/]+/[0-9]+/Enabled$"
			model: VeQItemTableModel {
				uids: [ root.shellyServiceUid + "/Devices" ]
				flags: VeQItemTableModel.AddAllChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
			}
		}

		delegate: QtObject {
			id: channel

			// The uid of the /Enabled path, e.g. mock/com.victronenergy.shelly/Devices/E465B8B6F444/2/Enabled
			required property string uid

			readonly property var _uidParts: uid.split("/")
			readonly property string serial: _uidParts[_uidParts.length - 3]
			readonly property string channelId: _uidParts[_uidParts.length - 2]
			readonly property string channelUid: _uidParts.slice(0, -1).join("/")
			readonly property string deviceUid: _uidParts.slice(0, -2).join("/")

			readonly property bool shouldExist: canUpdate && root.shellyEnabled && enabledItem.value === 1
			readonly property string channelType: typeItem.value || "switch"
			readonly property bool isEnergyMeter: ["em", "em1", "pm1", "emdata", "em1data"].indexOf(channelType) >= 0
			readonly property bool isInput: channelType === "input"

			property bool canUpdate
			property string role: "acload"     // only used for energy meters
			property string serviceUid         // the uid of the created service, if any

			function refresh() {
				if (shouldExist && !serviceUid) {
					createService()
				} else if (!shouldExist && serviceUid) {
					removeService()
				}
			}

			function createService() {
				const serviceType = isEnergyMeter ? role
						: isInput ? "digitalinput"
						: "switch"
				const uid = "%1/com.victronenergy.%2.shelly_%3_%4"
						.arg(BackendConnection.uidPrefix()).arg(serviceType).arg(serial).arg(channelId)
				const channelName = channelNameItem.value || ""
				let values = {
					"/Connected": reachableItem.value === 0 ? 0 : 1,
					"/CustomName": channelName,
					"/DeviceInstance": root.deviceInstanceForChannel(channelUid),
					"/Mgmt/Connection": ipItem.value || "",
					"/Mgmt/ProcessName": "/opt/victronenergy/dbus-shelly/dbus_shelly.py",
					"/Mgmt/ProcessVersion": "2.21",
					"/Serial": serial,
				}

				if (isEnergyMeter) {
					Object.assign(values, {
						"/ProductId": 0xB034,
						"/ProductName": "Shelly EM",
						"/State": 0x100,
						"/Role": role,
						"/AllowedRoles": [ "acload", "pvinverter", "genset", "heatpump" ],
						"/Position": 0,
						"/PhaseSetting": 1,
						"/IsGenericEnergyMeter": 1,
						"/NrOfPhases": 1,
						"/Ac/Power": 120,
						"/Ac/Energy/Forward": 12.5,
						"/Ac/Energy/Reverse": 0,
						"/Ac/L1/Voltage": 230,
						"/Ac/L1/Current": 0.52,
						"/Ac/L1/Power": 120,
						"/Ac/L1/PowerFactor": 1,
						"/Ac/L1/Energy/Forward": 12.5,
						"/Ac/L1/Energy/Reverse": 0,
					})
					if (role === "pvinverter") {
						values["/StatusCode"] = 99
					}
				} else if (isInput) {
					Object.assign(values, {
						"/ProductId": 0xB0A0,
						"/ProductName": "Shelly input device",
						"/Type": VenusOS.DigitalInput_Type_SmokeAlarm,
						"/State": 8, // Ok
						"/Alarm": 0,
						"/Mute": 0,
						"/Settings/AlarmSetting": 1,
					})
				} else {
					const outputPath = "/SwitchableOutput/" + channelId
					values["/ProductId"] = 0xB075
					values["/ProductName"] = "Shelly Switch"
					values["/State"] = 0x100
					values["/SwitchableOutput/Capabilities"] = 0x01
					values[outputPath + "/Name"] = channelName || "Channel " + channelId
					values[outputPath + "/State"] = 0
					values[outputPath + "/Status"] = VenusOS.SwitchableOutput_Status_Off
					values[outputPath + "/Settings/CustomName"] = ""
					values[outputPath + "/Settings/Group"] = ""
					values[outputPath + "/Settings/ShowUIControl"] = 1
					// Light channels are colour or brightness dimmers; anything else is a toggle.
					// LightControls is [Hue, Saturation, Brightness, White, Color temperature].
					let outputType = VenusOS.SwitchableOutput_Type_Toggle
					if (channelType === "rgbw") {
						outputType = VenusOS.SwitchableOutput_Type_ColorDimmerRgbW
						values[outputPath + "/LightControls"] = [ 30, 100, 100, 50, 0 ]
					} else if (channelType === "rgb") {
						outputType = VenusOS.SwitchableOutput_Type_ColorDimmerRgb
						values[outputPath + "/LightControls"] = [ 30, 100, 100, 0, 0 ]
					} else if (channelType === "light") {
						outputType = VenusOS.SwitchableOutput_Type_Dimmable
						values[outputPath + "/Dimming"] = 100
					}
					values[outputPath + "/Settings/Type"] = outputType
					values[outputPath + "/Settings/ValidTypes"] = 1 << outputType
					values[outputPath + "/Settings/Function"] = VenusOS.SwitchableOutput_Function_Manual
					values[outputPath + "/Settings/ValidFunctions"] = 1 << VenusOS.SwitchableOutput_Function_Manual
				}

				for (const path in values) {
					MockManager.setValue(uid + path, values[path])
				}
				serviceUid = uid
			}

			function recreateService() {
				removeService()
				refresh()
			}

			function removeService() {
				if (serviceUid) {
					MockManager.removeValue(serviceUid)
					serviceUid = ""
				}
			}

			onShouldExistChanged: Qt.callLater(channel.refresh)

			// If the channel type changes, recreate the service with the correct type.
			onChannelTypeChanged: {
				if (serviceUid) {
					Qt.callLater(channel.recreateService)
				}
			}

			// dbus-shelly moves an energy meter to a service of the new type when its role changes.
			readonly property VeQuickItem _roleItem: VeQuickItem {
				uid: channel.serviceUid && channel.isEnergyMeter ? channel.serviceUid + "/Role" : ""
				onValueChanged: {
					if (valid && typeof value === "string" && value.length > 0 && value !== channel.role) {
						channel.role = value
						Qt.callLater(channel.recreateService)
					}
				}
			}

			readonly property VeQuickItem _reachableItem: VeQuickItem {
				id: reachableItem
				uid: channel.deviceUid + "/Reachable"
				onValueChanged: {
					if (channel.serviceUid) {
						MockManager.setValue(channel.serviceUid + "/Connected", value === 0 ? 0 : 1)
					}
				}
			}

			readonly property VeQuickItem _enabledItem: VeQuickItem {
				id: enabledItem
				uid: channel.uid
			}
			readonly property VeQuickItem _typeItem: VeQuickItem {
				id: typeItem
				uid: channel.channelUid + "/Type"
			}
			readonly property VeQuickItem _channelNameItem: VeQuickItem {
				id: channelNameItem
				uid: channel.channelUid + "/Name"
			}
			readonly property VeQuickItem _ipItem: VeQuickItem {
				id: ipItem
				uid: channel.deviceUid + "/Ip"
			}
			readonly property VeQuickItem _macItem: VeQuickItem {
				id: macItem
				uid: channel.deviceUid + "/Mac"
			}
			readonly property VeQuickItem _modelItem: VeQuickItem {
				id: modelItem
				uid: channel.deviceUid + "/Model"
			}
		}

		onObjectAdded: (index, channel) => {
			channel.canUpdate = true
			Qt.callLater(channel.refresh)
		}
		onObjectRemoved: (index, channel) => {
			if (channel) {
				channel.canUpdate = false
				channel.removeService()
			}
		}
	}
}
