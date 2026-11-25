/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Controls.impl as CP

Item {
	id: root

	required property CamperTheme theme
	// Screen px per design px, from the scene.
	required property real designScale
	// Formats a finite power in Watts as { number, unit }. The host provides it, so that gui-v2 uses Units.
	required property var powerFormatter

	property url iconSource
	property size iconDesignSize: Qt.size(24, 24)
	property string title
	property real value: NaN
	property bool active: false
	property bool alarm: false

	readonly property real _hPadding: theme.widgetHorizontalPadding * designScale
	readonly property real _rowHeight: theme.widgetRowHeight * designScale
	readonly property real _iconScale: theme.widgetIconSize / theme.widgetIconGrid * designScale

	readonly property var _formattedValue: isFinite(value) ? powerFormatter(value) : { number: "--", unit: "" }

	// Hugs the wider row, as the design's widget does.
	implicitWidth: Math.ceil(Math.max(titleRow.implicitWidth, valueLabel.implicitWidth) + 2 * _hPadding)
	implicitHeight: Math.round(theme.widgetHeight * designScale)

	// The design's drop shadow, from a pre-blurred 9-slice image: a blur effect would cost a shader
	// pass per widget. The image is drawn at its own scale, then scaled down to the scene.
	BorderImage {
		// These match tools/camper-widget-shadow.py: image px per design px, and in design px, how far
		// the shadow reaches past the widget and the size of each slice.
		readonly property real _imageScale: 8
		readonly property real _reach: 6
		readonly property real _slice: 14

		x: -_reach * root.designScale
		y: (root.theme.widgetShadowOffsetY - _reach) * root.designScale
		// The scale is 0 until the view is laid out; avoid dividing by it.
		visible: root.designScale > 0
		width: root.designScale > 0 ? (root.width / root.designScale + 2 * _reach) * _imageScale : 0
		height: root.designScale > 0 ? (root.height / root.designScale + 2 * _reach) * _imageScale : 0
		scale: root.designScale / _imageScale
		transformOrigin: Item.TopLeft
		source: "qrc:/images/camper/camper_widget_shadow.png"
		border.left: _slice * _imageScale
		border.right: _slice * _imageScale
		border.top: _slice * _imageScale
		border.bottom: _slice * _imageScale
	}

	Rectangle {
		id: background

		anchors.fill: parent
		radius: root.theme.widgetRadius * root.designScale
		color: root.alarm ? root.theme.colors.widgetAlarmBackground
			: root.active ? root.theme.colors.widgetActiveBackground
			: root.theme.colors.widgetBackground
	}

	// Drawn over the fill, so that a translucent border tints it as in the design.
	Rectangle {
		anchors.fill: parent
		radius: background.radius
		color: "transparent"
		border.width: Math.max(1, Math.round(root.theme.widgetBorderWidth * root.designScale))
		border.color: root.alarm ? root.theme.colors.widgetAlarmBorder
			: root.active ? root.theme.colors.widgetActiveBorder
			: root.theme.colors.widgetBorder
	}

	// Whole-pixel padding, so the icon stays on whole pixels inside a whole-pixel widget.
	Column {
		x: Math.round(root._hPadding)
		y: Math.round(root.theme.widgetVerticalPadding * root.designScale)
		opacity: root.active || root.alarm ? 1 : root.theme.widgetInactiveContentOpacity

		Row {
			id: titleRow

			height: root._rowHeight
			spacing: root.theme.widgetIconSpacing * root.designScale

			Item {
				y: Math.round((parent.height - height) / 2)
				width: Math.round(root.theme.widgetIconSize * root.designScale)
				height: width

				CP.ColorImage {
					x: Math.round((parent.width - width) / 2)
					y: Math.round((parent.height - height) / 2)
					width: Math.round(root.iconDesignSize.width * root._iconScale)
					height: Math.round(root.iconDesignSize.height * root._iconScale)
					source: root.iconSource
					sourceSize: Qt.size(width, height)
					color: root.theme.colors.secondaryText
				}
			}

			Text {
				anchors.verticalCenter: parent.verticalCenter
				text: root.title
				color: root.theme.colors.secondaryText
				font.family: root.theme.fontFamily
				font.pixelSize: Math.round(root.theme.titleFontSize * root.designScale)
				font.weight: root.theme.titleFontWeight
				font.letterSpacing: root.theme.titleLetterSpacing * root.designScale
			}
		}

		// The value and unit share one style with no gap, so they are one label.
		Text {
			id: valueLabel

			height: root._rowHeight
			verticalAlignment: Text.AlignVCenter
			text: root._formattedValue.number + root._formattedValue.unit
			color: root.theme.colors.primaryText
			font.family: root.theme.quantityFontFamily
			font.pixelSize: Math.round(root.theme.valueFontSize * root.designScale)
			font.weight: root.theme.valueFontWeight
			font.letterSpacing: root.theme.valueLetterSpacing * root.designScale
		}
	}
}
