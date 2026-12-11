/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	An installed app: turns it on or off, opens its settings, updates it and removes it.
*/
Page {
	id: root

	required property PageSettingsApps appsPage
	// The app's name in the /GxApps/<name> path.
	required property string appName

	readonly property AppManager appManager: appsPage.appManager
	readonly property string appUid: appsPage.appUid(appName)
	readonly property string appTitle: titleItem.value || nameItem.value || appName
	readonly property bool corrupt: corruptItem.value === 1
	readonly property bool brandingInUse: appManager.customBranding === appName
	readonly property string version: appManager.displayVersion(versionItem.value)
	readonly property string website: appManager.websiteUrl(supportItem.value)
	readonly property string organization: organizationItem.value ?? ""
	readonly property string support: supportItem.value ?? ""
	// The settings page of each of the app's plugins that has one, with the plugin's name and color.
	readonly property var settingsPages: {
		const pages = []
		const plugins = GuiPluginLoader.plugins
		for (let i = 0; i < plugins.length; ++i) {
			const plugin = plugins[i]
			// A plugin's name starts with its app's id and a dot.
			if (plugin.name.indexOf(root.appName + ".") !== 0) {
				continue
			}
			const integrations = plugin.integrations
			for (let j = 0; j < integrations.length; ++j) {
				if (integrations[j].type === GuiPluginLoader.PluginSettingsPage) {
					pages.push({ "name": plugin.name, "color": plugin.color, "url": integrations[j].url })
					break
				}
			}
		}
		return pages
	}

	// Set when the app has been seen, so that the page closes if the app is removed.
	property bool _appSeen

	title: appTitle

	VeQuickItem {
		id: nameItem
		uid: root.appUid + "/Name"
		onValidChanged: {
			if (valid) {
				root._appSeen = true
			} else if (root._appSeen && root.isCurrentPage) {
				// The app has been removed.
				Global.pageManager.popToAbovePage(root)
			}
		}
		Component.onCompleted: root._appSeen = valid
	}
	VeQuickItem {
		id: titleItem
		uid: root.appUid + "/Title"
	}
	VeQuickItem {
		id: versionItem
		uid: root.appUid + "/Version"
	}
	VeQuickItem {
		id: organizationItem
		uid: root.appUid + "/Organization"
	}
	VeQuickItem {
		id: supportItem
		uid: root.appUid + "/Support"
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
		model: ListItemComponentModel {
			ListItemComponent {
				preferredVisible: root.corrupt

				AppDetailItem {
					text: CommonWords.failed
					//% "This app's files cannot be read. Remove it, then add it again."
					caption: qsTrId("pagesettingsapp_failed_caption")
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt

				ListSwitch {
					id: enableSwitch

					text: CommonWords.enabled
					dataItem.uid: root.appUid + "/StartEnable"
					// The app's custom branding must be replaced before the app can be turned off.
					interactive: dataItem.valid && !(root.brandingInUse && checked)
					caption: root.brandingInUse && checked
							//% "This app's custom branding is in use. Choose another look before turning the app off."
							? qsTrId("pagesettingsapp_branding_in_use")
							: root.appManager.mode === VenusOS.AppManager_Mode_SafeMode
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
							required property var modelData

							//% "App settings"
							text: qsTrId("pagesettingsapp_app_settings")
							// If the app has more than one settings page, each is named by its plugin.
							secondaryText: root.settingsPages.length > 1 ? modelData.name.substring(root.appName.length + 1) : ""
							indicatorColor: modelData.color
							onClicked: {
								// The app's title is the page's default title. The page's own title
								// replaces it when that title is not empty.
								Global.pageManager.pushPluginPage(modelData.url, undefined, root.appTitle)
							}
						}
					}
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && root.version.length > 0

				AppDetailItem {
					text: CommonWords.version
					secondaryText: root.version
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt

				AppUploadButton {
					id: updateButton

					readonly property string unavailableText: root.appsPage.unavailableText(true)

					text: CommonWords.update_app
					secondaryText: root.appsPage.uploader.supported ? CommonWords.upload : CommonWords.update
					available: root.appsPage.sessionShown
							|| (unavailableText.length === 0 && root.appManager.canStartUpdate)
					caption: root.appsPage.sessionShown
							//% "An app is being added or updated."
							? qsTrId("pagesettingsapp_session_active")
							: updateButton.unavailableText
					onClicked: {
						if (root.appsPage.sessionShown) {
							root.appsPage.showSession()
						} else {
							root.appsPage.addApp(root.appName)
						}
					}
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && root.organization.length > 0

				AppDetailItem {
					text: CommonWords.company
					secondaryText: root.organization
					//% "Not a Victron Energy app. For help, contact this company."
					caption: qsTrId("pagesettingsapp_company_caption")
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && root.website.length > 0

				ListLink {
					//% "Website"
					text: qsTrId("pagesettingsapp_website")
					url: root.website
				}
			}

			ListItemComponent {
				preferredVisible: !root.corrupt && root.website.length === 0 && root.support.length > 0

				AppDetailItem {
					//% "Support"
					text: qsTrId("pagesettingsapp_support")
					secondaryText: root.support
				}
			}

			ListItemComponent {
				ListButton {
					id: removeButton

					//% "Remove app"
					text: qsTrId("pagesettingsapp_remove_app")
					secondaryText: CommonWords.remove
					interactive: root.appManager.running && root.appManager.mode !== VenusOS.AppManager_Mode_Locked
					onClicked: {
						if (!Global.dialogLayer.currentDialog) {
							Global.dialogLayer.open(removeDialogComponent)
						}
					}

					contentItem: ListButtonCaptionContent {
						listItem: removeButton
						// When the app cannot be removed, the Apps page's text says why: the app
						// manager is not running, or apps cannot be removed on this GX.
						caption: removeButton.interactive ? "" : root.appsPage.unavailableText(true)
					}
				}
			}
		}
	}

	Component {
		id: removeDialogComponent

		// The page closes itself when the app has been removed.
		AppRemoveDialog {
			appUid: root.appUid
			appTitle: root.appTitle
		}
	}
}
