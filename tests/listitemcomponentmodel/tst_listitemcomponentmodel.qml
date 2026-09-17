/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.Mock
import Victron.VenusOS
import QtQuick.Window
import QtTest

TestCase {
	id: root
	name: "listItemComponentModelTest"
	when: windowShown

	component ViewportRow: ListItemComponent {
		id: viewportRow
		property string rowName
		delegate: Component {
			Rectangle {
				width: 200
				height: 20
				objectName: viewportRow.rowName
				Component.onCompleted: root.viewportDelegatesBuilt++
				Component.onDestruction: root.viewportDelegatesDestroyed++
			}
		}
	}

	Window {
		id: win
		width: 800
		height: 600
		visible: true

		Rectangle {
			anchors.fill: parent
			color: "yellow"

			// --- Test A: all entries visible ---
			ListView {
				id: viewA
				anchors.fill: parent
				model: ListItemComponentModel {
					id: modelA
					ListItemComponent {
						id: entryA1
						delegate: Component { Rectangle { width: 800; height: 20; color: "red" } }
					}
					ListItemComponent {
						id: entryA2
						delegate: Component { Rectangle { width: 800; height: 20; color: "green" } }
					}
					ListItemComponent {
						id: entryA3
						delegate: Component { Rectangle { width: 800; height: 20; color: "blue" } }
					}
				}
			}

			// --- Test B: some entries hidden ---
			ListView {
				id: viewB
				anchors.fill: parent
				model: ListItemComponentModel {
					id: modelB
					ListItemComponent {
						id: entryB1
						property bool shouldBeVisible
						preferredVisible: shouldBeVisible
						delegate: Component { Rectangle { width: 800; height: 20; objectName: "B1" } }
					}
					ListItemComponent {
						id: entryB2
						delegate: Component { Rectangle { width: 800; height: 20; objectName: "B2" } }
					}
					ListItemComponent {
						id: entryB3
						delegate: Component { Rectangle { width: 800; height: 20; objectName: "B3" } }
					}
					ListItemComponent {
						id: entryB4
						preferredVisible: false
						delegate: Component { Rectangle { width: 800; height: 20; objectName: "B4" } }
					}
					ListItemComponent {
						id: entryB5
						delegate: Component { Rectangle { width: 800; height: 20; objectName: "B5" } }
					}
				}
			}

			// --- Test C: dynamic model swap ---
			ListView {
				id: viewC
				anchors.fill: parent
				ListItemComponentModel {
					id: modelC1
					ListItemComponent {
						delegate: Component { Rectangle { width: 800; height: 20 } }
					}
					ListItemComponent {
						delegate: Component { Rectangle { width: 800; height: 20 } }
					}
				}
				ListItemComponentModel {
					id: modelC2
					ListItemComponent {
						delegate: Component { Rectangle { width: 800; height: 20 } }
					}
				}
			}

			// --- Test D: preferredVisible from ListItemComponent-owned model count ---
			ListView {
				id: viewD
				anchors.fill: parent
				model: ListItemComponentModel {
					id: modelD
					ListItemComponent {
						id: modelCountDrivenComp
						property ListModel sourceModel: ListModel {}
						readonly property int rowCount: sourceModel.count
						preferredVisible: rowCount > 0
						delegate: Component { Rectangle { width: 800; height: 20; objectName: "D1" } }
					}
				}
			}

			// --- Test E: preferredVisible from ListItemComponent-owned state objects ---
			ListView {
				id: viewE
				anchors.fill: parent
				model: ListItemComponentModel {
					id: modelE
					ListItemComponent {
						id: errorStateComp
						property bool commValid: false
						property int commValue: 0
						property bool voltageValid: false
						property int voltageValue: 0
						preferredVisible: commValid || voltageValid
						delegate: Component { Rectangle { width: 800; height: 20; objectName: "E1" } }
					}
				}
			}

			// --- Test F: nested component uses ListItemComponent-owned state ---
			ListView {
				id: viewF
				anchors.fill: parent
				model: ListItemComponentModel {
					id: modelF
					ListItemComponent {
						id: nestedStateComp
						property bool rowVisible: true
						property int sharedValue: 0
						property Component subPageComponent: Component {
							Item {
								required property var stateOwner
								readonly property int currentValue: stateOwner.sharedValue
								function toggle() {
									stateOwner.sharedValue = stateOwner.sharedValue === 0 ? 1 : 0
								}
							}
						}
						preferredVisible: rowVisible
						delegate: Component { Rectangle { width: 800; height: 20; objectName: "F1" } }
					}
				}
			}

			// --- Test G: preferredVisible constructs and destroys ---
			//
			// ListView.count is just model.count, so the other tests would still
			// pass if object() and release() did nothing. These two count real
			// construction and destruction when preferredVisible changes. This
			// view is large enough that its one effective row is always in view;
			// viewport virtualization is Test K.
			ListView {
				id: viewG
				anchors.fill: parent
				model: ListItemComponentModel {
					id: modelG
					ListItemComponent {
						id: builtComp
						property bool rowVisible: false
						preferredVisible: rowVisible
						delegate: Component {
							Rectangle {
								width: 800
								height: 20
								objectName: "G1"
								Component.onCompleted: root.delegatesBuilt++
								Component.onDestruction: root.delegatesDestroyed++
							}
						}
					}
				}
			}

			// --- Test H: showAccessLevel filters without constructing ---
			ListView {
				id: viewH
				anchors.fill: parent
				model: ListItemComponentModel {
					id: modelH
					ListItemComponent {
						id: userLevelComp
						delegate: Component {
							Rectangle {
								width: 800
								height: 20
								objectName: "HUser"
								Component.onCompleted: root.userDelegatesBuilt++
								Component.onDestruction: root.userDelegatesDestroyed++
							}
						}
					}
					ListItemComponent {
						id: serviceLevelComp
						showAccessLevel: VenusOS.User_AccessType_Service
						delegate: Component {
							Rectangle {
								width: 800
								height: 20
								objectName: "HService"
								Component.onCompleted: root.serviceDelegatesBuilt++
								Component.onDestruction: root.serviceDelegatesDestroyed++
							}
						}
					}
				}
			}

			// --- Test J: Component.onCompleted hides its own entry ---
			ListView {
				id: viewJ
				anchors.fill: parent
				model: ListItemComponentModel {
					id: modelJ
					ListItemComponent {
						delegate: Component {
							Rectangle {
								width: 800
								height: 20
								objectName: "JKeep"
							}
						}
					}
					ListItemComponent {
						id: selfHidingComp
						delegate: Component {
							Rectangle {
								width: 800
								height: 20
								objectName: "JHide"
								Component.onCompleted: {
									root.selfHideBuilt++
									selfHidingComp.preferredVisible = false
								}
								Component.onDestruction: root.selfHideDestroyed++
							}
						}
					}
				}
			}

			// --- Test K: viewport virtualization ---
			//
			// A short ListView with many visible rows. object() must not build
			// off-screen delegates, and release() must destroy them when they
			// scroll out. cacheBuffer is 0 so only the viewport is instantiated.
			ListView {
				id: viewK
				width: 200
				height: 50
				cacheBuffer: 0
				reuseItems: false
				interactive: false
				keyNavigationEnabled: false
				highlightFollowsCurrentItem: false
				// Default currentIndex 0 keeps that delegate alive after it
				// scrolls out of view, which would hide a missing release().
				currentIndex: -1
				model: ListItemComponentModel {
					id: modelK
					ViewportRow { rowName: "K0" }
					ViewportRow { rowName: "K1" }
					ViewportRow { rowName: "K2" }
					ViewportRow { rowName: "K3" }
					ViewportRow { rowName: "K4" }
					ViewportRow { rowName: "K5" }
					ViewportRow { rowName: "K6" }
					ViewportRow { rowName: "K7" }
					ViewportRow { rowName: "K8" }
					ViewportRow { rowName: "K9" }
				}
			}
		}
	}

	property int delegatesBuilt: 0
	property int delegatesDestroyed: 0
	property int userDelegatesBuilt: 0
	property int serviceDelegatesBuilt: 0
	property int userDelegatesDestroyed: 0
	property int serviceDelegatesDestroyed: 0
	property int selfHideBuilt: 0
	property int selfHideDestroyed: 0
	property int viewportDelegatesBuilt: 0
	property int viewportDelegatesDestroyed: 0

	// ListItemComponent delegates are visual children of the content item; they are not
	// always QObject children of the ListView, so TestCase.findChild can miss
	// them. Search the item tree instead.
	function listDelegate(view, name) {
		const children = view.contentItem.children
		for (let i = 0; i < children.length; ++i) {
			if (children[i].objectName === name) {
				return children[i]
			}
		}
		return null
	}

	function test_allEntriesVisible() {
		compare(modelA.count, 3)
		compare(viewA.count, 3)
	}

	function test_someEntriesHidden() {
		// entryB1 (shouldBeVisible=false) and entryB4 (preferredVisible=false) are hidden
		compare(modelB.count, 3)
		compare(viewB.count, 3)
	}

	function test_visibilityChanges() {
		// Make entryB4 visible
		entryB4.preferredVisible = true
		compare(modelB.count, 4)
		compare(viewB.count, 4)

		// Make entryB1 visible via its binding
		entryB1.shouldBeVisible = true
		compare(modelB.count, 5)
		compare(viewB.count, 5)

		// Hide entryB4 again
		entryB4.preferredVisible = false
		compare(modelB.count, 4)
		compare(viewB.count, 4)

		// Hide entryB1 again
		entryB1.shouldBeVisible = false
		compare(modelB.count, 3)
		compare(viewB.count, 3)
	}

	function test_dynamicModelSwap() {
		compare(viewC.count, 0)

		viewC.model = modelC1
		compare(viewC.count, 2)

		viewC.model = modelC2
		compare(viewC.count, 1)
	}

	function test_hideAllThenShow() {
		// Start from known state: 3 visible in modelA
		const entries = modelA.entries
		compare(entries.length, 3)
		compare(modelA.count, 3)

		// Hide all
		for (let i = 0; i < entries.length; ++i) {
			entries[i].preferredVisible = false
		}
		compare(modelA.count, 0)
		compare(viewA.count, 0)

		// Show the middle one
		entries[1].preferredVisible = true
		compare(modelA.count, 1)
		compare(viewA.count, 1)

		// Show the first one — it should appear before the middle
		entries[0].preferredVisible = true
		compare(modelA.count, 2)
		compare(viewA.count, 2)

		// Show the last one
		entries[2].preferredVisible = true
		compare(modelA.count, 3)
		compare(viewA.count, 3)
	}

	function test_preferredVisibleFromListItemComponentOwnedModelCount() {
		compare(modelCountDrivenComp.rowCount, 0)
		compare(modelD.count, 0)
		compare(viewD.count, 0)

		modelCountDrivenComp.sourceModel.append({ value: 1 })
		compare(modelCountDrivenComp.rowCount, 1)
		tryCompare(modelD, "count", 1)
		tryCompare(viewD, "count", 1)

		modelCountDrivenComp.sourceModel.clear()
		compare(modelCountDrivenComp.rowCount, 0)
		tryCompare(modelD, "count", 0)
		tryCompare(viewD, "count", 0)
	}

	function test_preferredVisibleFromListItemComponentOwnedStateObjects() {
		compare(modelE.count, 0)
		compare(viewE.count, 0)

		errorStateComp.commValid = true
		errorStateComp.commValue = 1
		tryCompare(modelE, "count", 1)
		tryCompare(viewE, "count", 1)

		errorStateComp.commValid = false
		errorStateComp.voltageValid = true
		errorStateComp.voltageValue = 1
		tryCompare(modelE, "count", 1)
		tryCompare(viewE, "count", 1)

		errorStateComp.voltageValid = false
		tryCompare(modelE, "count", 0)
		tryCompare(viewE, "count", 0)
	}

	function test_nestedComponentUsesListItemComponentOwnedState() {
		tryCompare(modelF, "count", 1)
		tryCompare(viewF, "count", 1)
		compare(nestedStateComp.sharedValue, 0)

		const subPage = nestedStateComp.subPageComponent.createObject(win, { stateOwner: nestedStateComp })
		verify(subPage !== null)

		subPage.toggle()
		compare(nestedStateComp.sharedValue, 1)

		nestedStateComp.rowVisible = false
		tryCompare(modelF, "count", 0)
		tryCompare(viewF, "count", 0)

		subPage.toggle()
		compare(nestedStateComp.sharedValue, 0)

		subPage.destroy()
	}

	// A hidden entry must not construct its delegate — that is the whole point of the
	// model, and nothing else in this file checks it.
	function test_hiddenEntryNeverConstructsItsDelegate() {
		compare(builtComp.rowVisible, false)
		tryCompare(modelG, "count", 0)
		compare(root.delegatesBuilt, 0)

		builtComp.rowVisible = true
		tryCompare(modelG, "count", 1)
		tryCompare(root, "delegatesBuilt", 1)
		verify(findChild(viewG, "G1") !== null)

		// Restore the original state.
		builtComp.rowVisible = false
	}

	// Hiding an entry must release and destroy the delegate it built, not merely cull
	// it. release() returning Destroyed is what makes the delegate's own lifetime
	// observable, so the destruction has to be asserted, not assumed.
	function test_hidingAnEntryDestroysItsDelegate() {
		builtComp.rowVisible = true
		tryCompare(modelG, "count", 1)
		tryCompare(root, "delegatesBuilt", 1)

		const destroyedBefore = root.delegatesDestroyed
		builtComp.rowVisible = false
		tryCompare(modelG, "count", 0)
		tryCompare(root, "delegatesDestroyed", destroyedBefore + 1)
		verify(findChild(viewG, "G1") === null)
	}

	// Default showAccessLevel is User, so only user-level rows should be shown when the access
	// level is unknown. If the access level is known, then only rows that match the access level
	// should be shown.
	function test_userAccessLevelChanges() {
		compare(modelH.count, 1)
		compare(viewH.count, 1)
		tryCompare(root, "userDelegatesBuilt", 1)
		tryCompare(root, "serviceDelegatesBuilt", 0)
		verify(findChild(viewH, "HUser") !== null)
		verify(findChild(viewH, "HService") === null)

		// Change to Service access; both delegates should now be visible.
		MockManager.setValue("com.victronenergy.settings/Settings/System/AccessLevel", VenusOS.User_AccessType_Service)
		tryCompare(root, "userDelegatesBuilt", 1)
		tryCompare(root, "serviceDelegatesBuilt", 1)
		verify(findChild(viewH, "HUser") !== null)
		verify(findChild(viewH, "HService") !== null)

		// Change to User access; the second delegate should be hidden and destroyed.
		MockManager.setValue("com.victronenergy.settings/Settings/System/AccessLevel", VenusOS.User_AccessType_User)
		tryCompare(root, "userDelegatesDestroyed", 0)
		tryCompare(root, "serviceDelegatesDestroyed", 1)
		verify(findChild(viewH, "HUser") !== null)
		verify(findChild(viewH, "HService") === null)

		// Change the first delegate to Service access; it should be hidden and destroyed.
		userLevelComp.showAccessLevel = VenusOS.User_AccessType_Service
		tryCompare(root, "userDelegatesDestroyed", 1)
		tryCompare(root, "serviceDelegatesDestroyed", 1)
		verify(findChild(viewH, "HUser") === null)
		verify(findChild(viewH, "HService") === null)

		// Set the access level back to undefined (i.e. unknown) and restore the original User
		// access for the first delegate; only the first delegate should be visible.
		userLevelComp.showAccessLevel = VenusOS.User_AccessType_User
		MockManager.setValue("com.victronenergy.settings/Settings/System/AccessLevel", undefined)
		tryCompare(root, "userDelegatesBuilt", 2)
		tryCompare(root, "serviceDelegatesBuilt", 1)
		verify(findChild(viewH, "HUser") !== null)
		verify(findChild(viewH, "HService") === null)
	}

	// A Service-only row must be omitted without constructing its delegate when the
	// current access level is unknown or only User.
	function test_serviceAccessLevelRowIsOmittedWithoutConstructing() {
		compare(serviceLevelComp.effectiveVisible, false)
		compare(modelH.count, 1)
		compare(root.serviceDelegatesBuilt, 0)
		verify(findChild(viewH, "HService") === null)
	}

	// completeCreate() can hide this same entry from Component.onCompleted.
	// The model must destroy that delegate without publishing createdItem for a
	// row that is no longer in visibleEntries.
	function test_completedHidingOwnEntryDoesNotPublishTheDelegate() {
		tryCompare(modelJ, "count", 1)
		tryCompare(root, "selfHideBuilt", 1)
		tryCompare(root, "selfHideDestroyed", 1)
		tryVerify(function() { return findChild(viewJ, "JKeep") !== null })
		tryVerify(function() { return findChild(viewJ, "JHide") === null })
	}

	// A constrained ListView must not construct every effective row. Off-screen
	// delegates are built on scroll and released when they leave the viewport.
	function test_offScreenDelegatesAreNotBuiltUntilScrolledIntoView() {
		compare(modelK.count, 10)
		compare(viewK.count, 10)

		viewK.forceLayout()
		waitForRendering(viewK)
		tryVerify(function() { return listDelegate(viewK, "K0") !== null })
		verify(listDelegate(viewK, "K9") === null)
		verify(root.viewportDelegatesBuilt > 0)
		verify(root.viewportDelegatesBuilt < 10)

		const builtBeforeScroll = root.viewportDelegatesBuilt
		const destroyedBeforeScroll = root.viewportDelegatesDestroyed

		viewK.positionViewAtIndex(9, ListView.End)
		viewK.forceLayout()
		waitForRendering(viewK)

		tryVerify(function() { return listDelegate(viewK, "K9") !== null })
		tryVerify(function() { return listDelegate(viewK, "K0") === null })
		verify(root.viewportDelegatesBuilt > builtBeforeScroll)
		verify(root.viewportDelegatesDestroyed > destroyedBeforeScroll)

		viewK.positionViewAtIndex(0, ListView.Beginning)
		viewK.forceLayout()
		waitForRendering(viewK)

		tryVerify(function() { return listDelegate(viewK, "K0") !== null })
		tryVerify(function() { return listDelegate(viewK, "K9") === null })
	}
}
