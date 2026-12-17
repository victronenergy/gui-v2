/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	A QR code of some text, such as a url, with a white margin around it.
*/
Rectangle {
	id: root

	property string text

	readonly property int _codeSize: Theme.geometry_icon_size_medium * 4

	// A QR code must be dark on light to be scanned reliably, so it has a white background.
	color: Theme.color_white
	implicitWidth: _codeSize + Theme.geometry_modalDialog_content_spacing
	implicitHeight: implicitWidth

	Image {
		anchors.fill: parent
		anchors.margins: Theme.geometry_modalDialog_content_spacing / 2
		source: root.text.length > 0 ? `image://QZXing/encode/${root.text}?correctionLevel=M&format=qrcode` : ""
		sourceSize: Qt.size(root._codeSize, root._codeSize)
		fillMode: Image.PreserveAspectFit
	}
}
