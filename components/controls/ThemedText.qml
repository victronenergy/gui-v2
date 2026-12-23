/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

// A Text with the theme's default font and colour, like Label.
// Text takes about half as long to create as Label, which matters where pages have many of them.
Text {
	color: Theme.color_font_primary
	font.family: Global.fontFamily
	font.pixelSize: Theme.font_size_body1
}
