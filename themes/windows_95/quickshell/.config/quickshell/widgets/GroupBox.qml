// A Win95 group box: an etched frame (shadow line, white line beside it)
// with its title set into the top edge. Children stack in a column.

import QtQuick
import QtQuick.Layouts
import qs

Item {
    id: root

    property string title
    default property alias content: body.data

    Layout.fillWidth: true
    implicitWidth: body.implicitWidth + 10 * Theme.u
    implicitHeight: label.height + body.implicitHeight + 8 * Theme.u

    Item {
        y: label.height / 2
        width: parent.width
        height: parent.height - y

        Rectangle {
            x: Theme.u
            y: Theme.u
            width: parent.width - Theme.u
            height: parent.height - Theme.u
            color: "transparent"
            border.color: Theme.white
            border.width: Theme.u
        }
        Rectangle {
            width: parent.width - Theme.u
            height: parent.height - Theme.u
            color: "transparent"
            border.color: Theme.shadow
            border.width: Theme.u
        }
    }

    // the title, on a patch of face color that breaks the frame's top edge
    Rectangle {
        x: 4 * Theme.u
        width: label.implicitWidth + 4 * Theme.u
        height: label.height
        color: Theme.face
        visible: root.title !== ""

        WinText {
            id: label
            x: 2 * Theme.u
            text: root.title
        }
    }

    ColumnLayout {
        id: body
        anchors {
            fill: parent
            topMargin: label.height + 3 * Theme.u
            leftMargin: 5 * Theme.u
            rightMargin: 5 * Theme.u
            bottomMargin: 5 * Theme.u
        }
        spacing: 3 * Theme.u
    }
}
