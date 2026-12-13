/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

// The installer's details, which venus-extension-manager publishes from a branding package (.gxb).
QtObject {
	id: root

	readonly property string serviceUid: BackendConnection.serviceUidForType("extensionmanager")

	// The details are shown only when the company name and the logo are both set.
	readonly property bool valid: companyName.length > 0 && logo.length > 0

	readonly property string companyName: _companyName.value ?? ""
	readonly property string contactName: _contactName.value ?? ""
	readonly property string contactEmail: _contactEmail.value ?? ""
	readonly property string companySite: _companySite.value ?? ""
	readonly property string telephone: _telephone.value ?? ""
	// A data: URL, such as "data:image/png;base64," followed by the image in base64.
	readonly property string logo: _logo.value ?? ""

	readonly property VeQuickItem _companyName: VeQuickItem {
		uid: root.serviceUid + "/InstallerInformation/CompanyName"
	}
	readonly property VeQuickItem _contactName: VeQuickItem {
		uid: root.serviceUid + "/InstallerInformation/ContactName"
	}
	readonly property VeQuickItem _contactEmail: VeQuickItem {
		uid: root.serviceUid + "/InstallerInformation/ContactEmail"
	}
	readonly property VeQuickItem _companySite: VeQuickItem {
		uid: root.serviceUid + "/InstallerInformation/CompanySite"
	}
	readonly property VeQuickItem _telephone: VeQuickItem {
		uid: root.serviceUid + "/InstallerInformation/Telephone"
	}
	readonly property VeQuickItem _logo: VeQuickItem {
		uid: root.serviceUid + "/InstallerInformation/Logo"
	}
}