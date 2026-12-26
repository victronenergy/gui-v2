/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS

// Tests the installer's status-bar button and the dialog it opens.
//
// The tests set the details on the mock backend, at the paths where venus-extension-manager publishes
// them. A stand-in for MainView gives the status bars the page that is shown.
TestCase {
	id: root

	property var initialMain
	property var initialMainView
	property var initialPageManager
	property bool initialAllPagesLoaded
	property var initialDialogLayer
	property int initialScreenSize
	property int initialColorScheme
	property DialogLayer dialogLayer

	readonly property string installerServiceUid: BackendConnection.serviceUidForType("extensionmanager")
	// White logos: a 40 x 10 PNG image, a 400 x 100 PNG image, and a 300 x 30 SVG image.
	readonly property string smallPngLogo: "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACgAAAAKCAYAAADGmhxQAAAAG0lEQVR42mP4P8gBw6gDRx046sBRB446cHADAMS2Ohven/rcAAAAAElFTkSuQmCC"
	readonly property string largePngLogo: "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAZAAAABkCAYAAACoy2Z3AAABNElEQVR42u3VMQ0AAAzDsPIn3XKYtM+GkCcpABxEAgAMBAADAcBAADAQADAQAAwEAAMBwEAAMBAAMBAADAQAAwHAQAAwEAAwEAAMBAADAcBAADAQADAQAAwEAAMBwEAAMBAAMBAADAQAAwHAQAAwEAAwEAAMBAADAcBAADAQADAQAAwEAAMBwEAAwEAAMBAADAQAAwHAQADAQAAwEAAMBAADAcBAAMBAADAQAAwEAAMBwEAAwEAAMBAADAQAAwHAQADAQAAwEAAMBAADAcBAAMBAADAQAAwEAAMBwEAAwEAAMBAADAQAAwHAQADAQAAwEAAMBAADAQADAcBAADAQAAwEAAMBAAMBwEAAMBAADAQAAwEAAwHAQAAwEAAMBAADAQADAcBAADAQAAwEAAMBAAMB4McA/0qzc5t2sBoAAAAASUVORK5CYII="
	readonly property string svgLogo: "data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIzMDAiIGhlaWdodD0iMzAiIHZpZXdCb3g9IjAgMCAzMDAgMzAiPjxyZWN0IHdpZHRoPSIzMDAiIGhlaWdodD0iMzAiIGZpbGw9IiNmZmZmZmYiLz48L3N2Zz4="
	readonly property string briefPageUrl: "qrc:/qt/qml/Victron/VenusOS/pages/BriefPage.qml"

	name: "InstallerInformationTest"
	when: windowShown
	// TestCase is invisible, so a child cannot take active focus. The key tests need that, and a
	// dialog opens only in a visible window.
	visible: true
	width: 1100
	height: 900

	// Stands in for MainView: the properties that the status bars and pages use. The page that is
	// shown is the main page in the swipe view, and is Brief unless a test sets another URL. It has
	// a title.
	QtObject {
		id: mockMainView

		property bool cardsActive
		property bool notificationButtonsEnabled
		property bool allowPageAnimations
		readonly property QtObject currentPage: mockPage
		readonly property QtObject swipeView: QtObject {
			readonly property QtObject currentItem: mockPage
		}

		// Stands in for MainView.cardsLoader, with the same quick access model.
		readonly property QtObject cardsLoader: QtObject {
			readonly property CombinedListModel quickAccessModel: CombinedListModel {
				firstModel: ListModel {
					ListElement { buttonId: "control"; url: "ControlCardsPage.qml"; icon: "qrc:/images/icon_controls_off_32.svg"; iconActive: "qrc:/images/icon_controls_on_32.svg" }
					ListElement { buttonId: "aux"; url: "AuxCardsPage.qml"; icon: "qrc:/images/icon_smartswitch_off_32.svg"; iconActive: "qrc:/images/icon_smartswitch_on_32.svg" }
				}
				secondModel: GuiPluginIntegrationModel {
					type: GuiPluginLoader.QuickAccessPane
				}
			}

			function show(name, url) {
				mockMainView.cardsActive = true
			}

			function hide() {
				mockMainView.cardsActive = false
			}
		}
	}

	// Stands in for PageManager. The quick access buttons are only enabled while the UI is
	// interactive.
	QtObject {
		id: mockPageManager

		property int interactivity: VenusOS.PageManager_InteractionMode_Interactive
	}

	QtObject {
		id: mockPage

		property string url: root.briefPageUrl
		readonly property string title: "Page title"
	}

	Component {
		id: dialogLayerComponent

		DialogLayer {}
	}

	Component {
		id: pageComponent

		Page {}
	}

	// Each status bar has its own page stack, which is destroyed with it.
	Component {
		id: landscapeComponent

		Item {
			readonly property alias pageStack: pageStack

			StatusBar_Landscape {
				pageStack: pageStack
			}

			PageStack {
				id: pageStack
			}
		}
	}

	Component {
		id: portraitComponent

		Item {
			readonly property alias pageStack: pageStack

			StatusBar_Portrait {
				pageStack: pageStack
			}

			PageStack {
				id: pageStack
			}
		}
	}

	Component {
		id: installerButtonComponent

		InstallerButton {}
	}

	Component {
		id: installerDialogComponent

		InstallerDialog {}
	}

	Component {
		id: signalSpyComponent

		SignalSpy {}
	}

	// Victron's colors, which Main.qml gives the Theme. Without them, the background colors are all
	// black.
	VictronBranding {
		id: victronBranding
	}

	function initTestCase() {
		Theme.addBranding(victronBranding)
		root.initialMain = Global.main
		root.initialMainView = Global.mainView
		root.initialPageManager = Global.pageManager
		root.initialAllPagesLoaded = Global.allPagesLoaded
		root.initialDialogLayer = Global.dialogLayer
		root.initialScreenSize = Theme.screenSize
		root.initialColorScheme = Theme.colorScheme
		// The test's window stands in for the application window.
		Global.main = root.Window.window
		Global.mainView = mockMainView
		Global.pageManager = mockPageManager
		// The quick access buttons are only shown once the pages are loaded.
		Global.allPagesLoaded = true
		root.dialogLayer = dialogLayerComponent.createObject(root)
		Global.dialogLayer = root.dialogLayer

		tryVerify(function() { return Services.ready && Services.installerInformation !== null }, 20000)
		// Unit tests do not load a mock configuration, so the access level is unset, and
		// canAccess() is false. The rows of the list of details in portrait need User access to be
		// shown.
		MockManager.setValue("mock/com.victronenergy.settings/Settings/System/AccessLevel",
				VenusOS.User_AccessType_User)
		tryVerify(function() { return Services.settings.canAccess(VenusOS.User_AccessType_User) }, 20000)
	}

	function cleanupTestCase() {
		Global.main = root.initialMain
		Global.mainView = root.initialMainView
		Global.pageManager = root.initialPageManager
		Global.allPagesLoaded = root.initialAllPagesLoaded
		Global.dialogLayer = root.initialDialogLayer
		Theme.screenSize = root.initialScreenSize
		Theme.colorScheme = root.initialColorScheme
	}

	function cleanup() {
		Global.keyNavigationEnabled = false
		// Clear the layer's reference first. Changing the screen size also destroys the open dialog.
		if (dialogLayer.currentDialog) {
			const dialog = dialogLayer.currentDialog
			dialogLayer.currentDialog = null
			dialog.destroy()
		}
		// Clear the values instead of removing the service: removing it destroys the items that
		// Services.installerInformation reads, which then ignores any later values.
		// Clear them before the screen size changes, so that a dialog that is not yet destroyed
		// does not load a QR code for the website when it changes from portrait to landscape.
		setInstallerInformation({ CompanyName: "", ContactName: "", ContactEmail: "", CompanySite: "",
				Telephone: "", Logo: "" })
		tryCompare(Services.installerInformation, "valid", false)
		tryCompare(Services.installerInformation, "companySite", "")
		mockPage.url = root.briefPageUrl
		Theme.screenSize = root.initialScreenSize
		Theme.colorScheme = root.initialColorScheme
	}

	// cleanup() clears the values this sets.
	function setInstallerInformation(details) {
		for (const name in details) {
			MockManager.setValue(root.installerServiceUid + "/InstallerInformation/" + name, details[name])
		}
	}

	function setValidInstallerInformation(details) {
		setInstallerInformation(Object.assign({ CompanyName: "Installer Co", Logo: root.smallPngLogo }, details))
		tryCompare(Services.installerInformation, "valid", true)
	}

	// Returns the first item for which match() is true: item, or an item inside it.
	function findItem(item, match) {
		if (!item) {
			return null
		}
		if (match(item)) {
			return item
		}
		for (let i = 0; i < item.children.length; ++i) {
			const found = findItem(item.children[i], match)
			if (found) {
				return found
			}
		}
		return null
	}

	function findNamed(item, objectName) {
		return findItem(item, child => child.objectName === objectName)
	}

	// The x of the item in the status bar's coordinates. The Controls button is in the row of quick
	// access buttons, so its own x is relative to that row.
	function barX(item, installer) {
		return item.mapToItem(installer.parent, 0, 0).x
	}

	// Returns the page stack, the installer's button, the Controls button and, in portrait, the page's title.
	function createStatusBar(layout) {
		const holder = createTemporaryObject(layout === "portrait" ? portraitComponent : landscapeComponent, root)
		verify(holder !== null)
		const installer = findItem(holder, child => child instanceof InstallerButton)
		verify(installer !== null, "Cannot find the installer button")
		const controls = findItem(holder, child => child instanceof StatusBarButton
				&& String(child.icon.source).endsWith("/icon_controls_off_32.svg"))
		verify(controls !== null, "Cannot find the Controls button")
		const title = findItem(holder, child => child.text === mockMainView.currentPage.title)
		verify(layout !== "portrait" || title !== null, "Cannot find the page's title")
		return { pageStack: holder.pageStack, installer: installer, controls: controls, title: title }
	}

	function test_valid_data() {
		return [
			{ tag: "no company name", missing: "CompanyName" },
			{ tag: "no logo", missing: "Logo" },
		]
	}

	// The installer's details are valid only while the company name and the logo are both set.
	function test_valid(data) {
		const details = { CompanyName: "Installer Co", Logo: root.smallPngLogo, ContactName: "Jo Example" }
		const missingValue = details[data.missing]
		delete details[data.missing]
		setInstallerInformation(details)
		tryCompare(Services.installerInformation, "contactName", "Jo Example")
		verify(!Services.installerInformation.valid)

		setInstallerInformation({ [data.missing]: missingValue })
		tryCompare(Services.installerInformation, "valid", true)
	}

	function test_statusBarButton_data() {
		return [
			{ tag: "landscape", layout: "landscape", screen: Theme.FiveInch },
			{ tag: "portrait", layout: "portrait", screen: Theme.Portrait },
		]
	}

	// On the Brief page, the status bar shows the installer's button while the details are available and no page is open.
	function test_statusBarButton(data) {
		Theme.screenSize = data.screen
		const bar = createStatusBar(data.layout)
		const installer = bar.installer
		const controls = bar.controls
		const portrait = data.layout === "portrait"
		verify(!installer.visible)
		if (portrait) {
			verify(bar.title.visible)
		} else {
			compare(controls.leftInset, Theme.geometry_statusBar_horizontalMargin)
		}
		// A Row places its items on its next polish.
		verify(waitForPolish(controls.parent))
		const controlsX = barX(controls, installer)
		const quickAccess = findItem(installer.parent, child => child instanceof QuickAccessView)
		const quickAccessRight = barX(quickAccess, installer) + quickAccess.width

		setValidInstallerInformation({})
		tryVerify(function() { return installer.visible })
		compare(String(findNamed(installer, "installerLogo").source), root.smallPngLogo)
		verify(waitForPolish(controls.parent))
		compare(installer.x, 0)
		compare(installer.leftInset, Theme.geometry_statusBar_horizontalMargin)
		if (portrait) {
			verify(!bar.title.visible)
			compare(barX(controls, installer), controlsX)
		} else {
			compare(barX(controls, installer), installer.x + installer.width)
			compare(controls.leftInset, 0)
			// The quick access view narrows, so that its buttons cannot overlap the clock.
			fuzzyCompare(barX(quickAccess, installer) + quickAccess.width, quickAccessRight, 0.5)
		}

		setInstallerInformation({ CompanyName: "" })
		tryVerify(function() { return !installer.visible })
		if (portrait) {
			verify(bar.title.visible)
		} else {
			compare(controls.leftInset, Theme.geometry_statusBar_horizontalMargin)
		}

		setInstallerInformation({ CompanyName: "Installer Co" })
		tryVerify(function() { return installer.visible })
		bar.pageStack.pushPage(pageComponent, {})
		tryVerify(function() { return !installer.visible }, 5000, "The button is shown while a page is open")
	}

	function test_statusBarButtonPages_data() {
		const pages = [
			{ name: "Boat", url: "qrc:/qt/qml/Victron/Boat/BoatPage.qml", landscape: true, portrait: false },
			{ name: "Brief", url: root.briefPageUrl, landscape: true, portrait: true },
			{ name: "Overview", url: "qrc:/qt/qml/Victron/VenusOS/pages/OverviewPage.qml", landscape: true, portrait: false },
			{ name: "Levels", url: "qrc:/qt/qml/Victron/VenusOS/pages/LevelsPage.qml", landscape: true, portrait: false },
			{ name: "Notifications", url: "qrc:/qt/qml/Victron/VenusOS/pages/NotificationsPage.qml", landscape: true, portrait: false },
			{ name: "Settings", url: "qrc:/qt/qml/Victron/VenusOS/pages/SettingsPage.qml", landscape: true, portrait: false },
			{ name: "a plugin's BriefPage.qml", url: "qrc:/ExampleCo.Pages/BriefPage.qml", landscape: true, portrait: false },
		]
		const rows = []
		for (const layout of [ "landscape", "portrait" ]) {
			for (const page of pages) {
				rows.push({ tag: layout + ", " + page.name, layout: layout,
						screen: layout === "portrait" ? Theme.Portrait : Theme.FiveInch,
						url: page.url, shown: page[layout] })
			}
		}
		return rows
	}

	// While the details are available, landscape shows the button on every main page, portrait shows the button only on Brief, and portrait shows the page title on the other main pages.
	function test_statusBarButtonPages(data) {
		Theme.screenSize = data.screen
		mockPage.url = data.url
		const bar = createStatusBar(data.layout)
		setValidInstallerInformation({})
		compare(bar.installer.visible, data.shown)
		if (data.layout === "portrait") {
			compare(bar.title.visible, !data.shown)
		}

		mockPage.url = root.briefPageUrl
		verify(bar.installer.visible)
	}

	function test_statusBarButtonOpensDialog() {
		setValidInstallerInformation({})
		const bar = createStatusBar("landscape")
		tryVerify(function() { return bar.installer.visible })

		mouseClick(bar.installer)
		tryVerify(function() { return dialogLayer.currentDialog !== null }, 5000, "The dialog did not open")
		compare(findNamed(dialogLayer.currentDialog.contentItem, "companyName").text, "Installer Co")
	}

	// In landscape, Left and Right move between the buttons, Space opens and closes the dialog, and Up stays on Close.
	function test_statusBarKeyNavigation() {
		Global.keyNavigationEnabled = true
		setValidInstallerInformation({})
		const bar = createStatusBar("landscape")
		tryVerify(function() { return bar.installer.visible })

		bar.installer.forceActiveFocus()
		keyClick(Qt.Key_Right)
		tryVerify(function() { return bar.controls.activeFocus }, 5000, "Focus did not move to the Controls button")
		keyClick(Qt.Key_Left)
		tryVerify(function() { return bar.installer.activeFocus }, 5000, "Focus did not move back to the installer button")

		keyClick(Qt.Key_Space)
		tryVerify(function() { return dialogLayer.currentDialog !== null }, 5000, "The dialog did not open")
		const dialog = dialogLayer.currentDialog
		tryVerify(function() { return dialog.acceptButton.activeFocus }, 5000, "Close did not take focus")
		keyClick(Qt.Key_Up)
		verify(dialog.acceptButton.activeFocus, "Up moved the focus from Close")
		keyClick(Qt.Key_Space)
		tryVerify(function() { return !dialog.visible }, 5000, "Close did not close the dialog")
	}

	// In portrait, Left and Right move between the installer button and the Controls button.
	function test_portraitStatusBarKeyNavigation() {
		Global.keyNavigationEnabled = true
		Theme.screenSize = Theme.Portrait
		setValidInstallerInformation({})
		const bar = createStatusBar("portrait")
		tryVerify(function() { return bar.installer.visible })

		bar.installer.forceActiveFocus()
		keyClick(Qt.Key_Right)
		tryVerify(function() { return bar.controls.activeFocus }, 5000, "Focus did not move to the Controls button")
		keyClick(Qt.Key_Left)
		tryVerify(function() { return bar.installer.activeFocus }, 5000, "Focus did not move back to the installer button")
	}

	function test_installerLogoSize_data() {
		return [
			// A PNG image that fits is not scaled up.
			{ tag: "small PNG", screen: Theme.FiveInch, image: root.smallPngLogo,
				imageWidth: 40, imageHeight: 10, scalable: false },
			{ tag: "large PNG", screen: Theme.FiveInch, image: root.largePngLogo,
				imageWidth: 400, imageHeight: 100, scalable: false },
			// An SVG image is drawn as large as fits.
			{ tag: "SVG", screen: Theme.SevenInch, image: root.svgLogo,
				imageWidth: 300, imageHeight: 30, scalable: true },
			{ tag: "large PNG in portrait", screen: Theme.Portrait, image: root.largePngLogo,
				imageWidth: 400, imageHeight: 100, scalable: false },
		]
	}

	// The logo fits in its maximum size, keeps its shape, is not enlarged when it is a PNG, and is centered like a status-bar icon.
	function test_installerLogoSize(data) {
		Theme.screenSize = data.screen
		setInstallerInformation({ Logo: data.image })
		// Different insets on each side, so that the logo is only centered if they are allowed for.
		const installer = createTemporaryObject(installerButtonComponent, root, {
			leftInset: Theme.geometry_statusBar_horizontalMargin,
			bottomInset: Theme.geometry_statusBar_spacing,
		})
		verify(installer !== null)
		const logo = findNamed(installer, "installerLogo")
		tryCompare(logo, "status", Image.Ready)

		const scale = Math.min(Theme.geometry_statusBar_installerLogo_maximumWidth / data.imageWidth,
				Theme.geometry_statusBar_installerLogo_maximumHeight / data.imageHeight,
				data.scalable ? Infinity : 1)
		fuzzyCompare(logo.width, data.imageWidth * scale, 0.01)
		fuzzyCompare(logo.height, data.imageHeight * scale, 0.01)

		const backgroundWidth = installer.width - installer.leftInset - installer.rightInset
		fuzzyCompare(backgroundWidth - logo.width,
				Theme.geometry_statusBar_button_height - Theme.geometry_icon_size_medium, 0.01)
		const logoCenter = logo.mapToItem(installer, logo.width / 2, logo.height / 2)
		fuzzyCompare(logoCenter.x, installer.leftInset + backgroundWidth / 2, 0.5)
		fuzzyCompare(logoCenter.y, installer.topInset
				+ (installer.height - installer.topInset - installer.bottomInset) / 2, 0.5)
	}

	function test_installerLogoColors_data() {
		return [
			{ tag: "dark", colorScheme: Theme.Dark, inverted: false },
			{ tag: "light", colorScheme: Theme.Light, inverted: true },
		]
	}

	// The logo's lightness is inverted only in the Light color scheme. The drawn colors are not checked, because the offscreen test renderer does not run shaders.
	function test_installerLogoColors(data) {
		Theme.colorScheme = data.colorScheme
		setInstallerInformation({ CompanyName: "Installer Co", Logo: root.smallPngLogo })
		const installer = createTemporaryObject(installerButtonComponent, root)
		verify(installer !== null)
		const logo = findNamed(installer, "installerLogo")
		tryCompare(logo, "status", Image.Ready)
		compare(logo.layer.enabled, data.inverted)
	}

	// The layer texture follows the window scale. The loaded image follows it too, but is never
	// loaded at less than the maximum height, so scaling the window content down does not shrink
	// the logo's own size.
	function test_installerLogoSourceSize() {
		const previousScale = Global.scalingRatio
		Global.scalingRatio = 1
		try {
			setInstallerInformation({ Logo: root.svgLogo })
			const installer = createTemporaryObject(installerButtonComponent, root)
			verify(installer !== null)
			const logo = findNamed(installer, "installerLogo")
			tryCompare(logo, "status", Image.Ready)
			const image = findNamed(logo, "installerLogoImage")
			const ratioAtOne = logo.screenPixelRatio
			const heightAtOne = logo.height
			compare(image.sourceSize.height, Math.round(logo.maximumHeight * ratioAtOne))
			compare(logo.layer.textureSize.width, Math.round(logo.width * ratioAtOne))
			compare(logo.layer.textureSize.height, Math.round(logo.height * ratioAtOne))

			Global.scalingRatio = 2
			tryCompare(logo, "screenPixelRatio", ratioAtOne * 2)
			compare(image.sourceSize.height, Math.round(logo.maximumHeight * logo.screenPixelRatio))
			compare(logo.layer.textureSize.width, Math.round(logo.width * logo.screenPixelRatio))
			compare(logo.layer.textureSize.height, Math.round(logo.height * logo.screenPixelRatio))

			Global.scalingRatio = 0.5
			tryCompare(logo, "screenPixelRatio", ratioAtOne * 0.5)
			compare(image.sourceSize.height,
					Math.round(logo.maximumHeight * Math.max(1, logo.screenPixelRatio)))
			tryCompare(logo, "status", Image.Ready)
			tryCompare(logo, "height", heightAtOne)
			compare(logo.layer.textureSize.width, Math.round(logo.width * logo.screenPixelRatio))
			compare(logo.layer.textureSize.height, Math.round(logo.height * logo.screenPixelRatio))
		} finally {
			Global.scalingRatio = previousScale
		}
	}

	function test_installerDialogOmitsEmptyDetails_data() {
		return test_installerDialogDetails_data()
	}

	// The details that are not set are left out, and so is the QR code without a website.
	function test_installerDialogOmitsEmptyDetails(data) {
		Theme.screenSize = data.screen
		setValidInstallerInformation({ CompanyName: "Minimal Co" })
		const dialog = dialogLayer.open(installerDialogComponent)
		compare(findNamed(dialog.contentItem, "companyName").text, "Minimal Co")
		for (const name of [ "contactValue", "telephoneValue", "emailValue", "websiteValue", "detailsList" ]) {
			verify(!findNamed(dialog.contentItem, name)?.visible, name + " is shown")
		}
		verify(findNamed(dialog.contentItem, "websiteQr") === null)
		tryCompare(findNamed(dialog.contentItem, "installerLogo"), "status", Image.Ready)
	}

	function test_installerDialogDetails_data() {
		return [
			{ tag: "landscape", screen: Theme.FiveInch, portrait: false },
			{ tag: "portrait", screen: Theme.Portrait, portrait: true },
		]
	}

	// Landscape shows the details beside a QR code, and portrait shows them as a list with no QR code.
	function test_installerDialogDetails(data) {
		// Unit tests do not register the QZXing image provider. Qt lowercases the provider id in the warning.
		if (!data.portrait) {
			ignoreWarning(/Invalid image provider: image:\/\/qzxing\//)
		}
		Theme.screenSize = data.screen
		const details = {
			CompanyName: "Installer Co",
			ContactName: "Jo Example",
			ContactEmail: "support@example.com",
			CompanySite: "https://example.com/path?q=1",
			Telephone: "+31 36 535 97 00",
			Logo: root.svgLogo,
		}
		setInstallerInformation(details)
		tryCompare(Services.installerInformation, "companySite", details.CompanySite)
		const dialog = dialogLayer.open(installerDialogComponent)

		const companyName = findNamed(dialog.contentItem, "companyName")
		compare(companyName.text, details.CompanyName)
		verify(companyName.visible)
		const logo = findNamed(dialog.contentItem, "installerLogo")
		tryCompare(logo, "status", Image.Ready)
		verify(logo.width <= Theme.geometry_installerDialog_logo_maximumWidth)
		verify(logo.height <= Theme.geometry_installerDialog_logo_maximumHeight)

		const labels = {
			contactValue: details.ContactName,
			telephoneValue: details.Telephone,
			emailValue: details.ContactEmail,
			websiteValue: details.CompanySite,
		}
		const rows = {
			contactItem: details.ContactName,
			telephoneItem: details.Telephone,
			emailItem: details.ContactEmail,
			websiteTextItem: details.CompanySite,
		}
		if (data.portrait) {
			verify(findNamed(dialog.contentItem, "detailsList").visible, "The list of details is not shown")
			const companyNameX = companyName.mapToItem(dialog.contentItem, 0, 0).x
			for (const name in rows) {
				const row = findNamed(dialog.contentItem, name)
				compare(row.secondaryText, rows[name])
				verify(row.visible, name + " is not shown")
				verify(row.background.visible, name + " has no background")
				compare(row.background.mapToItem(dialog.contentItem, 0, 0).x, companyNameX,
						name + " background does not line up with the company name")
				verify(!Qt.colorEqual(row.background.color, dialog.background.color),
						name + " has the dialog's background color")
			}
			verify(!findNamed(dialog.contentItem, "websiteLinkItem").visible, "The website is a link")
			for (const name in labels) {
				verify(!findNamed(dialog.contentItem, name)?.visible, name + " is shown")
			}
			verify(findNamed(dialog.contentItem, "websiteQr") === null, "The QR code is shown")
			return
		}

		const logoPos = logo.mapToItem(dialog.background, 0, 0)
		const spaceBesideLogo = logoPos.x
		const spaceAboveLogo = logoPos.y
		compare(spaceAboveLogo, spaceBesideLogo / 2)
		verify(!findNamed(dialog.contentItem, "detailsList")?.visible, "The list of details is shown")
		for (const name in labels) {
			const label = findNamed(dialog.contentItem, name)
			compare(label.text, labels[name])
			verify(label.visible, name + " is not shown")
		}
		verify(!findNamed(dialog.contentItem, "websiteLink").enabled, "The website is a link")

		let detailsColumn = null
		let qr = null
		tryVerify(function() {
			detailsColumn = findNamed(dialog.contentItem, "details")
			qr = findNamed(dialog.contentItem, "websiteQr")
			return detailsColumn !== null && qr !== null && qr.visible
		}, 5000, "The QR code was not shown")
		compare(findItem(qr, child => child instanceof QrCode).text, details.CompanySite)
		const detailsPos = detailsColumn.mapToItem(dialog.contentItem, 0, 0)
		const qrPos = qr.mapToItem(dialog.contentItem, 0, 0)
		verify(qrPos.x >= detailsPos.x + detailsColumn.width - 1)
	}

	function test_installerDialogWidth_data() {
		return [
			{ tag: "5-inch, QR code", screen: Theme.FiveInch, site: "https://example.com", websiteIsLink: false,
				width: 624, detailsWidth: 336 },
			{ tag: "5-inch, website link", screen: Theme.FiveInch, site: "https://example.com", websiteIsLink: true,
				width: 624, detailsWidth: 496 },
			{ tag: "5-inch, no website", screen: Theme.FiveInch, site: "", websiteIsLink: false,
				width: 624, detailsWidth: 496 },
			{ tag: "7-inch, QR code", screen: Theme.SevenInch, site: "https://example.com", websiteIsLink: false,
				width: 624, detailsWidth: 336 },
			{ tag: "7-inch, website link", screen: Theme.SevenInch, site: "https://example.com", websiteIsLink: true,
				width: 624, detailsWidth: 496 },
			{ tag: "7-inch, no website", screen: Theme.SevenInch, site: "", websiteIsLink: false,
				width: 624, detailsWidth: 496 },
		]
	}

	// In landscape, the dialog is as wide as other dialogs, with or without a QR code. The details
	// take the width that the QR code does not use.
	function test_installerDialogWidth(data) {
		const showsQrCode = data.site.length > 0 && !data.websiteIsLink
		if (showsQrCode) {
			// Unit tests do not register the QZXing image provider.
			ignoreWarning(/Invalid image provider: image:\/\/qzxing\//)
		}
		Theme.screenSize = data.screen
		setValidInstallerInformation({ CompanySite: data.site })
		tryCompare(Services.installerInformation, "companySite", data.site)
		const dialog = dialogLayer.open(installerDialogComponent, { websiteIsLink: data.websiteIsLink })
		if (showsQrCode) {
			tryVerify(function() {
				const qr = findNamed(dialog.contentItem, "websiteQr")
				return qr !== null && qr.visible
			}, 5000, "The QR code was not shown")
		} else {
			verify(findNamed(dialog.contentItem, "websiteQr") === null, "The QR code is shown")
		}
		tryCompare(dialog, "width", data.width)
		tryCompare(findNamed(dialog.contentItem, "details"), "width", data.detailsWidth)
	}

	function test_installerDialogDetailsList_data() {
		return [
			{ tag: "all", websiteIsLink: false,
				details: { ContactName: "Jo", Telephone: "123", ContactEmail: "jo@example.com", CompanySite: "example.com" },
				rows: [ "contactItem", "telephoneItem", "emailItem", "websiteTextItem" ] },
			{ tag: "phone and website", websiteIsLink: false,
				details: { Telephone: "123", CompanySite: "example.com" },
				rows: [ "telephoneItem", "websiteTextItem" ] },
			{ tag: "contact and email", websiteIsLink: false,
				details: { ContactName: "Jo", ContactEmail: "jo@example.com" },
				rows: [ "contactItem", "emailItem" ] },
			{ tag: "website link", websiteIsLink: true,
				details: { ContactName: "Jo", CompanySite: "example.com" },
				rows: [ "contactItem", "websiteLinkItem" ] },
			{ tag: "website link that cannot open", websiteIsLink: true,
				details: { CompanySite: "mailto:info@example.com" },
				rows: [ "websiteTextItem" ] },
		]
	}

	// In portrait, the list shows only the details that are set, and shows the website as a link only when that link can open it.
	function test_installerDialogDetailsList(data) {
		Theme.screenSize = Theme.Portrait
		setValidInstallerInformation(data.details)
		const site = data.details.CompanySite ?? ""
		tryCompare(Services.installerInformation, "companySite", site)
		const dialog = dialogLayer.open(installerDialogComponent, { websiteIsLink: data.websiteIsLink })
		const column = findNamed(dialog.contentItem, "contactItem").parent
		const rows = []
		for (let i = 0; i < column.children.length; ++i) {
			const child = column.children[i]
			if (child.visible) {
				rows.push(child.objectName)
			}
		}
		compare(rows, data.rows)

		const linkItem = findNamed(dialog.contentItem, "websiteLinkItem")
		if (linkItem.visible) {
			compare(linkItem.url, dialog.websiteUrl)
			compare(linkItem.mode, VenusOS.ListLink_Mode_LinkButton)
			verify(findItem(linkItem.contentItem, child => child.text === site && child.visible) !== null,
					"The link does not show the website")
			compare(linkItem.caption, "")
		} else if (site.length > 0) {
			compare(findNamed(dialog.contentItem, "websiteTextItem").secondaryText, site)
		}
	}

	function test_installerDialogClose_data() {
		return test_installerDialogDetails_data()
	}

	// Landscape has no title and Close closes the dialog; portrait has a title and an X, and no Close button.
	function test_installerDialogClose(data) {
		Theme.screenSize = data.screen
		setValidInstallerInformation({})
		const dialog = dialogLayer.open(installerDialogComponent)
		tryCompare(dialog, "opened", true)
		let closeButton = dialog.acceptButton
		if (data.portrait) {
			verify(dialog.header.visible, "The title is not shown")
			verify(dialog.title.length > 0)
			verify(findItem(dialog.header, child => child.text === dialog.title && child.visible) !== null,
					"The title is not shown")
			verify(!dialog.footer.visible, "Close is shown")
			closeButton = findItem(dialog.header, child => child instanceof RoundCloseButton)
			verify(closeButton !== null && closeButton.visible, "The X is not shown")
		} else {
			verify(!dialog.header.visible, "The title is shown")
			verify(dialog.footer.visible && dialog.acceptButton.visible, "Close is not shown")
		}
		mouseClick(closeButton)
		tryVerify(function() { return !dialog.visible }, 5000, "The dialog did not close")
	}

	function test_installerDialogWebsiteLink_data() {
		return test_installerDialogDetails_data()
	}

	// On wasm, the website is a link. In landscape, focus moves between Close and the link. In portrait, the link is the last row.
	function test_installerDialogWebsiteLink(data) {
		Global.keyNavigationEnabled = true
		Theme.screenSize = data.screen
		setValidInstallerInformation({ CompanySite: "https://example.com" })
		tryCompare(Services.installerInformation, "companySite", "https://example.com")
		const dialog = dialogLayer.open(installerDialogComponent, { websiteIsLink: true })
		verify(findNamed(dialog.contentItem, "websiteQr") === null, "The QR code is shown")

		if (data.portrait) {
			const linkItem = findNamed(dialog.contentItem, "websiteLinkItem")
			verify(linkItem.visible, "The website is not a link")
			verify(linkItem.clickable, "The link cannot be clicked")
			compare(linkItem.url, "https://example.com")
			compare(linkItem.mode, VenusOS.ListLink_Mode_LinkButton)
			verify(findItem(linkItem.contentItem, child => child.text === "https://example.com" && child.visible) !== null,
					"The link does not show the website")
			verify(!findNamed(dialog.contentItem, "websiteTextItem").visible, "The website is also shown as text")

			tryVerify(function() { return linkItem.activeFocus }, 5000, "The link did not take focus")
			// ListLink has no clicked signal, and outside wasm, opening the link does nothing.
			keyClick(Qt.Key_Space)
			keyClick(Qt.Key_Down)
			verify(linkItem.activeFocus, "Down moved the focus from the last row")
			return
		}

		tryVerify(function() { return dialog.acceptButton.activeFocus }, 5000, "Close did not take focus")
		const link = findNamed(dialog.contentItem, "websiteLink")
		verify(link.enabled, "The website is not a link")
		compare(findNamed(dialog.contentItem, "websiteValue").text, "https://example.com")

		keyClick(Qt.Key_Up)
		verify(link.activeFocus, "Up did not move the focus to the link")
		const clickedSpy = createTemporaryObject(signalSpyComponent, root, { target: link, signalName: "clicked" })
		keyClick(Qt.Key_Space)
		compare(clickedSpy.count, 1)
		keyClick(Qt.Key_Down)
		verify(dialog.acceptButton.activeFocus, "Down did not move the focus to Close")
	}

	function test_installerDialogWebsiteUrl_data() {
		return [
			{ tag: "https", site: "https://example.com/path?q=1", url: "https://example.com/path?q=1" },
			{ tag: "http", site: "HTTP://Example.com", url: "HTTP://Example.com" },
			{ tag: "no scheme", site: "www.example.com", url: "https://www.example.com" },
			{ tag: "port", site: "example.com:8080/contact", url: "https://example.com:8080/contact" },
			{ tag: "javascript", site: "javascript:alert(1)", url: "" },
			{ tag: "mailto", site: "mailto:info@example.com", url: "" },
			{ tag: "quote", site: "https://example.com/\"+alert(1)+\"", url: "" },
			{ tag: "backslash", site: "https://example.com/\\", url: "" },
			{ tag: "space", site: "https://example.com/a b", url: "" },
		]
	}

	// The link opens only an http or https address, so the address cannot change the script that opens it, and the website is still shown as text.
	function test_installerDialogWebsiteUrl(data) {
		setValidInstallerInformation({ CompanySite: data.site })
		tryCompare(Services.installerInformation, "companySite", data.site)
		const dialog = dialogLayer.open(installerDialogComponent, { websiteIsLink: true })
		compare(dialog.websiteUrl, data.url)
		compare(findNamed(dialog.contentItem, "websiteLink").enabled, data.url.length > 0)
		const label = findNamed(dialog.contentItem, "websiteValue")
		compare(label.text, data.site)
		verify(label.visible)
	}

	// In portrait, focus starts on the first row, Up and Down move between the rows, and Escape closes the dialog.
	function test_installerDialogDetailsListKeyNavigation() {
		Global.keyNavigationEnabled = true
		Theme.screenSize = Theme.Portrait
		setValidInstallerInformation({ ContactName: "Jo", Telephone: "123",
				CompanySite: "https://example.com" })
		tryCompare(Services.installerInformation, "companySite", "https://example.com")
		const dialog = dialogLayer.open(installerDialogComponent, { websiteIsLink: true })
		const contactItem = findNamed(dialog.contentItem, "contactItem")
		const telephoneItem = findNamed(dialog.contentItem, "telephoneItem")
		const linkItem = findNamed(dialog.contentItem, "websiteLinkItem")
		tryVerify(function() { return contactItem.activeFocus }, 5000, "The first row did not take focus")

		keyClick(Qt.Key_Up)
		verify(contactItem.activeFocus, "Up moved the focus from the first row")
		keyClick(Qt.Key_Down)
		verify(telephoneItem.activeFocus, "Down did not move the focus to the next row")
		keyClick(Qt.Key_Up)
		verify(contactItem.activeFocus, "Up did not move the focus to the previous row")
		keyClick(Qt.Key_Down)
		keyClick(Qt.Key_Down)
		verify(linkItem.activeFocus, "Down did not move the focus to the last row")
		keyClick(Qt.Key_Down)
		verify(linkItem.activeFocus, "Down moved the focus from the last row")
		keyClick(Qt.Key_Escape)
		tryVerify(function() { return !dialog.visible }, 5000, "Escape did not close the dialog")
	}
}
