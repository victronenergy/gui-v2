/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	The review of an app file that is being added or updated. The user adds or updates the app from
	here. Leaving the page cancels this GUI's own session, but leaves another GUI's session to that
	GUI.
*/
Page {
	id: root

	// PageSettingsApps uses this to find this page on the page stack.
	readonly property bool isAppReviewPage: true
	required property PageSettingsApps appsPage

	readonly property AppManager appManager: appsPage.appManager
	readonly property var review: appsPage.sessionReview
	readonly property bool isUpdate: appManager.isUpdate
	readonly property string minVenusOs: review ? appManager.displayVersion(review.minVenusOs) : ""
	readonly property bool compatible: !review || appManager.isCompatible(review.minVenusOs)
	readonly property int components: review ? review.components : 0
	readonly property string appTitle: review ? (review.title || review.name) : ""
	readonly property string version: review ? appManager.displayVersion(review.version) : ""
	readonly property string installedVersion: review ? appManager.displayVersion(review.installedVersion) : ""
	readonly property string organization: review ? review.organization : ""

	title: isUpdate ? CommonWords.update_app : CommonWords.add_app

	tryPop: function(toPage) {
		appsPage.leaveReview()
		return true
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				preferredVisible: !root.compatible

				AppDetailItem {
					text: root.isUpdate
							? CommonWords.cannot_update_app
							//% "Cannot add this app"
							: qsTrId("pagesettingsappreview_cannot_add")
					//: %1 = a Venus OS version, such as 3.90
					//% "Requires Venus OS %1 or later."
					caption: qsTrId("pagesettingsappreview_requires").arg(root.minVenusOs)
				}
			}

			ListItemComponent {
				preferredVisible: root.appTitle.length > 0

				AppDetailItem {
					objectName: "appTitle"
					text: root.appTitle
					caption: root.review ? root.review.description : ""
				}
			}

			ListItemComponent {
				preferredVisible: !root.isUpdate && root.version.length > 0

				AppDetailItem {
					text: CommonWords.version
					secondaryText: root.version
				}
			}

			ListItemComponent {
				preferredVisible: root.isUpdate && root.installedVersion.length > 0

				AppDetailItem {
					//% "Installed version"
					text: qsTrId("pagesettingsappreview_installed_version")
					secondaryText: root.installedVersion
				}
			}

			ListItemComponent {
				preferredVisible: root.isUpdate && root.version.length > 0

				AppDetailItem {
					//% "New version"
					text: qsTrId("pagesettingsappreview_new_version")
					secondaryText: root.version
				}
			}

			ListItemComponent {
				preferredVisible: root.minVenusOs.length > 0

				AppDetailItem {
					//% "Works with"
					text: qsTrId("pagesettingsappreview_works_with")
					//: %1 = a Venus OS version, such as 3.90
					//% "Venus OS %1 and later"
					secondaryText: qsTrId("pagesettingsappreview_works_with_value").arg(root.minVenusOs)
				}
			}

			ListItemComponent {
				preferredVisible: root.organization.length > 0

				AppDetailItem {
					text: CommonWords.company
					secondaryText: root.organization
				}
			}

			ListItemComponent {
				preferredVisible: !!root.review && root.review.appSize > 0

				AppDetailItem {
					//% "Storage"
					text: qsTrId("pagesettingsappreview_storage")
					secondaryText: root.review ? root.appManager.formatSize(root.review.appSize) : ""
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
				preferredVisible: (root.components & VenusOS.AppManager_Component_GuiV2) !== 0

				AppDetailItem {
					//% "Settings and pages"
					text: qsTrId("pagesettingsappreview_components_gui")
				}
			}

			ListItemComponent {
				preferredVisible: (root.components & VenusOS.AppManager_Component_CustomBranding) !== 0

				AppDetailItem {
					//% "Branding"
					text: qsTrId("pagesettingsappreview_components_branding")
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
					interactive: root.compatible && root.appManager.canConfirm
							&& root.appManager.sessionState === VenusOS.FileExchange_State_Review
					onClicked: root.appManager.confirm()

					contentItem: ListButtonCaptionContent {
						listItem: confirmButton
						//% "Its settings are kept."
						caption: root.isUpdate ? qsTrId("pagesettingsappreview_settings_kept") : ""
					}
				}
			}
		}
	}
}
