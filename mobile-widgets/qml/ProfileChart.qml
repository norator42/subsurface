// SPDX-License-Identifier: GPL-2.0
// AI-generated
import QtQuick
import org.kde.kirigami as Kirigami
import org.subsurfacedivelog.mobile 1.0

// The dive profile. Can be zoomed along the time axis by pinching and, while zoomed, moved by dragging.
// A cursor follows a finger that is held on the profile and shows the values at its position.
QMLProfile {
	id: chart
	property bool fullscreen: false // always show the cursor and don't leave touches to the page around the profile
	property bool tracking: false // the cursor follows the finger
	property real cursorTime: -1 // in seconds, negative: middle of the dive
	readonly property real time: cursorTime < 0 ? maxTime / 2 : cursorTime
	readonly property bool cursorVisible: visible && maxTime > 0 && (fullscreen || tracking)
	readonly property bool zoomed: zoom > 1.01
	readonly property bool panning: pinchArea.pinching || tracking || (panArea.pressed && zoomed)
	readonly property real plotX: plotRegion.x * width
	readonly property real plotWidth: plotRegion.width * width
	readonly property real visibleTime: maxTime / zoom
	readonly property real startTime: (maxTime - visibleTime) * zoomedPosition

	function timeAt(x) {
		return plotWidth > 0 ? startTime + (x - plotX) / plotWidth * visibleTime : 0
	}

	function xAt(time) {
		return visibleTime > 0 ? plotX + (time - startTime) / visibleTime * plotWidth : 0
	}

	function moveCursor(x) {
		cursorTime = Math.max(startTime, Math.min(startTime + visibleTime, timeAt(x)))
		// without the space of the fullscreen view, keep the values away from the finger
		if (!fullscreen)
			legend.atRight = x < width / 2
	}

	// change the zoom and move the profile such that the given time is shown at x
	function show(time, x, newZoom) {
		if (plotWidth <= 0 || maxTime <= 0)
			return
		newZoom = Math.max(1, Math.min(16, newZoom)) // about the same maximum as on the desktop
		var hidden = maxTime - maxTime / newZoom
		var start = time - (x - plotX) / plotWidth * maxTime / newZoom
		zoom = newZoom
		zoomedPosition = hidden > 0 ? Math.max(0, Math.min(1, start / hidden)) : 0
	}

	function resetZoom() {
		zoom = 1
		zoomedPosition = 0
	}

	PinchArea {
		id: pinchArea
		property bool pinching: false
		property real initialZoom
		property real initialTime
		anchors.fill: parent
		onPinchStarted: function(pinch) {
			pinching = true
			chart.tracking = false
			initialZoom = chart.zoom
			initialTime = chart.timeAt(pinch.center.x)
		}
		onPinchUpdated: function(pinch) {
			chart.show(initialTime, pinch.center.x, initialZoom * pinch.scale)
		}
		onPinchFinished: pinching = false

		MouseArea {
			id: panArea
			property real pressX
			property real pressTime
			property bool moved
			property real grabOffset // distance of the cursor from the finger
			anchors.fill: parent
			pressAndHoldInterval: 200
			preventStealing: chart.tracking
			onPressed: function(mouse) {
				pressX = mouse.x
				pressTime = chart.timeAt(mouse.x)
				moved = false
				// The cursor can be grabbed next to it without waiting. Keeping the distance allows
				// grabbing it at the edge of the screen without triggering the back gesture.
				var distance = chart.xAt(chart.time) - mouse.x
				chart.tracking = chart.cursorVisible && Math.abs(distance) < 3 * Kirigami.Units.gridUnit
				grabOffset = chart.tracking ? distance : 0
			}
			onPressAndHold: function(mouse) {
				if (moved || chart.tracking || pinchArea.pinching)
					return
				chart.tracking = true
				chart.moveCursor(mouse.x)
			}
			onPositionChanged: function(mouse) {
				if (Math.abs(mouse.x - pressX) > Qt.styleHints.startDragDistance)
					moved = true
				// if there is nothing to move, the cursor doesn't have to wait
				if (moved && chart.fullscreen && !chart.zoomed && !pinchArea.pinching)
					chart.tracking = true
				if (chart.tracking)
					chart.moveCursor(mouse.x + grabOffset)
				else if (moved && chart.zoomed)
					chart.show(pressTime, mouse.x, chart.zoom)
			}
			onReleased: chart.tracking = false
			onCanceled: chart.tracking = false
			onClicked: function(mouse) {
				if (!moved && chart.fullscreen)
					chart.moveCursor(mouse.x)
			}
			// for testing on a desktop
			onWheel: function(wheel) {
				chart.show(chart.timeAt(wheel.x), wheel.x, chart.zoom * (wheel.angleDelta.y > 0 ? 1.15 : 1 / 1.15))
			}
		}
	}

	Rectangle {
		objectName: "cursor"
		width: 2
		x: chart.xAt(chart.time) - width / 2
		y: chart.plotRegion.y * chart.height
		height: chart.plotRegion.height * chart.height
		color: subsurfaceTheme.primaryColor
		visible: chart.cursorVisible && chart.time >= chart.startTime && chart.time <= chart.startTime + chart.visibleTime
	}

	// The values at the cursor. Can be moved and snaps to the edges of the profile.
	Rectangle {
		id: legend
		objectName: "legend"
		property real wantedX: 0
		property real wantedY: 0
		// stay at these edges if the size of the legend or of the window changes
		property bool atRight: true
		property bool atBottom: false

		function moveTo(newX, newY) {
			var snap = 2 * Kirigami.Units.gridUnit
			atRight = newX + width > chart.width - snap
			atBottom = newY + height > chart.height - snap
			wantedX = newX < snap ? 0 : newX
			wantedY = newY < snap ? 0 : newY
		}

		x: Math.max(0, atRight ? chart.width - width : Math.min(wantedX, chart.width - width))
		y: Math.max(0, atBottom ? chart.height - height : Math.min(wantedY, chart.height - height))
		width: values.width + 2 * Kirigami.Units.largeSpacing
		height: values.height + 2 * Kirigami.Units.smallSpacing
		visible: chart.cursorVisible
		color: subsurfaceTheme.backgroundColor
		opacity: 0.85
		border.color: subsurfaceTheme.primaryColor
		radius: Kirigami.Units.smallSpacing
		TemplateLabelSmall {
			id: values
			objectName: "values"
			anchors.centerIn: parent
			lineHeight: 1
			// maxTime: update the values after the profile was redrawn, even if its length is the same
			text: chart.cursorVisible && chart.maxTime > 0 ? chart.details(Math.round(chart.time)).join("\n") : ""
		}
		MouseArea {
			property point grabbed
			anchors.fill: parent
			preventStealing: true
			onPressed: function(mouse) { grabbed = Qt.point(mouse.x, mouse.y) }
			onPositionChanged: function(mouse) {
				var pos = mapToItem(chart, mouse.x, mouse.y)
				legend.moveTo(pos.x - grabbed.x, pos.y - grabbed.y)
			}
		}
	}
}
