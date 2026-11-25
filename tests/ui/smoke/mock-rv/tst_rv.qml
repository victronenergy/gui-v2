/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS
import Victron.Mock
import Victron.UiTest

/*
	Captures the RV illustration in each of its states.
*/
UiTestCase {
	id: root

	window: Global.main

	CamperPageConfig {
		id: pageConfig
	}

	function _pageNames() {
		const pages = Global.mainView.navBar.pages
		const names = []
		for (let i = 0; i < pages.length; ++i) {
			names.push(pages[i].url.split("/").pop())
		}
		return names
	}

	function initTestCase() {
		// RV is the site page: it takes the Boat page's place, even when the Boat page is enabled.
		addStep(UiTestStep.Invoke, { callable: ()=> { MockManager.setValue(Services.settings.serviceUid + "/Settings/Gui/ElectricPropulsionUI/Enabled", 1) } })
		addStep(UiTestStep.Invoke, { callable: ()=> { return root._pageNames()[0] === "CamperPage.qml" && root._pageNames().indexOf("BoatPage.qml") < 0 } })
		// Selecting another illustration brings the Boat page back in the same place, and back again.
		addStep(UiTestStep.Invoke, { callable: ()=> { MockManager.setValue(Services.settings.serviceUid + "/Settings/Gui/CustomIllustration", 0) } })
		addStep(UiTestStep.WaitUntil, { callable: ()=> { return root._pageNames()[0] === "BoatPage.qml" && root._pageNames().indexOf("CamperPage.qml") < 0 } })
		addStep(UiTestStep.Invoke, { callable: ()=> { MockManager.setValue(Services.settings.serviceUid + "/Settings/Gui/CustomIllustration", 1) } })
		addStep(UiTestStep.WaitUntil, { callable: ()=> { return root._pageNames()[0] === "CamperPage.qml" && root._pageNames().indexOf("BoatPage.qml") < 0 } })
		// A Boat start page opens the RV page, which has taken its place, and is listed as RV.
		addStep(UiTestStep.Invoke, { callable: ()=> { return Services.settings.startPageConfiguration.options[0].display === "RV" } })
		addStep(UiTestStep.Invoke, { callable: ()=> { MockManager.setValue(Services.settings.serviceUid + "/Settings/Gui2/StartPageName", JSON.stringify({ main: { page: "BoatPage.qml", properties: {} }, stack: [] })) } })
		addStep(UiTestStep.Invoke, { callable: ()=> { Global.mainView.navBar.setCurrentPage("BriefPage.qml"); Global.pageManager.goToStartPage() } })
		addStep(UiTestStep.WaitUntil, { callable: ()=> { return !Global.mainView.animating && Global.mainView.navBar.getCurrentPageUrl().endsWith("/CamperPage.qml") } })
		addStep(UiTestStep.Invoke, { callable: ()=> { MockManager.setValue(Services.settings.serviceUid + "/Settings/Gui2/StartPageName", "") } })
		addStep(UiTestStep.Invoke, { callable: ()=> { MockManager.setValue(Services.settings.serviceUid + "/Settings/Gui/ElectricPropulsionUI/Enabled", 0) } })
		addStep(UiTestStep.Invoke, { callable: ()=> { return mouseClick(findClickableChild(findItem(Global.mainView, { text: "RV" }))) } })
		addStep(UiTestStep.WaitUntil, { callable: ()=> { return !Global.mainView.animating } })
		runSteps()
	}

	function test_states() {
		for (let i = 0; i < pageConfig.configCount(); ++i) {
			addStep(UiTestStep.Invoke, { callable: ()=> { return !!pageConfig.loadConfig(i) } })
			// The AC and DC measurements only update once per second.
			addStep(UiTestStep.Wait, { timeout: 2000 })
			addStep(UiTestStep.CaptureAndCompare, { imageName: "rv_state_" + i })
		}
		runSteps()
	}
}
