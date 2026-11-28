// A Win95 3D frame: up to two rings of Theme.u-wide lines drawn inside the
// item, each ring with a top-left and a bottom-right color, around a face.
// Children go in `contents`, inside the rings plus `padding`.
//
//   raised   buttons             white/black outside, light/shadow inside
//   pressed  held buttons        the raised rings inverted
//   window   menus, dialogs      light/black outside, white/shadow inside
//   sunken   text fields, lists  shadow/white outside, black/light inside
//   status   the tray well       a single shadow/white ring

import QtQuick
import qs

Item {
    id: root

    property string style: "raised"
    property color face: Theme.face
    property int padding: 0
    default property alias content: contents.data

    readonly property var rings: ({
        raised:  [[Theme.white, Theme.dark],   [Theme.light, Theme.shadow]],
        pressed: [[Theme.dark, Theme.white],   [Theme.shadow, Theme.light]],
        window:  [[Theme.light, Theme.dark],   [Theme.white, Theme.shadow]],
        sunken:  [[Theme.shadow, Theme.white], [Theme.dark, Theme.light]],
        status:  [[Theme.shadow, Theme.white]],
    })[style] ?? []
    readonly property int inset: rings.length * Theme.u

    Rectangle {
        anchors.fill: parent
        anchors.margins: root.inset
        color: root.face
    }

    Repeater {
        model: root.rings

        Item {
            id: ring
            required property var modelData
            required property int index
            readonly property int o: index * Theme.u     // offset of this ring
            readonly property int u: Theme.u
            anchors.fill: parent

            // top-left pair stops one pixel short, so the bottom-right
            // color owns the corners (as in the original)
            Rectangle { x: ring.o; y: ring.o; width: root.width - 2 * ring.o - ring.u; height: ring.u; color: ring.modelData[0] }
            Rectangle { x: ring.o; y: ring.o; width: ring.u; height: root.height - 2 * ring.o - ring.u; color: ring.modelData[0] }
            Rectangle { x: ring.o; y: root.height - ring.o - ring.u; width: root.width - 2 * ring.o; height: ring.u; color: ring.modelData[1] }
            Rectangle { x: root.width - ring.o - ring.u; y: ring.o; width: ring.u; height: root.height - 2 * ring.o; color: ring.modelData[1] }
        }
    }

    Item {
        id: contents
        anchors.fill: parent
        anchors.margins: root.inset + root.padding
    }
}
