// A Win95 progress bar: navy blocks in a shallow well. `fraction` is 0-1.

import QtQuick
import qs

Bevel {
    id: root

    property real fraction
    readonly property int block: 5 * Theme.u
    readonly property int gap: Theme.u

    style: "status"
    padding: Theme.u
    implicitHeight: 10 * Theme.u

    Row {
        height: parent.height
        spacing: root.gap

        Repeater {
            // whole blocks only, as the original drew them
            model: Math.round(Math.min(Math.max(root.fraction, 0), 1)
                * Math.floor((root.width - 2 * root.inset - 2 * root.padding + root.gap) / (root.block + root.gap)))

            Rectangle {
                width: root.block
                height: parent.height
                color: Theme.selection
            }
        }
    }
}
