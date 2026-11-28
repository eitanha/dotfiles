// A popup hanging centered below a bar widget (set `anchor.item`):
// a bordered panel whose children stack in a column. Click outside
// to close.

import Quickshell
import QtQuick
import QtQuick.Layouts
import qs

PopupWindow {
    default property alias content: column.data

    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.bottom: -6       // small gap below the bar
    grabFocus: true
    visible: false

    implicitWidth: 640
    implicitHeight: column.implicitHeight + 32
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        color: Theme.popupBg
        border.color: Theme.popupBorder

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12
        }
    }
}
