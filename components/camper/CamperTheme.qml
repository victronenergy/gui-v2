/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick

/*
	The sizes and fonts of the RV illustration, from the "Custom Illustrations" design.

	Sizes are in design px, measured against the 333 px wide illustration. The scene draws each
	size at size * (drawn illustration width / designWidth). They are not gui-v2 Theme values, as
	the standalone app has no Theme.
*/
QtObject {
	// The illustration's width in the design.
	readonly property real designWidth: 333
	// The illustration SVGs' viewBox, 335 x 149.
	readonly property real illustrationAspectRatio: 335 / 149

	// Space around the illustration, in screen px, as the scale is derived from what is left.
	property real landscapeHorizontalMargin: 26
	property real landscapeVerticalMargin: 16
	property real portraitHorizontalMargin: 10
	property real portraitVerticalMargin: 12
	// Most of the space the illustration may fill, leaving room for the widgets that overhang it.
	property real landscapeWidthFill: 0.92
	property real landscapeHeightFill: 0.94
	property real portraitWidthFill: 0.98
	property real portraitHeightFill: 0.88

	// The palette is its own object, so a host can replace it, e.g. for branding.
	property CamperColors colors: CamperColors {}

	// The host sets these to its own fonts, e.g. gui-v2 uses a different font per language.
	property string fontFamily: "Roboto"
	property string quantityFontFamily: "Roboto"

	// Widget: two rows of 16, in a 3/6 padded box that hugs its content.
	property real widgetHeight: 38
	property real widgetRadius: 8
	property real widgetBorderWidth: 1
	property real widgetVerticalPadding: 3
	property real widgetHorizontalPadding: 6
	property real widgetRowHeight: 16
	property real widgetIconSize: 16
	property real widgetIconGrid: 24
	property real widgetIconSpacing: 2
	property real widgetInactiveContentOpacity: 0.7

	// The widget shadow's blur (4) and opacity (30%) are in images/camper/camper_widget_shadow.png.
	property real widgetShadowOffsetY: 2

	// "Label XS"
	property real titleFontSize: 10
	property int titleFontWeight: Font.Bold
	property real titleLetterSpacing: 0.4

	// "Label S": widget values and the battery percentage.
	property real valueFontSize: 12
	property int valueFontWeight: Font.Medium
	property real valueLetterSpacing: 0.2

	// Battery. The design gives its size and text only; the rest matches the drawn battery.
	property real batteryWidth: 50
	property real batteryHeight: 22
	property real batteryRadius: 4
	property real batteryBorderWidth: 1
	property real batteryNubWidth: 2
	property real batteryNubHeight: 7
	property real batteryIconSize: 10

	// Victron device (the inverter/charger).
	property real deviceWidth: 27.89
	property real deviceHeight: 25.56
	property real deviceRadius: 6
	property real deviceLogoSize: 15

	// Flow arrows. The design's values were not measured; these match the illustration's lines.
	property real arrowStrokeWidth: 1
	property real arrowHeadLength: 3
	property real arrowHeadWidth: 6
	property real arrowCornerRadius: 6
	property real arrowLongCornerRadius: 12
	property real arrowGap: 5

	// The illustration's own Left and Top in the case frame.
	readonly property point illustrationOrigin: Qt.point(0, 1)
	// Where each node sits: Figma's Left and Top in the case frame, plus a widget's Figma width.
	// A widget is centred on that width, as its own width follows its text.
	property rect solarWidgetRect: Qt.rect(34, -8, 55, 38)
	property rect gridShoreWidgetRect: Qt.rect(7, 48, 58, 38)
	property rect generatorWidgetRect: Qt.rect(64, 121, 78, 38)
	property rect dcWidgetRect: Qt.rect(176, 3, 55, 38)
	property rect acWidgetRect: Qt.rect(180, 93, 55, 38)
	property rect alternatorWidgetRect: Qt.rect(261, 57, 79, 38)
	property point devicePosition: Qt.point(105, 74)
	property point batteryPosition: Qt.point(101.69, 32)

	// Where arrows meet a node off its centre, as a fraction of its size, to line up with the
	// illustration.
	property real solarArrowBatteryY: 0.56
	property real dcArrowWidgetY: 0.52
	property real alternatorArrowBatteryX: 0.8
}
