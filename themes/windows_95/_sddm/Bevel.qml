// A Win95 3D edge: two lines of `u` px on each side. Top/left take the
// tl colors, bottom/right the br ones (drawn last, so they own the corners).
// The presets: "window" (dialog frame), "raised" (button), "pressed",
// "sunken" (text box).

import QtQuick

Item {
    id: bevel
    property int u: 1
    property string style: "raised"

    readonly property var ladders: ({
        window:  ["#dfdfdf", "#ffffff", "#808080", "#000000"],
        raised:  ["#ffffff", "#dfdfdf", "#808080", "#000000"],
        pressed: ["#000000", "#808080", "#dfdfdf", "#ffffff"],
        sunken:  ["#808080", "#000000", "#dfdfdf", "#ffffff"]
    })
    readonly property var c: ladders[style]

    // outer top/left
    Rectangle { x: 0; y: 0; width: bevel.width; height: bevel.u; color: bevel.c[0] }
    Rectangle { x: 0; y: 0; width: bevel.u; height: bevel.height; color: bevel.c[0] }
    // inner top/left
    Rectangle { x: bevel.u; y: bevel.u; width: bevel.width - 2 * bevel.u; height: bevel.u; color: bevel.c[1] }
    Rectangle { x: bevel.u; y: bevel.u; width: bevel.u; height: bevel.height - 2 * bevel.u; color: bevel.c[1] }
    // inner bottom/right
    Rectangle { x: bevel.u; y: bevel.height - 2 * bevel.u; width: bevel.width - 2 * bevel.u; height: bevel.u; color: bevel.c[2] }
    Rectangle { x: bevel.width - 2 * bevel.u; y: bevel.u; width: bevel.u; height: bevel.height - 2 * bevel.u; color: bevel.c[2] }
    // outer bottom/right
    Rectangle { x: 0; y: bevel.height - bevel.u; width: bevel.width; height: bevel.u; color: bevel.c[3] }
    Rectangle { x: bevel.width - bevel.u; y: 0; width: bevel.u; height: bevel.height; color: bevel.c[3] }
}
