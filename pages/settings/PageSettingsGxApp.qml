/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

// One app, as com.victronenergy.extensionmanager publishes it under /GxApps/<AppId>: turning it on and
// off, its settings, updating and removing it. The switch is the owner's choice, /StartEnable.
// An app that needs a newer Venus OS, or that is corrupt, can only be removed.
Page {
	id: root

	required property string appUid

	readonly property string appId: appUid.substring(appUid.lastIndexOf("/") + 1)
	readonly property bool corrupt: corruptItem.value === 1
	readonly property bool compatible: FileExchange.runsOn(minVenusOsItem.value || "")
	// The colour of the app's plugins, loaded while the app is enabled: it marks what they add.
	readonly property color appColor: {
		const plugins = GuiPluginLoader.plugins
		for (let i = 0; i < plugins.length; ++i) {
			if (plugins[i].name.startsWith(root.appId + ".")) {
				return plugins[i].color
			}
		}
		return "transparent"
	}
	// The settings page of the app's plugins, loaded while the app is enabled.
	readonly property url settingsUrl: {
		const count = settingsPages.count
		for (let i = 0; i < count; ++i) {
			const integration = settingsPages.integrationAt(i)
			if (integration.pluginName.startsWith(root.appId + ".")) {
				return integration.url
			}
		}
		return ""
	}

	// Back to the list, unless already there.
	function leave() {
		if (Global.pageManager.pageStack.currentPage === root) {
			Global.pageManager.popPage()
		}
	}

	VeQuickItem {
		id: nameItem
		uid: root.appUid + "/AppName"
	}
	VeQuickItem {
		id: versionItem
		uid: root.appUid + "/Version"
		// The app was removed: every app has a version, even a corrupt one has the path.
		onValidChanged: if (!valid) root.leave()
	}
	VeQuickItem { id: corruptItem; uid: root.appUid + "/Corrupt" }
	VeQuickItem { id: minVenusOsItem; uid: root.appUid + "/MinVenusOs" }
	VeQuickItem { id: companyItem; uid: root.appUid + "/Company" }
	VeQuickItem { id: websiteItem; uid: root.appUid + "/Website" }
	VeQuickItem { id: removeItem; uid: root.appUid + "/Remove" }

	GuiPluginIntegrationModel {
		id: settingsPages
		type: GuiPluginLoader.PluginSettingsPage
	}

	FileExchangeAction {
		id: updateAction

		actionId: "app-update"
		page: root
		parameters: ({ name: root.appId })
		fileAccept: ".gx-app"
		//% "Update app"
		title: qsTrId("settings_gxapp_update_title")
		scanInstruction: qsTrId("settings_gxapps_scan_instruction")
		receivingText: qsTrId("settings_gxapps_receiving")
		validatingText: qsTrId("settings_gxapps_validating")
		confirmText: qsTrId("settings_gxapp_update_title")
		//% "Update"
		confirmButtonText: qsTrId("settings_gxapp_update_button")
		//% "Updating app..."
		processingText: qsTrId("settings_gxapp_updating")
		//: %1 = the app's name
		//% "%1 updated."
		completedText: qsTrId("settings_gxapp_updated")
		//% "Cannot update this app"
		failedTitle: qsTrId("settings_gxapp_update_failed")
	}

	GradientListView {
		model: VisibleItemModel {
			ListSwitch {
				text: CommonWords.enabled
				dataItem.uid: root.appUid + "/StartEnable"
				interactive: !root.corrupt && root.compatible
				caption: root.corrupt
					  //% "This app is damaged. Remove it, then add it again."
					? qsTrId("settings_gxapp_corrupt")
					: root.compatible ? "" : FileExchange.requiresText(minVenusOsItem.value || "")
			}

			ListNavigation {
				//% "App settings"
				text: qsTrId("settings_gxapp_settings")
				preferredVisible: root.settingsUrl.toString().length > 0
				indicatorColor: root.appColor
				onClicked: Global.pageManager.pushPluginPage(root.settingsUrl, undefined, root.title)
			}

			SettingsListHeader {
				//% "About"
				text: qsTrId("settings_gxapp_about")
			}

			ListText {
				//% "Version"
				text: qsTrId("settings_gxapp_version")
				secondaryText: versionItem.value || ""
				preferredVisible: secondaryText.length > 0
			}

			ListButton {
				//% "Update app"
				text: qsTrId("settings_gxapp_update")
				secondaryText: updateAction.confirmButtonText
				writeAccessLevel: VenusOS.User_AccessType_User
				// One session at a time: another can't start until the open one ends.
				preferredVisible: updateAction.available && !root.corrupt && root.compatible && !FileExchange.active
				onClicked: updateAction.start()
			}

			ListText {
				text: qsTrId("settings_gxapp_update")
				secondaryText: qsTrId("settings_gxapps_upload_in_progress")
				preferredVisible: updateAction.available && !root.corrupt && root.compatible && FileExchange.active
			}

			ListText {
				//% "Works with"
				text: qsTrId("settings_gxapp_works_with")
				secondaryText: FileExchange.worksWithText(minVenusOsItem.value || "")
				preferredVisible: secondaryText.length > 0
			}

			ListText {
				id: companyText

				//% "Company"
				text: qsTrId("settings_gxapp_company")
				secondaryText: companyItem.value || ""
				preferredVisible: secondaryText.length > 0

				ListCaptionAttachment {
					caption: qsTrId("fileexchange_review_company_caption")
				}
			}

			ListLink {
				//% "Website"
				text: qsTrId("settings_gxapp_website")
				url: websiteItem.value || ""
				preferredVisible: url.length > 0
			}

			ListButton {
				//% "Remove app"
				text: qsTrId("settings_gxapp_remove")
				secondaryText: CommonWords.remove
				writeAccessLevel: VenusOS.User_AccessType_User
				onClicked: Global.dialogLayer.open(removeDialogComponent)
			}
		}
	}

	Component {
		id: removeDialogComponent

		ModalWarningDialog {
			icon.color: Theme.color_warning
			//% "Remove app?"
			title: qsTrId("settings_gxapp_remove_title")
			//% "Its settings are deleted too. This cannot be undone."
			description: qsTrId("settings_gxapp_remove_description")
			dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
			acceptText: CommonWords.remove
			onAccepted: {
				removeItem.setValue(1)
				//: %1 = the app's name
				//% "%1 removed."
				Global.showToastNotification(VenusOS.Notification_Info, qsTrId("settings_gxapp_removed").arg(root.title), 3000)
				// Later, once the dialog layer has let this dialog go.
				Qt.callLater(root.leave)
			}
		}
	}
}
