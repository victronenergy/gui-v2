/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

// The apps that com.victronenergy.extensionmanager has installed, A to Z, and adding an app: Upload in a
// browser, Show QR code on the GX display, where there is no file picker.
Page {
	id: root

	readonly property string appManagerUid: BackendConnection.serviceUidForType("extensionmanager")
	// Without storage for GX Apps, none of the page can be used, so it only says why.
	readonly property bool storageUnavailable: FileExchange.isStorageReason(installAction.unavailableReason)
	// The apps listed: those under /GxApps. The partner pack, under /GxPartnerPack, isn't listed.
	readonly property int listedAppCount: appRepeater.count
	// Only one partner pack can be installed, so once it is, the file picker offers only apps.
	readonly property bool partnerPackInstalled: partnerPacks.rowCount > 0

	// The app just added, whose page is opened once the app manager publishes it.
	property string _openWhenListed

	function _openListed() {
		for (let i = 0; i < appRepeater.count; ++i) {
			const delegate = appRepeater.itemAt(i)
			if (delegate && root._openWhenListed && delegate.text === root._openWhenListed) {
				root._openWhenListed = ""
				openTimer.stop()
				delegate.open()
				return
			}
		}
	}

	FileExchangeAction {
		id: installAction

		actionId: "app-install"
		page: root
		fileAccept: root.partnerPackInstalled ? ".gx-app" : ".gx-app,.gx-partner-pack"
		//% "Add app"
		title: qsTrId("settings_gxapps_add_title")
		//% "Scan to add an app. Your phone must be on the same network as this GX."
		scanInstruction: qsTrId("settings_gxapps_scan_instruction")
		//% "Receiving app..."
		receivingText: qsTrId("settings_gxapps_receiving")
		//% "Checking app..."
		validatingText: qsTrId("settings_gxapps_validating")
		//% "Add to this GX"
		confirmText: qsTrId("settings_gxapps_add_confirm_text")
		//% "Add"
		confirmButtonText: qsTrId("settings_gxapps_add_button")
		//% "Adding app..."
		processingText: qsTrId("settings_gxapps_adding")
		//: %1 = the app's name
		//% "%1 added. It is turned off."
		completedText: qsTrId("settings_gxapps_added")
		//% "Cannot add this app"
		failedTitle: qsTrId("settings_gxapps_add_failed")

		// A partner pack isn't listed, so only an app's page is opened.
		onCompleted: function(name) {
			root._openWhenListed = name
			openTimer.restart()
			root._openListed()
		}
	}

	// Stops waiting for the added app to be published.
	Timer {
		id: openTimer
		interval: 5000
		onTriggered: root._openWhenListed = ""
	}

	// Each app's /AppName, sorted A to Z.
	VeQItemSortTableModel {
		id: appTitles

		model: VeQItemChildModel {
			model: VeQItemSortTableModel {
				model: VeQItemTableModel {
					uids: [ root.appManagerUid + "/GxApps" ]
					flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
				}
				dynamicSortFilter: true
				filterFlags: VeQItemSortTableModel.FilterOffline
			}
			childId: "AppName"
		}
		dynamicSortFilter: true
		filterFlags: VeQItemSortTableModel.FilterInvalid
	}

	// The partner pack installed, if any: /GxPartnerPack has one item at most.
	VeQItemSortTableModel {
		id: partnerPacks

		model: VeQItemChildModel {
			model: VeQItemSortTableModel {
				model: VeQItemTableModel {
					uids: [ root.appManagerUid + "/GxPartnerPack" ]
					flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
				}
				dynamicSortFilter: true
				filterFlags: VeQItemSortTableModel.FilterOffline
			}
			childId: "AppName"
		}
		dynamicSortFilter: true
		filterFlags: VeQItemSortTableModel.FilterInvalid
	}

	EmptyPageItem {
		anchors {
			left: parent.left
			right: parent.right
			leftMargin: Theme.geometry_page_content_horizontalMargin
			rightMargin: Theme.geometry_page_content_horizontalMargin
			verticalCenter: parent.verticalCenter
		}
		visible: root.storageUnavailable
		primaryText: installAction.unavailableText
		//% "Apps, and everything kept with them, can't be used until the storage is back."
		secondaryText: qsTrId("settings_gxapps_storage_unavailable")
	}

	// Add app stays on top; the page says what apps are.
	EmptyPageItem {
		anchors {
			left: parent.left
			right: parent.right
			leftMargin: Theme.geometry_page_content_horizontalMargin
			rightMargin: Theme.geometry_page_content_horizontalMargin
			verticalCenter: parent.verticalCenter
		}
		visible: !root.storageUnavailable && root.listedAppCount === 0
		//% "No apps installed"
		primaryText: qsTrId("settings_gxapps_none")
		//% "Apps add pages, settings or branding to this GX."
		secondaryText: qsTrId("settings_gxapps_none_description")
	}

	GradientListView {
		visible: !root.storageUnavailable
		model: VisibleItemModel {
			ListButton {
				id: addButton

				//% "Add app"
				text: qsTrId("settings_gxapps_add")
				secondaryText: Qt.platform.os === "wasm"
					  //% "Upload"
					? qsTrId("settings_gxapps_upload")
					  //% "Show QR code"
					: qsTrId("settings_gxapps_show_qr_code")
				writeAccessLevel: VenusOS.User_AccessType_User
				// One session at a time: another can't start until the open one ends.
				preferredVisible: installAction.available && !FileExchange.active
				contentItem: ListButtonCaptionContent {
					listItem: addButton
					caption: Qt.platform.os === "wasm" ? ""
						  //% "Add an app from your phone or a computer on the same network."
						: qsTrId("settings_gxapps_add_caption")
				}
				onClicked: installAction.start()
			}

			ListText {
				text: qsTrId("settings_gxapps_add")
				//% "Another upload is in progress"
				secondaryText: qsTrId("settings_gxapps_upload_in_progress")
				preferredVisible: installAction.available && FileExchange.active
			}

			ListText {
				text: qsTrId("settings_gxapps_add")
				secondaryText: installAction.unavailableText
				preferredVisible: !installAction.available
			}

			SettingsListHeader {
				//% "Installed"
				text: qsTrId("settings_gxapps_installed")
				preferredVisible: root.listedAppCount > 0
			}

			SettingsColumn {
				width: parent ? parent.width : 0
				preferredVisible: root.listedAppCount > 0

				Repeater {
					id: appRepeater

					model: appTitles
					onItemAdded: Qt.callLater(root._openListed)
					delegate: ListNavigation {
						id: appDelegate

						required property VeQItem item
						readonly property string appUid: item.itemParent().uid
						readonly property string appId: appUid.substring(appUid.lastIndexOf("/") + 1)

						function open() {
							Global.pageManager.pushPage("/pages/settings/PageSettingsGxApp.qml",
									{ "title": text, "appUid": appUid })
						}

						// The colour of the app's plugins, which marks what they add.
						indicatorColor: {
							const plugins = GuiPluginLoader.plugins
							for (let i = 0; i < plugins.length; ++i) {
								if (plugins[i].name.startsWith(appDelegate.appId + ".")) {
									return plugins[i].color
								}
							}
							return "transparent"
						}

						// /AppName, or else the <AppId> in /GxApps/<AppId>.
						text: item.value || appUid.substring(appUid.lastIndexOf("/") + 1)
						secondaryText: corruptItem.value === 1
							  //% "Failed"
							? qsTrId("settings_gxapps_failed")
							: !FileExchange.runsOn(minVenusOsItem.value || "")
								//% "Not compatible"
								? qsTrId("settings_gxapps_not_compatible")
								: enableItem.value === 1 ? CommonWords.enabled : CommonWords.disabled
						onClicked: open()

						VeQuickItem {
							id: enableItem
							uid: appDelegate.appUid + "/Enable"
						}
						VeQuickItem {
							id: corruptItem
							uid: appDelegate.appUid + "/Corrupt"
						}
						VeQuickItem {
							id: minVenusOsItem
							uid: appDelegate.appUid + "/MinVenusOs"
						}
					}
				}
			}
		}
	}
}
