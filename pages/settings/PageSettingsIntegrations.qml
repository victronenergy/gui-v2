/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	readonly property bool largeImageSupported: Services.platform.isContainer || largeImageSupport.value === 1
	readonly property string largeFeatureText: Services.platform.isContainer
		//% "Requires the large container image"
		? qsTrId("pagesettingsintegrations_container_requires_large_features")
		//% "Requires the Venus OS Large firmware"
		: qsTrId("pagesettingsintegrations_venus_os_requires_large_features")

	VeQuickItem {
		id: largeImageSupport
		uid: Services.platform.serviceUid + "/Firmware/LargeImageSupport"
	}

	GradientListView {
		id: settingsListView

		model: VisibleItemModel {
			SettingsListHeader {
				//% "Device integrations"
				text: qsTrId("pagesettingsintegrations_device_integrations")
			}

			ListNavigation {
				//% "PV inverters"
				text: qsTrId("pagesettingsintegrations_pv_inverters")
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsFronius.qml", {"title": text})
			}

			ListNavigation {
				//% "Energy meters via RS485"
				text: qsTrId("pagesettingsintegrations_energy_meters")
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsCGwacsOverview.qml", {"title": text})
			}

			ListNavigation {
				//% "Modbus devices"
				text: qsTrId("pagesettingsintegrations_modbus_devices")
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsModbus.qml", {"title": text})
			}

			ListNavigation {
				//% "MQTT devices"
				text: qsTrId("pagesettingsintegrations_mqtt_devices")
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsMqttDevices.qml", {"title": text})
			}

			ListNavigation {
				//% "Shelly devices"
				text: qsTrId("pagesettingsintegrations_shelly_devices")
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsShelly.qml", {"title": text})
			}

			ListNavigation {
				//% "EEBUS devices"
				text: qsTrId("pagesettingsintegrations_eebus_devices")
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsEebus.qml", {"title": text})
			}

			ListNavigation {
				//% "Bluetooth sensors"
				text: qsTrId("pagesettingsintegrations_bluetooth_sensors")
				preferredVisible: !!hasBluetoothSupport.value
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsBleSensors.qml", {"title": text})

				VeQuickItem {
					id: hasBluetoothSupport
					uid: Services.platform.serviceUid + "/Network/HasBluetoothSupport"
				}
			}

			SettingsListHeader {
				//% "Physical I/O"
				text: qsTrId("pagesettingsintegrations_physical_io")
				preferredVisible: tankSensorsItem.preferredVisible
					|| relaysItem.preferredVisible
					|| digitalIoItem.preferredVisible
			}

			ListNavigation {
				id: tankSensorsItem

				//% "Tank and temperature sensors"
				text: qsTrId("pagesettingsintegrations_tank_and_temperature_sensors")
				preferredVisible: analogModel.rowCount > 0
				onClicked: Global.pageManager.pushPage(analogInputsComponent, {"title": text})

				VeQItemTableModel {
					id: analogModel
					uids: [ BackendConnection.serviceUidForType("adc") + "/Devices" ]
					flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
				}

				Component {
					id: analogInputsComponent

					Page {
						GradientListView {
							model: analogModel
							delegate: ListSwitch {
								text: switchLabel.value || ""
								dataItem.uid: model.uid + "/Function"

								VeQuickItem {
									id: switchLabel
									uid: model.uid + "/Label"
								}
							}
						}
					}
				}
			}

			ListNavigation {
				id: relaysItem

				//% "Relays"
				text: qsTrId("pagesettingsintegrations_relays")
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsRelay.qml", {"title": text})
				preferredVisible: relay0.valid

				VeQuickItem {
					id: relay0
					uid: Services.system.serviceUid + "/SwitchableOutput/0/Name"
				}
			}

			ListNavigation {
				id: digitalIoItem

				//% "Digital I/O"
				text: qsTrId("pagesettingsintegrations_digital_io")
				preferredVisible: digitalModel.rowCount > 0
				onClicked: Global.pageManager.pushPage(digitalInputsComponent, {"title": text})

				VeQItemSortTableModel {
					id: digitalModel
					sortColumn: childValues.sortValueColumn
					dynamicSortFilter: true
					filterFlags: VeQItemSortTableModel.FilterInvalid

					model: VeQItemChildModel {
						id: childValues

						model: VeQItemTableModel {
							uids: [ BackendConnection.serviceUidForType("digitalinputs") + "/Devices" ]
							flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
						}
						childId: "Label"
						sortDelegate: VeQItemSortDelegate {
							VeQuickItem {
								id: labelItem
								uid: buddy.uid + "/Label"
							}
							sortValue: labelItem.value || ""
						}
					}
				}

				Component {
					id: digitalInputsComponent

					Page {
						readonly property var delegateOptionModel: [
							VenusOS.DigitalInput_Type_Disabled,
							VenusOS.DigitalInput_Type_PulseMeter,
							VenusOS.DigitalInput_Type_DoorAlarm,
							VenusOS.DigitalInput_Type_BilgePump,
							VenusOS.DigitalInput_Type_BilgeAlarm,
							VenusOS.DigitalInput_Type_BurglarAlarm,
							VenusOS.DigitalInput_Type_SmokeAlarm,
							VenusOS.DigitalInput_Type_FireAlarm,
							VenusOS.DigitalInput_Type_CO2Alarm,
							VenusOS.DigitalInput_Type_SurgeProtectionAlarm,
							VenusOS.DigitalInput_Type_Generator,
							VenusOS.DigitalInput_Type_TouchInputControl
						].map(function(v) { return { value: v, display: VenusOS.digitalInput_typeToText(v)} } )

						GradientListView {
							model: digitalModel
							delegate: ListRadioButtonGroup {
								required property VeQItem item

								text: item.value || ""
								dataItem.uid: item.itemParent().uid + "/Type"
								optionModel: delegateOptionModel
							}
						}
					}
				}
			}

			SettingsListHeader {
				//% "Server applications"
				text: qsTrId("pagesettingsintegrations_server_applications")
			}

			ListMqttAccessSwitch { }

			ListNavigation {
				//% "Modbus TCP server"
				text: qsTrId("pagesettingsintegrations_modbus_tcp_server")
				secondaryText: modbusServerEnabled.value ? CommonWords.enabled : CommonWords.disabled
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsModbusTcp.qml", {"title": text}) // TODO - is this correct?

				VeQuickItem {
					id: modbusServerEnabled

					uid: Services.settings.serviceUid + "/Settings/Services/Modbus"
				}
			}

			SettingsListHeader {
				id: osLargeFeatures
				//% "Venus OS Large features"
				text: qsTrId("pagesettingsintegrations_venus_os_large_features")
				preferredVisible: largeImageSupported || signalk.visible || nodeRed.visible
			}

			ListNavigation {
				id: signalk

				//% "Signal K"
				text: qsTrId("settings_large_signal_k")
				secondaryText: signalkItem.valid && signalkItem.value ? CommonWords.enabled : CommonWords.disabled
				preferredVisible: signalkItem.valid
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsSignalK.qml", {"title": text })

				VeQuickItem {
					id: signalkItem
					uid: Services.platform.serviceUid + "/Services/SignalK/Enabled"
				}
			}

			ListText {
				//% "Signal K"
				text: qsTrId("settings_large_signal_k")
				secondaryText: largeFeatureText
				preferredVisible: !signalk.visible && largeImageSupported
			}

			ListNavigation {
				id: nodeRed

				//% "Node-RED"
				text: qsTrId("settings_large_node_red")
				secondaryText: {
					if (nodeRedModeItem.value === VenusOS.NodeRed_Mode_Disabled) {
						return CommonWords.disabled
					} else if (nodeRedModeItem.value === VenusOS.NodeRed_Mode_EnabledWithSafeMode) {
						return qsTrId("settings_large_enabled_safe_mode")
					} else if (nodeRedModeItem.value === VenusOS.NodeRed_Mode_Enabled) {
						return CommonWords.enabled
					} else if (nodeRedModeItem.value === VenusOS.NodeRed_Mode_EnabledWithSafeMode) {
						//% "Enabled (safe mode)"
						return qsTrId("settings_large_enabled_safe_mode")
					} else {
						return ""
					}
				}
				preferredVisible: nodeRedModeItem.valid
				onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsNodeRed.qml", {"title": text })

				VeQuickItem {
					id: nodeRedModeItem
					uid: Services.platform.serviceUid + "/Services/NodeRed/Mode"
				}
			}

			ListText {
				//% "Node-RED"
				text: qsTrId("settings_large_node_red")
				secondaryText: largeFeatureText
				preferredVisible: !nodeRed.visible && largeImageSupported
			}

			ListLink {
				//% "Venus OS Large documentation"
				text: qsTrId("settings_venusos_large_documentation")
				url: "https://ve3.nl/vol"
				preferredVisible: largeImageSupported
			}

			ListLink {
				//% "Victron Community"
				text: qsTrId("settings_large_victron_community")
				url: "https://community.victronenergy.com"
				preferredVisible: largeImageSupported
			}

			SettingsListHeader {
				id: guiPluginsHeader

				//% "UI plugins"
				text: qsTrId("pagesettingsintegrations_ui_plugins")
				preferredVisible: GuiPluginLoader.plugins.length > 0
			}

			SettingsColumn {
				width: parent ? parent.width : 0
				preferredVisible: guiPluginsHeader.preferredVisible
				Repeater {
					model: GuiPluginModel { id: pluginModel }
					delegate: ListNavigation {
						id: switchNavigationItem

						required property string name
						required property color color
						required property var integrations
						readonly property var pluginSettingsPageIntegration: {
							if (integrations !== null && integrations.length > 0) {
								for (let i = 0; i < integrations.length; ++i) {
									if (integrations[i].type === GuiPluginLoader.PluginSettingsPage) {
										return integrations[i]
									}
								}
							}
							return null
						}
						readonly property bool hasDeviceListIntegration: {
							if (integrations !== null && integrations.length > 0) {
								for (let i = 0; i < integrations.length; ++i) {
									if (integrations[i].type === GuiPluginLoader.DeviceListSettingsPage) {
										return true
									}
								}
							}
							return false
						}

						text: switchNavigationItem.name
						secondaryText: hasDeviceListIntegration
							   //% "Integrates with the device list"
							? qsTrId("pagesettingsintegrations_uiplugin_integrates_with_devicelist")
							: ""
						indicatorColor: switchNavigationItem.color
						interactive: switchNavigationItem.pluginSettingsPageIntegration !== null

						onClicked: {
							const url = switchNavigationItem.pluginSettingsPageIntegration?.url ?? ""
							if (url) {
								// The list item text is the default title. The page's own title
								// replaces it when that title is not empty. Do not pass title in
								// the page properties: that replaces the page's title binding.
								Global.pageManager.pushPluginPage(url, undefined, text)
							}
						}
					}
				}
			}
		}
	}
}
