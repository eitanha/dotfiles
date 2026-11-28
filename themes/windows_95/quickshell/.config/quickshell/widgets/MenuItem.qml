// One Start menu row: icon + label, navy with white text when highlighted.

import QtQuick
import qs

MouseArea {
    id: root

    property string text
    property string icon
    property bool highlighted: containsMouse

    implicitHeight: 18 * Theme.u
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    Rectangle {
        anchors.fill: parent
        color: root.highlighted ? Theme.selection : "transparent"
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: 4 * Theme.u
        spacing: 5 * Theme.u

        AppIcon {
            anchors.verticalCenter: parent.verticalCenter
            size: 12 * Theme.u
            name: root.icon
        }

        WinText {
            anchors.verticalCenter: parent.verticalCenter
            width: root.width - 12 * Theme.u - 13 * Theme.u
            text: root.text
            color: root.highlighted ? Theme.selectionText : Theme.text
        }
    }
}
