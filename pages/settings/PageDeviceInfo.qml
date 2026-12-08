/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	// The uid of the service that provides the device information.
	required property string serviceUid

	// Additional settings to be loaded.
	property Component extraDeviceInfo

	title: CommonWords.device_info_title

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListNavigation {
					//% "Connection"
					text: qsTrId("settings_deviceinfo_connection")
					secondaryText: connection.value ?? ""
					iconSource: "qrc:/images/icon_open_link_32.svg"
					// Link is clickable on local Wasm only, not on VRM.
					interactive: Qt.platform.os === "wasm" && !BackendConnection.vrm
							&& ProductInfo.isShellyProduct(productId.dataItem.value)
							&& Utils.validIpV4(secondaryText) // IPv6 not supported

					VeQuickItem {
						id: connection
						uid: root.serviceUid + "/Mgmt/Connection"
						invalidate: false
					}

					onClicked: {
						BackendConnection.openUrl("http://" + secondaryText)
					}
				}
			}

			ListItemComponent {
				ListText {
					//% "Product"
					text: qsTrId("settings_deviceinfo_product")
					dataItem.uid: root.serviceUid + "/ProductName"
					dataItem.invalidate: false
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem {
					uid: root.serviceUid + "/CustomName"
					invalidate: false
				}
				preferredVisible: dataItem.valid

				ListTextField {
					//% "Name"
					text: qsTrId("settings_deviceinfo_name")
					dataItem: listItemComponent.dataItem
					maximumLength: 32
					placeholderText: CommonWords.custom_name
					writeAccessLevel: VenusOS.User_AccessType_User
				}
			}

			ListItemComponent {
				id: productId
				dataItem: VeQuickItem {
					uid: root.serviceUid + "/ProductId"
					invalidate: false
				}

				ListText {
					//% "Product ID"
					text: qsTrId("settings_deviceinfo_product_id")
					secondaryText: Utils.toHexFormat(dataItem.value)
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem {
					uid: root.serviceUid + "/FirmwareVersion"
					invalidate: false
				}
				preferredVisible: dataItem.valid

				ListFirmwareVersion {
					bindPrefix: root.serviceUid
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem {
					uid: root.serviceUid + "/HardwareVersion"
					invalidate: false
				}
				preferredVisible: dataItem.valid

				ListText {
					//% "Hardware version"
					text: qsTrId("settings_deviceinfo_hardware_version")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.vrm_instance
					dataItem.uid: root.serviceUid + "/DeviceInstance"
					dataItem.invalidate: false
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem {
					uid: root.serviceUid + "/Serial"
					invalidate: false
				}
				preferredVisible: dataItem.valid

				ListText {
					text: CommonWords.serial_number
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem {
					uid: root.serviceUid + "/DeviceName"
					invalidate: false
				}
				preferredVisible: dataItem.valid

				ListText {
					//% "Device name"
					text: qsTrId("settings_deviceinfo_device_name")
					dataItem: listItemComponent.dataItem
				}
			}
		}

		footer: root.extraDeviceInfo
	}
}
