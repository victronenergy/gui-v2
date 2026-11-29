/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListNavigation {
	id: root

	required property string activeBatteryName
	readonly property string customServiceDescription: {
		const idInfo = BackendConnection.portableIdInfo(centerService.value)
		if (idInfo.type !== "temperature") {
			return ""
		}
		const model = Services.environment.model
		// deviceForDeviceInstance() is not bindable, so depend on count to re-evaluate
		// when the device is added to (or removed from) the model. TODO fix with #3380.
		model.count
		const device = model.deviceForDeviceInstance(idInfo.instance)
		return device ? root._summaryText(device.name, device.deviceInstance) : ""
	}

	function _summaryText(deviceName, deviceInstance) {
		return deviceName ? `${deviceName} [${deviceInstance}]` : ""
	}

	//% "Centre details"
	text: qsTrId("settings_briefview_center_details")
	secondaryText: centerService.value ? customServiceDescription : root._hideTemperature

	//% "Temperature services"
	readonly property string _temperatureServices: qsTrId("settings_briefview_center_temperature_services")

	//% "Hide temperature"
	readonly property string _hideTemperature: qsTrId("settings_briefview_center_hide_temperature")

	onClicked: {
		const deviceModel = Services.environment.model
		let selectedIndex = centerService.value ? -1 : 0
		let deviceOptionModel = [{ display: root._hideTemperature, value: "", section: root._temperatureServices }]
		for (let i = 0; i < deviceModel.count; ++i) {
			const device = deviceModel.deviceAt(i)
			const portableServiceId = BackendConnection.serviceUidToPortableId(device.serviceUid, device.deviceInstance)
			deviceOptionModel.push({
				display: root._summaryText(device.name, device.deviceInstance),
				value: portableServiceId,
				section: root._temperatureServices
			})
			if (selectedIndex < 0 && portableServiceId === centerService.value) {
				selectedIndex = i+1 // allow for the prepended "Hide temperature" option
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
	}

	Component {
		id: deviceOptionsComponent

		RadioButtonListPage {
			header: SettingsFlow {
				width: parent?.width ?? 0
				SettingsListHeader {
					//% "Active battery monitor"
					text: qsTrId("settings_briefview_center_active_battery_monitor")
				}
				ListText {
					text: root.activeBatteryName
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
