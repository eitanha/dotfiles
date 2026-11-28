// A Win95 push button. `checked` holds it down (Start while its menu is
// open, the focused window's task button); `dithered` also fills it with
// the checkerboard Win95 used for latched toggles. Content shifts one pixel
// down-right while the button is down, as the original did.
//
// Children go in `contents`; give the button an implicitWidth or a size.

import QtQuick
import qs

MouseArea {
    id: root

    property bool checked: false
    // fill `checked` with the checkerboard: Win95 did for latched toggles (the
    // focused task), not for buttons merely held in by their menu (Start)
    property bool dithered: false
    property int padding: 2 * Theme.u
    readonly property bool down: checked || (pressed && containsMouse)
    // bevel width: size a button as content + 2 * (inset + padding)
    readonly property int inset: bevel.inset
    default property alias content: inner.data

    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    hoverEnabled: true
    implicitHeight: Theme.buttonHeight

    Bevel {
        id: bevel
        anchors.fill: parent
        style: root.down ? "pressed" : "raised"

        // 2x2 (Win95-)pixel checkerboard of white and face gray
        Image {
            visible: root.dithered && root.checked && !root.pressed
            anchors.fill: parent
            fillMode: Image.Tile
            smooth: false
            // rgb() fills, not "#": Qt doesn't percent-decode data: URLs
            source: {
                const u = Theme.u, rgb = c => `rgb(${[c.r, c.g, c.b].map(v => Math.round(v * 255))})`;
                return `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='${2 * u}' height='${2 * u}' shape-rendering='crispEdges'>`
                    + `<rect width='${2 * u}' height='${2 * u}' fill='${rgb(Theme.face)}'/>`
                    + `<rect width='${u}' height='${u}' fill='${rgb(Theme.white)}'/>`
                    + `<rect x='${u}' y='${u}' width='${u}' height='${u}' fill='${rgb(Theme.white)}'/></svg>`;
            }
        }
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: bevel.inset + root.padding
        anchors.leftMargin: bevel.inset + root.padding + (root.down ? Theme.u : 0)
        anchors.topMargin: bevel.inset + (root.down ? Theme.u : 0)
        anchors.bottomMargin: bevel.inset - (root.down ? Theme.u : 0)
    }
}
