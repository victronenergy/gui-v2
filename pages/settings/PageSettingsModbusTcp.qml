/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	readonly property string modbustcpServiceUid: BackendConnection.serviceUidForType("modbustcp")

	VeQuickItem {
		id: lastError
		uid: root.modbustcpServiceUid + "/LastError/Message"
	}

	VeQuickItem {
		id: timestamp
		uid: root.modbustcpServiceUid + "/LastError/Timestamp"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				id: enableModbusTcp

				readonly property bool checked: dataItem.value === 1
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Services/Modbus" }

				ListSwitch {
					//% "Enable Modbus TCP server"
					text: qsTrId("settings_modbus_enable_modbus_tcp")
					dataItem: listItemComponent.dataItem
					updateDataOnClick: false
					onClicked: {
						if (checked) {
							dataItem.setValue(0)
						} else {
							// Always start the server in read-only mode, so that write access must be
							// explicitly re-enabled each time.
							accessPermissions.dataItem.setValue(0)
							dataItem.setValue(1)
						}
					}
				}
			}

			ListItemComponent {
				id: accessPermissions

				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/ModbusServer/ReadWrite" }
				preferredVisible: enableModbusTcp.checked

				ListRadioButtonGroup {
					//% "Access permissions"
					text: qsTrId("settings_modbus_access_rights")
					dataItem: listItemComponent.dataItem
					optionModel: [
						//% "Read only"
						{ display: qsTrId("settings_modbus_access_readonly"), value: 0 },
						{
							//% "Write allowed"
							display: qsTrId("settings_modbus_access_readwrite"),
							//% "Only allow write access when the GX device is on a trusted network."
							caption: qsTrId("settings_modbus_write_access_warning"),
							value: 1
						},
					]
				}
			}

			ListItemComponent {
				preferredVisible: enableModbusTcp.checked

				ListNavigation {
					//% "Available services"
					text: qsTrId("settings_modbus_available_services")
					onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsModbusTcpServices.qml", { title: text })
				}
			}

			ListItemComponent {
				preferredVisible: enableModbusTcp.checked

				PrimaryListLabel {
					//% "No errors reported"
					text: lastError.valid ? lastError.value : qsTrId("settings_modbus_no_errors")
					horizontalAlignment: Text.AlignHCenter
				}
			}

			ListItemComponent {
				preferredVisible: enableModbusTcp.checked && lastError.valid

				ListText {
					//% "Time of last error"
					text: qsTrId("settings_modbus_time_of_last_error")
					secondaryText: timestamp.valid ? Qt.formatDateTime(new Date(timestamp.value * 1000), "yyyy-MM-dd hh:mm:ss") : ""
				}
			}

			ListItemComponent {
				preferredVisible: enableModbusTcp.checked && lastError.valid

				ListButton {
					text: CommonWords.clear_error_action
					secondaryText: CommonWords.clear_action
					onClicked: {
						lastError.setValue(undefined)
						timestamp.setValue(undefined)
					}
				}
			}
		}
	}
}
