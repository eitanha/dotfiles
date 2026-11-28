// A Task Manager style history graph: a green line over a dark green grid
// on black, in a sunken frame. `values` run 0 to `max`, oldest on the left.

import QtQuick
import QtQuick.Shapes
import qs

Bevel {
    id: root

    property list<real> values
    property real max: 100
    property color lineColor: Theme.graphLine

    readonly property int cell: 6 * Theme.u

    style: "sunken"
    face: Theme.graphBg

    Item {
        id: plot
        anchors.fill: parent
        clip: true

        Repeater {
            model: Math.ceil(plot.width / root.cell)
            Rectangle {
                required property int index
                x: index * root.cell
                width: 1
                height: plot.height
                color: Theme.graphGrid
            }
        }

        Repeater {
            model: Math.ceil(plot.height / root.cell)
            Rectangle {
                required property int index
                y: plot.height - 1 - index * root.cell
                width: plot.width
                height: 1
                color: Theme.graphGrid
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.GeometryRenderer   // hard pixels, like the original

            ShapePath {
                strokeColor: root.lineColor
                strokeWidth: Theme.u
                fillColor: "transparent"
                joinStyle: ShapePath.MiterJoin

                PathPolyline {
                    path: root.values.map((v, i) => Qt.point(
                        root.values.length > 1 ? i * plot.width / (root.values.length - 1) : plot.width,
                        (plot.height - Theme.u) * (1 - Math.min(v / Math.max(root.max, 1), 1))))
                }
            }
        }
    }
}
