// A thin vertical rule between bar sections.

import QtQuick
import qs

Item {
    implicitWidth: 9
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.centerIn: parent
        width: 1
        height: Theme.barHeight / 2
        color: Theme.bg3
    }
}
