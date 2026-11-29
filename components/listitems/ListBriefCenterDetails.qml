/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListNavigation {
	id: root

	required property string activeBatteryName
	property string customServiceDescription

	function _summaryText(deviceName, deviceInstance) {
		return deviceName ? `${deviceName} [${deviceInstance}]` : ""
	}

	//% "Centre details"
	text: qsTrId("settings_briefview_center_details")
	secondaryText: centerService.value ? customServiceDescription : root._hideTemperature

	//% "Hide temperature"
	readonly property string _hideTemperature: qsTrId("settings_briefview_center_hide_temperature")

	onClicked: {
		const deviceModel = Services.environment.model
		let selectedIndex = centerService.value ? -1 : 0
		//% "Temperature services"
		let deviceOptionModel = [{ display: root._hideTemperature, value: "", section: qsTrId("settings_briefview_center_temperature_services") }]
		for (let i = 0; i < deviceModel.count; ++i) {
			const device = deviceModel.deviceAt(i)
			const portableServiceId = BackendConnection.serviceUidToPortableId(device.serviceUid, device.deviceInstance)
			deviceOptionModel.push({
				display: root._summaryText(device.name, device.deviceInstance),
				value: portableServiceId,
				section: qsTrId("settings_briefview_center_temperature_services")
			})
			if (selectedIndex < 0 && portableServiceId === centerService.value) {
				selectedIndex = i+1 // allow for the prepended "Hide temperature" options
			}
		}
		Global.pageManager.pushPage(deviceOptionsComponent, {
			title: text,
			optionModel: deviceOptionModel,
			currentIndex: selectedIndex,
		})
	}

	VeQuickItem {
		id: centerService
		uid: Services.settings.serviceUid + "/Settings/Gui2/BriefView/CenterService"
		onValueChanged: {
			const idInfo = BackendConnection.portableIdInfo(value)
			if (idInfo.type === "temperature") {
				const device = Services.environment.model.deviceForDeviceInstance(idInfo.instance)
				if (device) {
					root.customServiceDescription = root._summaryText(device?.name, device?.deviceInstance)
				}
			} else {
				root.customServiceDescription = ""
			}
		}
	}

	Component {
		id: deviceOptionsComponent

		RadioButtonListPage {
			header: SettingsFlow {
				width: parent.width
				SettingsListHeader {
					//% "Active battery monitor"
					text: qsTrId("settings_briefview_center_active_battery_monitor")
				}
				ListTextStatus {
					text: activeBatteryName
				}
			}

			optionView.section.property: "section"
			optionView.section.delegate: SettingsListHeader {
				required property string section
				text: section
			}

			showAccessLevel: root.showAccessLevel
			writeAccessLevel: root.writeAccessLevel

			onOptionClicked: (index, serviceId) => {
				centerService.setValue(serviceId)
			}
		}
	}
}
