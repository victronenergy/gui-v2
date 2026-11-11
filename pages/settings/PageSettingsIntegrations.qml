/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	VeQuickItem {
		id: hasBluetoothSupport
		uid: Services.platform.serviceUid + "/Network/HasBluetoothSupport"
	}

	VeQItemTableModel {
		id: analogModel
		uids: [ BackendConnection.serviceUidForType("adc") + "/Devices" ]
		flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
	}

	VeQItemSortTableModel {
		id: digitalModel
		sortColumn: digitalModelDevices.sortValueColumn
		dynamicSortFilter: true
		filterFlags: VeQItemSortTableModel.FilterInvalid

		model: VeQItemChildModel {
			id: digitalModelDevices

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

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				SettingsListHeader {
					//% "Device integrations"
					text: qsTrId("pagesettingsintegrations_device_integrations")
				}
			}

			ListItemComponent {
				ListNavigation {
					//% "PV inverters"
					text: qsTrId("pagesettingsintegrations_pv_inverters")
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsFronius.qml", {"title": text})
				}
			}

			ListItemComponent {
				ListNavigation {
					//% "Energy meters via RS485"
					text: qsTrId("pagesettingsintegrations_energy_meters")
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsCGwacsOverview.qml", {"title": text})
				}
			}

			ListItemComponent {
				ListNavigation {
					//% "Modbus devices"
					text: qsTrId("pagesettingsintegrations_modbus_devices")
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsModbus.qml", {"title": text})
				}
			}

			ListItemComponent {
				ListNavigation {
					//% "MQTT devices"
					text: qsTrId("pagesettingsintegrations_mqtt_devices")
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsMqttDevices.qml", {"title": text})
				}
			}

			ListItemComponent {
				ListNavigation {
					//% "Shelly devices"
					text: qsTrId("pagesettingsintegrations_shelly_devices")
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsShelly.qml", {"title": text})
				}
			}

			ListItemComponent {
				ListNavigation {
					//% "EEBUS devices"
					text: qsTrId("pagesettingsintegrations_eebus_devices")
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsEebus.qml", {"title": text})
				}
			}

			ListItemComponent {
				preferredVisible: !!hasBluetoothSupport.value

				ListNavigation {
					//% "Bluetooth sensors"
					text: qsTrId("pagesettingsintegrations_bluetooth_sensors")
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsBleSensors.qml", {"title": text})
				}
			}

			ListItemComponent {
				preferredVisible: tankSensorsItem.preferredVisible
						|| relaysItem.preferredVisible
						|| digitalIoItem.preferredVisible

				SettingsListHeader {
					//% "Physical I/O"
					text: qsTrId("pagesettingsintegrations_physical_io")
				}
			}

			ListItemComponent {
				id: tankSensorsItem
				preferredVisible: analogModel.rowCount > 0

				ListNavigation {
					//% "Tank and temperature sensors"
					text: qsTrId("pagesettingsintegrations_tank_and_temperature_sensors")
					onClicked: Global.pageManager.pushPage(analogInputsComponent, {"title": text})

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
			}

			ListItemComponent {
				id: relaysItem

				dataItem: VeQuickItem { uid: Services.system.serviceUid + "/SwitchableOutput/0/Name" }
				preferredVisible: dataItem.valid

				ListNavigation {
					//% "Relays"
					text: qsTrId("pagesettingsintegrations_relays")
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsRelay.qml", {"title": text})
				}
			}

			ListItemComponent {
				id: digitalIoItem

				preferredVisible: digitalModel.rowCount > 0

				ListNavigation {
					//% "Digital I/O"
					text: qsTrId("pagesettingsintegrations_digital_io")
					onClicked: Global.pageManager.pushPage(digitalInputsComponent, {"title": text})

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
			}

			ListItemComponent {
				SettingsListHeader {
					//% "Server applications"
					text: qsTrId("pagesettingsintegrations_server_applications")
				}
			}

			ListItemComponent {
				ListMqttAccessSwitch { }
			}

			ListItemComponent {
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
			}

			ListItemComponent {
				id: osLargeFeatures

				readonly property bool largeEnabled: signalk.preferredVisible || nodeRed.preferredVisible

				SettingsListHeader {
					text: osLargeFeatures.largeEnabled
						//% "Venus OS Large features"
						? qsTrId("pagesettingsintegrations_venus_os_large_features")
						: Services.platform.isContainer
							//% "Pull the large container image to use Node-RED or Signal K"
							? qsTrId("pagesettingsintegrations_container_enable_large_features")
							//% "Enable the Venus OS Large firmware to use Node-RED or Signal-K"
							: qsTrId("pagesettingsintegrations_venus_os_enable_large_features")
				}
			}

			ListItemComponent {
				id: signalk

				dataItem: VeQuickItem { uid: Services.platform.serviceUid + "/Services/SignalK/Enabled" }
				preferredVisible: signalk.dataItem.valid

				ListNavigation {
					//% "Signal K"
					text: qsTrId("settings_large_signal_k")
					secondaryText: signalk.dataItem.valid && signalk.dataItem.value ? CommonWords.enabled : CommonWords.disabled
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsSignalK.qml", {"title": text })
				}
			}

			ListItemComponent {
				id: nodeRed

				dataItem: VeQuickItem { uid: Services.platform.serviceUid + "/Services/NodeRed/Mode" }
				preferredVisible: dataItem.valid

				ListNavigation {
					//% "Node-RED"
					text: qsTrId("settings_large_node_red")
					secondaryText: {
						if (nodeRed.dataItem.value === VenusOS.NodeRed_Mode_Disabled) {
							return CommonWords.disabled
						} else if (nodeRed.dataItem.value === VenusOS.NodeRed_Mode_EnabledWithSafeMode) {
							return qsTrId("settings_large_enabled_safe_mode")
						} else if (nodeRed.dataItem.value === VenusOS.NodeRed_Mode_Enabled) {
							return CommonWords.enabled
						} else if (nodeRed.dataItem.value === VenusOS.NodeRed_Mode_EnabledWithSafeMode) {
							//% "Enabled (safe mode)"
							return qsTrId("settings_large_enabled_safe_mode")
						} else {
							return ""
						}
					}
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsNodeRed.qml", {"title": text })
				}
			}

			ListItemComponent {
				preferredVisible: osLargeFeatures.largeEnabled

				ListLink {
					//% "Venus OS Large documentation"
					text: qsTrId("settings_venusos_large_documentation")
					url: "https://ve3.nl/vol"
				}
			}

			ListItemComponent {
				preferredVisible: osLargeFeatures.largeEnabled

				ListLink {
					//% "Victron Community"
					text: qsTrId("settings_large_victron_community")
					url: "https://community.victronenergy.com"
				}
			}

			ListItemComponent {
				id: appsSection

				// Only while venus-app-manager is running.
				dataItem: VeQuickItem { uid: BackendConnection.serviceUidForType("appmanager") + "/Mgmt/ProcessName" }
				preferredVisible: dataItem.valid

				SettingsColumn {
					width: parent ? parent.width : 0

					SettingsListHeader {
						id: appsHeader

						//% "Apps"
						text: qsTrId("pagesettingsintegrations_apps")
					}

					ListNavigation {
						id: manageApps

						// The apps in use, other than branding, which is never listed as an app.
						property int enabledCount: 0

						function recount() {
							let enabled = 0
							for (let i = 0; i < appInstantiator.count; ++i) {
								const app = appInstantiator.objectAt(i)
								if (app && app.enabled) {
									++enabled
								}
							}
							enabledCount = enabled
						}

						//% "Manage apps"
						text: qsTrId("pagesettingsintegrations_manage_apps")
						//: %1 = the number of apps that are enabled
						//% "%1 enabled"
						secondaryText: qsTrId("pagesettingsintegrations_apps_enabled").arg(enabledCount)
						onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsGxApps.qml", {
							"title": appsHeader.text
						})

						Instantiator {
							id: appInstantiator

							model: VeQItemTableModel {
								uids: [ BackendConnection.serviceUidForType("appmanager") + "/GxApps" ]
								flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
							}
							delegate: QtObject {
								id: app

								required property string uid
								readonly property VeQuickItem enableItem: VeQuickItem { uid: app.uid + "/Enable" }
								readonly property VeQuickItem componentsItem: VeQuickItem { uid: app.uid + "/Components" }
								readonly property bool enabled: app.enableItem.value === 1
										&& !((app.componentsItem.value ?? 0) & VenusOS.GxApp_Component_Branding)
								onEnabledChanged: Qt.callLater(manageApps.recount)
							}
							onObjectAdded: Qt.callLater(manageApps.recount)
							onObjectRemoved: Qt.callLater(manageApps.recount)
						}
					}
				}
			}

			ListItemComponent {
				// With venus-app-manager, each app's plugins are reached from its page in Apps.
				preferredVisible: GuiPluginLoader.plugins.length > 0 && !appsSection.preferredVisible

				SettingsColumn {
					width: parent ? parent.width : 0

					SettingsListHeader {
						id: guiPluginsHeader

						//% "UI plugins"
						text: qsTrId("pagesettingsintegrations_ui_plugins")
						preferredVisible: GuiPluginLoader.plugins.length > 0
					}

					Repeater {
						model: GuiPluginModel { id: pluginModel }
						delegate: ListNavigation {
							id: switchNavigationItem

							required property string pluginTitle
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

							text: qsTrId(switchNavigationItem.pluginTitle)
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
}
