/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Window
import Victron.VenusOS

// The installer's own art, so it is not tinted with a Theme color. It is made for a dark
// background. In the Light color scheme, its lightness is inverted. Each of its colors keeps its
// hue and saturation, and the logo is readable on a light background.
Item {
	id: root

	required property real maximumWidth
	required property real maximumHeight
	readonly property real screenPixelRatio: Screen.devicePixelRatio * Global.scalingRatio
	property alias source: image.source
	readonly property alias status: image.status

	implicitWidth: image.width
	implicitHeight: image.height

	// Invert with a shader, not by drawing the image on the CPU. Drawing it on the CPU takes more
	// code. It also builds, on the UI thread, images for the status bar and the dialog, in both
	// color schemes, including images that are not shown yet. The shader's extra cost is small: in
	// the Light color scheme, it runs again each time a frame containing this logo is drawn.
	layer.enabled: Theme.colorScheme === Theme.Light
	// If the layer texture size is left unset, it is only the item size times the device pixel ratio,
	// so scaling the window content up stretches it.
	layer.textureSize: Qt.size(Math.round(width * screenPixelRatio), Math.round(height * screenPixelRatio))
	layer.effect: ShaderEffect {
		// The layer sets source to the logo as drawn, so the shader can read it.
		property variant source

		fragmentShader: "qrc:/components/shaders/invertlightness.frag.qsb"
	}

	Image {
		id: image

		objectName: "installerLogoImage"
		// The aspect ratio of the image as loaded, not of the size set below.
		readonly property real aspectRatio: implicitHeight > 0 ? implicitWidth / implicitHeight : 1

		anchors.centerIn: parent
		height: Math.min(root.maximumHeight, root.maximumWidth / aspectRatio, implicitHeight)
		width: height * aspectRatio
		// Load at the maximum height times the screen pixel ratio, so an SVG has enough pixels for the
		// screen. The ratio is below 1 when the window content is scaled down, but the image is never
		// loaded at less than the maximum height: the height above is at most the loaded height, so a
		// smaller load would shrink the logo, and the window scale would then shrink it again. A
		// taller PNG is scaled down to the load height as it is loaded. A shorter PNG is not scaled up.
		sourceSize.height: Math.round(root.maximumHeight * Math.max(1, root.screenPixelRatio))
	}
}
