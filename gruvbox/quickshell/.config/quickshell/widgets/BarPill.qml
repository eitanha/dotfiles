// A capsule that lights up behind its contents on hover, or while
// `active` (e.g. its popup is open). A click anywhere on it emits
// clicked(). Fill it with PillLabels.

import QtQuick
import qs

Item {
    id: root

    default property alias content: row.data
    property bool active
    signal clicked

    implicitWidth: pill.width + 12      // fixed 6px channel each side
    implicitHeight: Theme.barHeight

    HoverFill {
        id: pill
        anchors.centerIn: parent
        width: row.implicitWidth
        height: Theme.pillHeight
        radius: height / 2
        hovered: hover.hovered || root.active

        HoverHandler { id: hover }

        MouseArea {
            anchors.fill: parent
            onClicked: root.clicked()
        }

        Row {
            id: row
            anchors.centerIn: parent
        }
    }
}
