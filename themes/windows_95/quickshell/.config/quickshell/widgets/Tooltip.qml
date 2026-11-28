// Win95 tooltip: black text in a pale-yellow box with a black border,
// shown above `anchor.item` once `hovered` has held for a moment.

import Quickshell
import QtQuick
import qs

PopupWindow {
    id: root

    property string text
    property bool hovered: false

    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    anchor.margins.top: -2 * Theme.u
    visible: false
    color: "transparent"

    implicitWidth: label.implicitWidth + 8 * Theme.u
    implicitHeight: label.implicitHeight + 4 * Theme.u

    onHoveredChanged: hovered ? delay.restart() : (delay.stop(), visible = false)

    Timer {
        id: delay
        interval: Theme.tooltipDelayMs
        onTriggered: root.visible = root.text !== ""
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.tooltip
        border.color: Theme.dark
        border.width: Theme.u

        WinText {
            id: label
            anchors.centerIn: parent
            text: root.text
            font.pixelSize: Theme.fontSize - 2
        }
    }
}
