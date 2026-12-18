/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick

Item {
	id: root

	required property CamperTheme theme
	// Screen px per design px, as in the other camper components.
	required property real designScale

	property real startX: NaN
	property real startY: NaN
	property real endX: NaN
	property real endY: NaN
	property real turnX: NaN
	property real turnY: NaN
	property bool horizontalFirst: true

	property color strokeColor: theme.colors.flow
	property real strokeWidth: theme.arrowStrokeWidth * designScale
	property real headLength: theme.arrowHeadLength * designScale
	property real headWidth: theme.arrowHeadWidth * designScale
	property real cornerRadius: theme.arrowCornerRadius * designScale

	function _isFiniteNumber(value) {
		return typeof value === "number" && isFinite(value)
	}

	function _pathPoints() {
		const points = [{ x: root.startX, y: root.startY }]
		if (_isFiniteNumber(root.turnX)) {
			points.push({ x: root.turnX, y: root.startY })
			points.push({ x: root.turnX, y: root.endY })
		} else if (_isFiniteNumber(root.turnY)) {
			points.push({ x: root.startX, y: root.turnY })
			points.push({ x: root.endX, y: root.turnY })
		} else if (root.horizontalFirst) {
			points.push({ x: root.endX, y: root.startY })
		} else {
			points.push({ x: root.startX, y: root.endY })
		}
		points.push({ x: root.endX, y: root.endY })

		const compact = []
		for (let i = 0; i < points.length; ++i) {
			if (compact.length === 0) {
				compact.push(points[i])
				continue
			}
			const previous = compact[compact.length - 1]
			if (Math.abs(points[i].x - previous.x) > 0.5 || Math.abs(points[i].y - previous.y) > 0.5) {
				compact.push(points[i])
			}
		}
		return compact
	}

	// Returns each corner's radius, in path order. A segment between two corners gives each at most
	// half its length, so that the two curves can't overlap and draw the line backwards.
	function _cornerRadii(points) {
		const radii = []
		for (let i = 1; i < points.length - 1; ++i) {
			const len1 = Math.hypot(points[i].x - points[i - 1].x, points[i].y - points[i - 1].y)
			const len2 = Math.hypot(points[i + 1].x - points[i].x, points[i + 1].y - points[i].y)
			const share1 = i > 1 ? 0.5 : 0.75
			const share2 = i < points.length - 2 ? 0.5 : 0.75
			radii.push(Math.min(root.cornerRadius, len1 * share1, len2 * share2))
		}
		return radii
	}

	readonly property bool _validGeometry: _isFiniteNumber(startX)
			&& _isFiniteNumber(startY)
			&& _isFiniteNumber(endX)
			&& _isFiniteNumber(endY)

	// The canvas covers only the arrow's path, padded for the stroke and head, so it doesn't
	// allocate and repaint an image the size of the scene.
	readonly property var _points: _validGeometry ? _pathPoints() : []
	readonly property real _padding: Math.ceil(Math.max(headLength, headWidth * 0.5) + strokeWidth + 2)
	readonly property rect _bounds: {
		if (_points.length < 2) {
			return Qt.rect(0, 0, 0, 0)
		}
		let minX = _points[0].x, maxX = minX, minY = _points[0].y, maxY = minY
		for (const point of _points) {
			minX = Math.min(minX, point.x)
			maxX = Math.max(maxX, point.x)
			minY = Math.min(minY, point.y)
			maxY = Math.max(maxY, point.y)
		}
		const left = Math.floor(minX - _padding)
		const top = Math.floor(minY - _padding)
		return Qt.rect(left, top, Math.ceil(maxX + _padding) - left, Math.ceil(maxY + _padding) - top)
	}

	onStartXChanged: canvas.requestPaint()
	onStartYChanged: canvas.requestPaint()
	onEndXChanged: canvas.requestPaint()
	onEndYChanged: canvas.requestPaint()
	onTurnXChanged: canvas.requestPaint()
	onTurnYChanged: canvas.requestPaint()
	onHorizontalFirstChanged: canvas.requestPaint()
	onStrokeColorChanged: canvas.requestPaint()
	onStrokeWidthChanged: canvas.requestPaint()
	onHeadLengthChanged: canvas.requestPaint()
	onHeadWidthChanged: canvas.requestPaint()
	onCornerRadiusChanged: canvas.requestPaint()
	onVisibleChanged: canvas.requestPaint()

	Canvas {
		id: canvas

		x: root._bounds.x
		y: root._bounds.y
		width: root._bounds.width
		height: root._bounds.height
		antialiasing: true

		onPaint: {
			const context = getContext("2d")
			context.clearRect(0, 0, width, height)
			if (!root.visible || !root._validGeometry) {
				return
			}

			const points = root._points
			if (points.length < 2) {
				return
			}

			// The points are in the arrow's coordinates; the canvas starts at its bounds.
			context.save()
			context.translate(-x, -y)
			context.beginPath()
			context.lineWidth = root.strokeWidth
			context.strokeStyle = root.strokeColor
			context.lineCap = "round"
			context.lineJoin = "round"
			context.moveTo(points[0].x, points[0].y)

			const radii = root._cornerRadii(points)
			for (let i = 1; i < points.length - 1; ++i) {
				const previous = points[i - 1]
				const current = points[i]
				const next = points[i + 1]
				const dx1 = current.x - previous.x
				const dy1 = current.y - previous.y
				const dx2 = next.x - current.x
				const dy2 = next.y - current.y
				const len1 = Math.sqrt(dx1 * dx1 + dy1 * dy1)
				const len2 = Math.sqrt(dx2 * dx2 + dy2 * dy2)

				if (len1 < 0.001 || len2 < 0.001) {
					context.lineTo(current.x, current.y)
					continue
				}

				const radius = radii[i - 1]
				const beforeX = current.x - (dx1 / len1) * radius
				const beforeY = current.y - (dy1 / len1) * radius
				const afterX = current.x + (dx2 / len2) * radius
				const afterY = current.y + (dy2 / len2) * radius

				context.lineTo(beforeX, beforeY)
				context.quadraticCurveTo(current.x, current.y, afterX, afterY)
			}
			context.lineTo(points[points.length - 1].x, points[points.length - 1].y)
			context.stroke()

			const tip = points[points.length - 1]
			const tail = points[points.length - 2]
			const angle = Math.atan2(tip.y - tail.y, tip.x - tail.x)
			const halfWidth = root.headWidth * 0.5
			const leftX = tip.x - root.headLength * Math.cos(angle) - halfWidth * Math.sin(angle)
			const leftY = tip.y - root.headLength * Math.sin(angle) + halfWidth * Math.cos(angle)
			const rightX = tip.x - root.headLength * Math.cos(angle) + halfWidth * Math.sin(angle)
			const rightY = tip.y - root.headLength * Math.sin(angle) - halfWidth * Math.cos(angle)

			context.beginPath()
			context.moveTo(tip.x, tip.y)
			context.lineTo(leftX, leftY)
			context.moveTo(tip.x, tip.y)
			context.lineTo(rightX, rightY)
			context.stroke()
			context.restore()
		}

		onXChanged: requestPaint()
		onYChanged: requestPaint()
		onWidthChanged: requestPaint()
		onHeightChanged: requestPaint()
		Component.onCompleted: requestPaint()
	}
}
