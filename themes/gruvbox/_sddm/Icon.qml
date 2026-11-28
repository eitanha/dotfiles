// A line icon on a 24x24 grid, stroked in `color`, scaled to the item's width.

import QtQuick
import QtQuick.Shapes

Item {
    id: icon
    property string name
    property color color
    property real stroke: 1.6       // in grid units

    readonly property var paths: ({
        user: "M12 11.5a4 4 0 1 0 0-8a4 4 0 1 0 0 8z M4.5 20.5c0-4 3.4-6 7.5-6s7.5 2 7.5 6",
        lock: "M6 10.5h12v10H6z M8.5 10.5v-3a3.5 3.5 0 0 1 7 0v3",
        power: "M12 3v8 M7.4 6.4a8 8 0 1 0 9.2 0",
        reboot: "M19.5 12a7.5 7.5 0 1 1-2.2-5.3 M18 3v3.9h-3.9",
        suspend: "M19.5 14.5a8 8 0 1 1-9.9-10a6.5 6.5 0 0 0 9.9 10z",
        hibernate: "M12 3.5v17 M4.6 7.75l14.8 8.5 M4.6 16.25l14.8-8.5 M9.5 4.5l2.5 2 2.5-2 M9.5 19.5l2.5-2 2.5 2",
        up: "M7 14.5l5-5 5 5"
    })

    implicitWidth: 24
    implicitHeight: 24

    Shape {
        width: 24
        height: 24
        anchors.centerIn: parent
        scale: icon.width / 24
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: icon.color
            strokeWidth: icon.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: icon.paths[icon.name] ?? "" }
        }
    }
}
