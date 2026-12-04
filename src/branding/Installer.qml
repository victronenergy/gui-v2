/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQml

/*
	The values an Installer plugin provides.

	gui-v2 reads this object once, copies the values, and destroys it. It draws the status-bar
	button and the dialog. This file does not draw them.

	icon, logo and title are required. An empty optional value is omitted.
*/
QtObject {
	// The status-bar icon. gui-v2 draws it at the medium icon size.
	required property url icon

	// Shown instead of icon on a 5 inch or 7 inch screen, when set. 128 by 32 pixels.
	property url wordmark

	// The dialog logo. 48 pixels tall, and no wider than 200. gui-v2 colors it.
	required property url logo

	// The company name, shown as written.
	required property string title

	property string contactName
	property string phone
	property string email
	property string website

	// The loader reads this to recognise an Installer file. It is not part of the plugin API.
	readonly property bool __is_installer__: true
}
