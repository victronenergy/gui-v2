/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	The review of an app or partner pack file that this GUI is adding, or of an app file that it is
	updating. The user adds or updates it from here. Leaving the page cancels the session.

	The review's values come from the file, so they are shown as plain text.
*/
Page {
	id: root

	// PageSettingsApps uses this to find this page on the page stack.
	readonly property bool isAppReviewPage: true
	required property PageSettingsApps appsPage

	readonly property ExtensionManager extensionManager: appsPage.extensionManager
	readonly property appFileReview review: extensionManager.sessionReview
	readonly property bool isUpdate: extensionManager.isUpdate
	readonly property string minVenusOs: extensionManager.displayVersion(review.minVenusOs)
	readonly property bool compatible: extensionManager.isCompatible(review.minVenusOs)
	readonly property int components: review.components
	readonly property string appTitle: review.appName
	readonly property string version: extensionManager.displayVersion(review.version)
	readonly property string installedVersion: extensionManager.displayVersion(review.installedVersion)
	readonly property string company: review.company
	readonly property string website: review.website
	readonly property string license: review.license

	title: isUpdate ? CommonWords.update_app : CommonWords.add_app

	tryPop: function(toPage) {
		appsPage.leaveReview()
		return true
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				preferredVisible: !root.compatible

				ListAppDetail {
					text: root.isUpdate
							? CommonWords.cannot_update_app
							//% "Cannot add this app"
							: qsTrId("pagesettingsappreview_cannot_add")
					caption: CommonWords.requires_venus_os_version.arg(root.minVenusOs)
				}
			}

			ListItemComponent {
				preferredVisible: root.appTitle.length > 0

				ListAppDetail {
					objectName: "appTitle"
					text: root.appTitle
					caption: root.review.description
				}
			}

			ListItemComponent {
				preferredVisible: !root.isUpdate && root.version.length > 0

				ListAppDetail {
					text: CommonWords.version
					secondaryText: root.version
				}
			}

			ListItemComponent {
				preferredVisible: root.isUpdate && root.installedVersion.length > 0

				ListAppDetail {
					//% "Installed version"
					text: qsTrId("pagesettingsappreview_installed_version")
					secondaryText: root.installedVersion
				}
			}

			ListItemComponent {
				preferredVisible: root.isUpdate && root.version.length > 0

				ListAppDetail {
					//% "New version"
					text: qsTrId("pagesettingsappreview_new_version")
					secondaryText: root.version
				}
			}

			ListItemComponent {
				preferredVisible: root.minVenusOs.length > 0

				ListAppDetail {
					text: CommonWords.works_with
					secondaryText: CommonWords.works_with_venus_os_version.arg(root.minVenusOs)
				}
			}

			ListItemComponent {
				preferredVisible: root.company.length > 0

				ListAppDetail {
					text: CommonWords.company
					secondaryText: root.company
					caption: root.extensionManager.isVictronCompany(root.company) ? ""
							: CommonWords.company_not_victron_caption
				}
			}

			ListItemComponent {
				// The file is not trusted yet, so its website is shown as text, not as a link.
				preferredVisible: root.website.length > 0

				ListAppDetail {
					objectName: "website"
					text: CommonWords.website
					secondaryText: root.website
				}
			}

			ListItemComponent {
				preferredVisible: root.review.appSize > 0

				ListAppDetail {
					//: The size of the app's file, not the storage that the app takes once it is added
					//% "Size"
					text: qsTrId("pagesettingsappreview_size")
					secondaryText: root.extensionManager.formatSize(root.review.appSize)
				}
			}

			ListItemComponent {
				preferredVisible: root.components !== 0

				SettingsListHeader {
					//% "Components"
					text: qsTrId("pagesettingsappreview_components")
				}
			}

			ListItemComponent {
				preferredVisible: (root.components & VenusOS.ExtensionManager_Component_GuiV2) !== 0

				ListAppDetail {
					//% "Settings and pages"
					text: qsTrId("pagesettingsappreview_components_gui")
				}
			}

			ListItemComponent {
				preferredVisible: (root.components & VenusOS.ExtensionManager_Component_Branding) !== 0

				ListAppDetail {
					//% "Branding"
					text: qsTrId("pagesettingsappreview_components_branding")
				}
			}

			ListItemComponent {
				preferredVisible: (root.components & VenusOS.ExtensionManager_Component_Logo) !== 0

				ListAppDetail {
					//% "Installer logo and details"
					text: qsTrId("pagesettingsappreview_components_logo")
				}
			}

			ListItemComponent {
				preferredVisible: (root.components & VenusOS.ExtensionManager_Component_SshKey) !== 0

				ListAppDetail {
					//% "SSH keys"
					text: qsTrId("pagesettingsappreview_components_ssh_keys")
				}
			}

			ListItemComponent {
				ListButton {
					id: confirmButton

					objectName: "confirmButton"
					text: root.isUpdate
							? CommonWords.update_app
							//% "Add to this GX"
							: qsTrId("pagesettingsappreview_add_to_gx")
					secondaryText: root.isUpdate
							? CommonWords.update
							//% "Add"
							: qsTrId("pagesettingsappreview_add")
					// The review may come after the session's state has changed to Review.
					interactive: root.review.valid && root.compatible && root.extensionManager.canConfirm
							&& root.extensionManager.sessionState === VenusOS.FileExchange_State_Review
					onClicked: root.extensionManager.confirm()

					contentItem: ListButtonCaptionContent {
						listItem: confirmButton
						caption: root.extensionManager.notEnoughStorage && root.review.valid && root.compatible
								? root.extensionManager.errorText(VenusOS.ExtensionManager_Error_NoSpace)
								: root.isUpdate
									//% "Its settings are kept."
									? qsTrId("pagesettingsappreview_settings_kept")
									: ""
					}
				}
			}

			ListItemComponent {
				preferredVisible: root.license.length > 0

				SettingsListHeader {
					//% "License"
					text: qsTrId("pagesettingsappreview_license")
				}
			}

			ListItemComponent {
				preferredVisible: root.license.length > 0

				PrimaryListLabel {
					objectName: "license"
					text: root.license
					textFormat: Text.PlainText
					font.pixelSize: Theme.font_size_caption
					color: Theme.color_font_secondary
				}
			}
		}
	}
}
