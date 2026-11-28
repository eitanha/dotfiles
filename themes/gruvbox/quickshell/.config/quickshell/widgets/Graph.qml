// Area graph of `values` (0 to `max`), oldest on the left, stretched to fill.

import QtQuick
import QtQuick.Shapes
import qs

Shape {
    id: root

    property list<real> values
    property color color: Theme.aqua
    property real max: 100

    readonly property var points: values.map((v, i) => Qt.point(
        values.length > 1 ? i * width / (values.length - 1) : width,
        height * (1 - Math.min(v / Math.max(max, 1), 1))))

    preferredRendererType: Shape.CurveRenderer     // antialiased

    // translucent area under the line
    ShapePath {
        strokeColor: "transparent"
        fillColor: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.15)
        PathPolyline {
            path: root.points.length
                ? [Qt.point(0, root.height), ...root.points, Qt.point(root.width, root.height)]
                : []
        }
    }

    ShapePath {
        strokeColor: root.color
        strokeWidth: 2
        fillColor: "transparent"
        PathPolyline { path: root.points }
    }
}
