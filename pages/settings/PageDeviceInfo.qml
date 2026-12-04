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
				ListText {
					//% "Connection"
					text: qsTrId("settings_deviceinfo_connection")
					dataItem.uid: root.serviceUid + "/Mgmt/Connection"
					dataItem.invalidate: false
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
				ListText {
					//% "Product ID"
					text: qsTrId("settings_deviceinfo_product_id")
					secondaryText: Utils.toHexFormat(dataItem.value)
					dataItem.uid: root.serviceUid + "/ProductId"
					dataItem.invalidate: false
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
