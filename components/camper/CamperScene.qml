/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick

Item {
	id: root

	required property CamperState camperState
	required property CamperTheme theme
	required property var powerFormatter

	// Set by CamperView, which holds the translated defaults.
	property string gridShoreTitle
	property string solarTitle
	property string generatorTitle
	property string alternatorTitle
	property string dcLoadsTitle
	property string acLoadsTitle
	property string acOffTitle
	property string acCutTitle

	property real batterySoc: NaN

	readonly property bool _portrait: root.height > root.width

	// An unknown scenario shows the off-grid background, which claims no external input or driving.
	readonly property string _scenarioImageName: camperState.scenario === camperState.scenarioCharging ? "charging"
			: camperState.scenario === camperState.scenarioDriving ? "driving"
			: "offgrid"

	// Rounded to whole pixels, so icons and borders are not drawn blurred between pixels.
	function _boundedX(x, width, containerWidth) {
		return Math.round(Math.max(0, Math.min(containerWidth - width, x)))
	}

	function _boundedY(y, height, containerHeight) {
		return Math.round(Math.max(0, Math.min(containerHeight - height, y)))
	}

	Rectangle {
		anchors.fill: parent
		color: root.theme.colors.background
	}

	Item {
		id: sceneLayer

		anchors {
			fill: parent
			leftMargin: root._portrait ? root.theme.portraitHorizontalMargin : root.theme.landscapeHorizontalMargin
			rightMargin: root._portrait ? root.theme.portraitHorizontalMargin : root.theme.landscapeHorizontalMargin
			topMargin: root._portrait ? root.theme.portraitVerticalMargin : root.theme.landscapeVerticalMargin
			bottomMargin: root._portrait ? root.theme.portraitVerticalMargin : root.theme.landscapeVerticalMargin
		}

		readonly property real _camperAspect: root.theme.illustrationAspectRatio
		readonly property real _camperWidth: Math.min(
				width * (root._portrait ? root.theme.portraitWidthFill : root.theme.landscapeWidthFill),
				height * _camperAspect * (root._portrait ? root.theme.portraitHeightFill : root.theme.landscapeHeightFill))
		readonly property real _camperHeight: _camperWidth / _camperAspect
		// Screen px per design px: the design drawn at the illustration's width.
		readonly property real _scale: _camperWidth / root.theme.designWidth
		readonly property real _nodeGap: root.theme.arrowGap * _scale

		// Converts a design x or y on the illustration to a scene position.
		function _sceneX(designX) {
			return camperImage.x + designX * _scale
		}
		function _sceneY(designY) {
			return camperImage.y + designY * _scale
		}

		// Places a widget centred on its Figma box, at the box's top.
		function _widgetX(rect, widgetWidth) {
			return root._boundedX(_sceneX(rect.x + rect.width / 2 - root.theme.illustrationOrigin.x) - widgetWidth / 2, widgetWidth, width)
		}
		function _widgetY(rect, widgetHeight) {
			return root._boundedY(_sceneY(rect.y - root.theme.illustrationOrigin.y), widgetHeight, height)
		}
		// Places a node by its Figma Left/Top and its design size, centred on the design box.
		function _nodeX(position, designWidth, nodeWidth) {
			return root._boundedX(_sceneX(position.x + designWidth / 2 - root.theme.illustrationOrigin.x) - nodeWidth / 2, nodeWidth, width)
		}
		function _nodeY(position, designHeight, nodeHeight) {
			return root._boundedY(_sceneY(position.y + designHeight / 2 - root.theme.illustrationOrigin.y) - nodeHeight / 2, nodeHeight, height)
		}

		Image {
			id: camperImage

			width: sceneLayer._camperWidth
			height: sceneLayer._camperHeight
			anchors.centerIn: parent
			source: "qrc:/images/camper/camper_%1_%2_%3.svg"
					.arg(root.camperState.solarPresent ? "solar" : "nosolar")
					.arg(root._scenarioImageName)
					.arg(root.theme.colors.dark ? "dark" : "light")
			sourceSize.width: width
			fillMode: Image.PreserveAspectFit
			smooth: true
		}

		CamperFlowArrow {
			anchors.fill: parent
			visible: root.camperState.flowSolarToBattery
			theme: root.theme
			designScale: sceneLayer._scale
			startX: solarWidget.x + solarWidget.width * 0.50
			startY: solarWidget.y + solarWidget.height + sceneLayer._nodeGap
			turnX: startX
			endX: battery.x - sceneLayer._nodeGap
			endY: battery.y + battery.height * root.theme.solarArrowBatteryY
		}

		CamperFlowArrow {
			anchors.fill: parent
			visible: root.camperState.flowBatteryToDc
			theme: root.theme
			designScale: sceneLayer._scale
			startX: battery.x + battery.width + sceneLayer._nodeGap
			startY: battery.y + battery.height * 0.50
			endX: dcWidget.x - sceneLayer._nodeGap
			endY: dcWidget.y + dcWidget.height * root.theme.dcArrowWidgetY
			turnX: startX + (endX - startX) / 2
		}

		CamperFlowArrow {
			anchors.fill: parent
			visible: root.camperState.flowInverterChargerToBattery
			theme: root.theme
			designScale: sceneLayer._scale
			startX: inverterCharger.x + inverterCharger.width * 0.50
			startY: inverterCharger.y - sceneLayer._nodeGap
			endX: battery.x + battery.width * 0.50
			endY: battery.y + battery.height + sceneLayer._nodeGap
			turnY: startY + (endY - startY) / 2
			horizontalFirst: false
		}

		CamperFlowArrow {
			anchors.fill: parent
			visible: root.camperState.flowBatteryToInverterCharger
			theme: root.theme
			designScale: sceneLayer._scale
			startX: battery.x + battery.width * 0.50
			startY: battery.y + battery.height + sceneLayer._nodeGap
			endX: inverterCharger.x + inverterCharger.width * 0.50
			endY: inverterCharger.y - sceneLayer._nodeGap
			turnY: startY + (endY - startY) / 2
			horizontalFirst: false
		}

		CamperFlowArrow {
			anchors.fill: parent
			visible: root.camperState.flowInverterChargerToAc
			theme: root.theme
			designScale: sceneLayer._scale
			startX: inverterCharger.x + inverterCharger.width + sceneLayer._nodeGap
			startY: inverterCharger.y + inverterCharger.height * 0.5
			endX: acWidget.x - sceneLayer._nodeGap
			endY: acWidget.y + acWidget.height * 0.5
			turnX: startX + (endX - startX) / 2
		}

		CamperFlowArrow {
			anchors.fill: parent
			visible: root.camperState.flowGridToInverterCharger
			theme: root.theme
			designScale: sceneLayer._scale
			startX: gridShoreWidget.x + gridShoreWidget.width + sceneLayer._nodeGap
			startY: gridShoreWidget.y + gridShoreWidget.height * 0.5
			endX: inverterCharger.x - sceneLayer._nodeGap
			endY: inverterCharger.y + inverterCharger.height * 0.5
			turnX: startX + (endX - startX)/2
		}

		CamperFlowArrow {
			anchors.fill: parent
			visible: root.camperState.flowGeneratorToInverterCharger
			theme: root.theme
			designScale: sceneLayer._scale
			startX: inverterCharger.x + inverterCharger.width * 0.5
			startY: generatorWidget.y - sceneLayer._nodeGap
			endX: inverterCharger.x + inverterCharger.width * 0.5
			endY: inverterCharger.y + inverterCharger.height + sceneLayer._nodeGap
			horizontalFirst: false
		}

		CamperFlowArrow {
			anchors.fill: parent
			visible: root.camperState.flowAlternatorToBattery
			theme: root.theme
			designScale: sceneLayer._scale
			cornerRadius: root.theme.arrowLongCornerRadius * sceneLayer._scale
			startX: alternatorWidget.x - sceneLayer._nodeGap
			startY: alternatorWidget.y + alternatorWidget.height * 0.5
			endX: battery.x + battery.width * root.theme.alternatorArrowBatteryX
			endY: battery.y + battery.height + sceneLayer._nodeGap
			turnY: startY
		}

		CamperWidget {
			id: solarWidget

			x: sceneLayer._widgetX(root.theme.solarWidgetRect, width)
			y: sceneLayer._widgetY(root.theme.solarWidgetRect, height)
			iconSource: "qrc:/images/solaryield.svg"
			title: root.solarTitle
			value: root.camperState.solarPower
			active: root.camperState.solarActive
			visible: root.camperState.solarPresent
			theme: root.theme
			designScale: sceneLayer._scale
			powerFormatter: root.powerFormatter
		}

		CamperWidget {
			id: gridShoreWidget

			x: sceneLayer._widgetX(root.theme.gridShoreWidgetRect, width)
			y: sceneLayer._widgetY(root.theme.gridShoreWidgetRect, height)
			iconSource: root.camperState.gridInput ? "qrc:/images/grid.svg" : "qrc:/images/shore.svg"
			title: root.gridShoreTitle
			value: root.camperState.gridShorePower
			active: root.camperState.gridShoreActive
			theme: root.theme
			designScale: sceneLayer._scale
			powerFormatter: root.powerFormatter
		}

		CamperWidget {
			id: generatorWidget

			x: sceneLayer._widgetX(root.theme.generatorWidgetRect, width)
			y: sceneLayer._widgetY(root.theme.generatorWidgetRect, height)
			iconSource: "qrc:/images/generator.svg"
			title: root.generatorTitle
			value: root.camperState.generatorPower
			active: root.camperState.generatorActive
			visible: root.camperState.generatorPresent
			theme: root.theme
			designScale: sceneLayer._scale
			powerFormatter: root.powerFormatter
		}

		CamperWidget {
			id: dcWidget

			x: sceneLayer._widgetX(root.theme.dcWidgetRect, width)
			y: sceneLayer._widgetY(root.theme.dcWidgetRect, height)
			iconSource: "qrc:/images/dcloads.svg"
			iconDesignSize: Qt.size(20, 20)
			title: root.dcLoadsTitle
			value: root.camperState.dcLoadsPower
			active: root.camperState.dcLoadsActive
			theme: root.theme
			designScale: sceneLayer._scale
			powerFormatter: root.powerFormatter
		}

		CamperWidget {
			id: acWidget

			x: sceneLayer._widgetX(root.theme.acWidgetRect, width)
			y: sceneLayer._widgetY(root.theme.acWidgetRect, height)
			iconSource: "qrc:/images/acloads.svg"
			iconDesignSize: Qt.size(20, 20)
			title: root.camperState.acOutputCut ? root.acCutTitle
				: root.camperState.inverterChargerOff ? root.acOffTitle
				: root.acLoadsTitle
			value: root.camperState.acLoadsPower
			active: root.camperState.acLoadsActive
			alarm: root.camperState.acOutputCut
			theme: root.theme
			designScale: sceneLayer._scale
			powerFormatter: root.powerFormatter
		}

		CamperWidget {
			id: alternatorWidget

			x: sceneLayer._widgetX(root.theme.alternatorWidgetRect, width)
			y: sceneLayer._widgetY(root.theme.alternatorWidgetRect, height)
			iconSource: "qrc:/images/alternator.svg"
			iconDesignSize: Qt.size(20, 16)
			title: root.alternatorTitle
			value: root.camperState.alternatorPower
			active: root.camperState.alternatorActive
			theme: root.theme
			designScale: sceneLayer._scale
			powerFormatter: root.powerFormatter
		}

		CamperDevice {
			id: inverterCharger
			x: sceneLayer._nodeX(root.theme.devicePosition, root.theme.deviceWidth, width)
			y: sceneLayer._nodeY(root.theme.devicePosition, root.theme.deviceHeight, height)
			active: root.camperState.inverterChargerActive
			alarm: root.camperState.acOutputCut
			theme: root.theme
			designScale: sceneLayer._scale
		}

		CamperBattery {
			id: battery
			value: root.batterySoc
			charging: root.camperState.batteryCharging
			discharging: root.camperState.batteryDischarging
			alarm: root.camperState.lowBatteryAlarm
			x: sceneLayer._nodeX(root.theme.batteryPosition, root.theme.batteryWidth, width)
			y: sceneLayer._nodeY(root.theme.batteryPosition, root.theme.batteryHeight, height)
			theme: root.theme
			designScale: sceneLayer._scale
		}
	}
}
