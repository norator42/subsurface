// SPDX-License-Identifier: GPL-2.0
// AI-generated
import QtQuick
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami

// The dive profile using all of the window, with a cursor and the values at its position
Controls.Popup {
	id: root
	function showDive(diveId, dc) {
		chart.diveId = diveId
		chart.dc = dc
		chart.resetZoom()
		chart.triggerUpdate()
		chart.cursorTime = -1
		open()
	}

	parent: Controls.Overlay.overlay
	width: parent ? parent.width : 0
	height: parent ? parent.height : 0
	leftPadding: rootItem.safeAreaMargins.left
	rightPadding: rootItem.safeAreaMargins.right
	topPadding: rootItem.safeAreaMargins.top
	bottomPadding: rootItem.safeAreaMargins.bottom
	modal: true
	focus: true // needed to receive the back key
	background: Rectangle { color: subsurfaceTheme.backgroundColor }

	contentItem: ProfileChart {
		id: chart
		objectName: "chart"
		clip: true
		fullscreen: true
		fitDepth: true
		SsrfToolButton {
			objectName: "close"
			anchors.bottom: parent.bottom
			anchors.right: parent.right
			anchors.margins: Kirigami.Units.smallSpacing
			opacity: 0.7
			iconSource: "qrc:/icons/ic_clear.svg"
			onClicked: root.close()
		}
	}
}
