// A tiny vertical LED meter for the tray: black, filling bottom-up in
// green (yellow / red at the service's warning / critical level), cut
// into segments like Task Manager's CPU meter.

import QtQuick
import qs

Rectangle {
    id: root

    property real value             // 0-100, below 0 = unknown
    property int level: 0

    implicitWidth: 4 * Theme.u
    implicitHeight: Theme.iconSize
    color: Theme.graphBg

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: parent.height * Math.min(Math.max(root.value, 0), 100) / 100
        color: Theme.levelColor(root.level)
    }

    // segment gaps
    Repeater {
        model: Math.floor(root.height / (2 * Theme.u))
        Rectangle {
            required property int index
            y: index * 2 * Theme.u
            width: root.width
            height: Theme.u / 2
            color: Theme.graphBg
        }
    }
}
