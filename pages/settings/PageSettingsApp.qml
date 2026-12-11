/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	An installed app: turns it on or off, opens its settings, shows its details, updates it and
	removes it.
*/
Page {
	id: root

	required property PageSettingsApps appsPage
	// The app's AppId, in the /GxApps/<AppId> path.
	required property string appId

	readonly property ExtensionManager extensionManager: appsPage.extensionManager
	readonly property string appUid: appsPage.appUid(appId)
	// A corrupt app has an empty AppName.
	readonly property string appTitle: appNameItem.value || appId
	readonly property bool corrupt: corruptItem.value === 1
	readonly property bool compatible: extensionManager.isCompatible(minVenusOsItem.value ?? "")
	readonly property string version: extensionManager.displayVersion(versionItem.value ?? "")
	readonly property string minVenusOs: extensionManager.displayVersion(minVenusOsItem.value ?? "")
	readonly property string website: websiteItem.value ?? ""
	readonly property string websiteUrl: extensionManager.websiteUrl(website)
	// The settings page of each of the app's plugins that has one, with the plugin's title and color.
	readonly property var settingsPages: {
		const pages = []
		const plugins = GuiPluginLoader.plugins
		for (let i = 0; i < plugins.length; ++i) {
			const plugin = plugins[i]
			// A plugin's name starts with its app's AppId and a dot.
			if (plugin.name.indexOf(root.appId + ".") !== 0) {
				continue
			}
			const integrations = plugin.integrations
			for (let j = 0; j < integrations.length; ++j) {
				if (integrations[j].type === GuiPluginLoader.PluginSettingsPage) {
					pages.push({ "pluginTitle": plugin.pluginTitle, "color": plugin.color, "url": integrations[j].url })
					break
				}
			}
		}
		return pages
	}

	// Stays true after the app is removed, so that the page closes then.
	readonly property bool _appSeen: appNameItem.seen

	title: appTitle

	// The page is closed only while it is the current page and the page stack is not moving, so
	// this is called again when either changes.
	function _closeIfRemoved() {
		if (_appSeen && !appNameItem.valid && isCurrentPage && !Global.mainView.animating) {
			Global.pageManager.popToAbovePage(root)
		}
	}

	onIsCurrentPageChanged: Qt.callLater(root._closeIfRemoved)

	Connections {
		target: Global.mainView
		ignoreUnknownSignals: true

		function onAnimatingChanged() { Qt.callLater(root._closeIfRemoved) }
	}

	VeQuickItem {
		id: appNameItem
		uid: root.appUid + "/AppName"
		onValidChanged: Qt.callLater(root._closeIfRemoved)
	}
	VeQuickItem {
		id: versionItem
		uid: root.appUid + "/Version"
	}
	VeQuickItem {
		id: minVenusOsItem
		uid: root.appUid + "/MinVenusOs"
	}
	VeQuickItem {
		id: companyItem
		uid: root.appUid + "/Company"
	}
	VeQuickItem {
		id: contactItem
		uid: root.appUid + "/Contact"
	}
	VeQuickItem {
		id: emailItem
		uid: root.appUid + "/Email"
	}
	VeQuickItem {
		id: phoneItem
		uid: root.appUid + "/Phone"
	}
	VeQuickItem {
		id: websiteItem
		uid: root.appUid + "/Website"
	}
	VeQuickItem {
		id: enableItem
		uid: root.appUid + "/Enable"
	}
	VeQuickItem {
		id: corruptItem
		uid: root.appUid + "/Corrupt"
	}

	GradientListView {
		readonly property Item focusedItem: activeFocus && Global.keyNavigationEnabled
				? Window.activeFocusItem
				: null

		// The settings pages are in one row, which can be taller than the view. The built-in
		// ListView scrolling only shows the start of a row, so instead, scroll to show the focused
		// item.
		highlightFollowsCurrentItem: false
		onFocusedItemChanged: {
			if (focusedItem) {
				scrollToFocusedItem(focusedItem)
			}
		}

		model: ListItemComponentModel {
			// A corrupt app can only be removed.
			ListItemComponent {
				preferredVisible: !root.corrupt

				ListSwitch {
					text: CommonWords.enabled
					dataItem.uid: root.appUid + "/StartEnable"
					interactive: dataItem.valid && root.compatible
					caption: !root.compatible
							? CommonWords.requires_venus_os_version.arg(root.minVenusOs)
							: root.extensionManager.mode === VenusOS.ExtensionManager_Mode_SafeMode
								//% "Safe mode is on, so no app is in use. This takes effect when safe mode is turned off."
								? qsTrId("pagesettingsapp_safe_mode")
							: checked && enableItem.valid && enableItem.value !== 1
								//% "The app is not in use yet."
								? qsTrId("pagesettingsapp_not_in_use")
							: ""
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && root.settingsPages.length > 0

				SettingsColumn {
					width: parent ? parent.width : 0

					Repeater {
						model: root.settingsPages
						delegate: ListNavigation {
							id: settingsPageDelegate

							required property var modelData

							//% "App settings"
							text: qsTrId("pagesettingsapp_app_settings")
							// If the app has more than one settings page, each is named by its plugin's title.
							secondaryText: root.settingsPages.length > 1 ? qsTrId(modelData.pluginTitle) : ""
							indicatorColor: modelData.color
							onClicked: {
								// The app's title is the page's default title. The page's own title
								// replaces it when that title is not empty.
								Global.pageManager.pushPluginPage(modelData.url, undefined, root.appTitle)
							}

							// The plugin's title comes from the app, so it is shown as plain text.
							contentItem: ListNavigationCaptionedLayout {
								primaryText: settingsPageDelegate.text
								primaryLabel.font: settingsPageDelegate.font
								secondaryText: settingsPageDelegate.secondaryText
								secondaryLabel.textFormat: Text.PlainText
							}
						}
					}
				}
			}

			// The details of a corrupt app are not shown.
			ListItemComponent {
				preferredVisible: !root.corrupt

				SettingsListHeader {
					//: The details of an app
					//% "About"
					text: qsTrId("pagesettingsapp_about")
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && root.version.length > 0

				ListAppDetail {
					text: CommonWords.version
					secondaryText: root.version
				}
			}

			ListItemComponent {
				// An app that needs a newer Venus OS can still be updated to a version that this
				// Venus OS can run. The review page refuses a file that needs a newer Venus OS.
				preferredVisible: !root.corrupt

				AppUploadButton {
					id: updateButton
					objectName: "updateButton"

					readonly property string unavailableText: root.appsPage.unavailableText(true)

					text: CommonWords.update_app
					secondaryText: root.extensionManager.uploader.supported ? CommonWords.upload : CommonWords.update
					available: root.appsPage.sessionShown
							|| (unavailableText.length === 0 && root.extensionManager.canStartUpdate)
					caption: root.appsPage.sessionShown ? root.appsPage.sessionText() : updateButton.unavailableText
					onClicked: {
						if (root.appsPage.sessionShown) {
							root.appsPage.showSession()
						} else {
							root.appsPage.addApp(root.appId)
						}
					}
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && root.minVenusOs.length > 0

				ListAppDetail {
					text: CommonWords.works_with
					secondaryText: CommonWords.works_with_venus_os_version.arg(root.minVenusOs)
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && !!companyItem.value

				ListAppDetail {
					text: CommonWords.company
					secondaryText: companyItem.value ?? ""
					caption: root.extensionManager.isVictronCompany(companyItem.value ?? "") ? ""
							: CommonWords.company_not_victron_caption
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && !!contactItem.value

				ListAppDetail {
					//: The person to contact about an app
					//% "Contact"
					text: qsTrId("pagesettingsapp_contact")
					secondaryText: contactItem.value ?? ""
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && !!emailItem.value

				ListAppDetail {
					//% "Email"
					text: qsTrId("pagesettingsapp_email")
					secondaryText: emailItem.value ?? ""
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && !!phoneItem.value

				ListAppDetail {
					//% "Phone"
					text: qsTrId("pagesettingsapp_phone")
					secondaryText: phoneItem.value ?? ""
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && root.websiteUrl.length > 0

				ListLink {
					text: CommonWords.website
					url: root.websiteUrl
				}
			}

			ListItemComponent {
				// A website that cannot be opened is shown as text.
				preferredVisible: !root.corrupt && root.websiteUrl.length === 0 && root.website.length > 0

				ListAppDetail {
					text: CommonWords.website
					secondaryText: root.website
				}
			}

			ListItemComponent {
				ListButton {
					id: removeButton
					objectName: "removeButton"

					// Apps can also be removed in safe mode.
					readonly property bool removable: root.extensionManager.running
							&& root.extensionManager.mode !== VenusOS.ExtensionManager_Mode_Locked

					//% "Remove app"
					text: qsTrId("pagesettingsapp_remove_app")
					secondaryText: CommonWords.remove
					interactive: root.extensionManager.canRemoveApp
					onClicked: {
						if (!Global.dialogLayer.currentDialog) {
							Global.dialogLayer.open(removeDialogComponent)
						}
					}

					contentItem: ListButtonCaptionContent {
						listItem: removeButton
						// The caption of a corrupt app says that it is damaged. While the app cannot be
						// removed, the caption says why instead: when venus-extension-manager is not running,
						// or apps cannot be removed on this GX, the text for an update says so.
						caption: removeButton.interactive && root.corrupt
								//% "This app is damaged. Remove it, then add it again."
								? qsTrId("pagesettingsapp_corrupt")
								: removeButton.interactive ? ""
								: removeButton.removable ? root.appsPage.sessionText()
								: root.appsPage.unavailableText(true)
					}
				}
			}
		}
	}

	Component {
		id: removeDialogComponent

		// The page closes itself when the app has been removed.
		AppRemoveDialog {
			extensionManager: root.extensionManager
			appId: root.appId
			appTitle: root.appTitle
		}
	}
}
