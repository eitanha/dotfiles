// The title bar close button's 8x7 pixel "X", scaled by Theme.u.

import QtQuick
import qs

Item {
    id: root

    property color color: Theme.dark

    // the two diagonals, two pixels thick: row -> filled columns
    readonly property var pixels: [[0, 1, 6, 7], [1, 2, 5, 6], [2, 3, 4, 5], [3, 4], [2, 3, 4, 5], [1, 2, 5, 6], [0, 1, 6, 7]]

    width: 8 * Theme.u
    height: 7 * Theme.u

    Repeater {
        model: root.pixels

        Repeater {
            id: row
            required property var modelData
            required property int index
            model: modelData

            Rectangle {
                required property int modelData
                x: modelData * Theme.u
                y: row.index * Theme.u
                width: Theme.u
                height: Theme.u
                color: root.color
            }
        }
    }
}
