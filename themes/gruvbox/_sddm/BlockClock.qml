// A tty-clock: `text` ("01:37") drawn in square blocks on a 3x5 grid, over a
// hard offset shadow.

import QtQuick

Item {
    id: clock
    property string text
    property real p: 24             // one block
    property color color
    property color shadow

    readonly property var glyphs: ({
        "0": ["111", "101", "101", "101", "111"],
        "1": ["110", "010", "010", "010", "111"],
        "2": ["111", "001", "111", "100", "111"],
        "3": ["111", "001", "111", "001", "111"],
        "4": ["101", "101", "111", "001", "001"],
        "5": ["111", "100", "111", "001", "111"],
        "6": ["111", "100", "111", "101", "111"],
        "7": ["111", "001", "001", "001", "001"],
        "8": ["111", "101", "111", "101", "111"],
        "9": ["111", "101", "111", "001", "111"],
        ":": ["0", "1", "0", "1", "0"]
    })

    implicitWidth: face.width + p / 3
    implicitHeight: face.height + p / 3

    component Face: Row {
        id: f
        property color tint
        spacing: clock.p
        Repeater {
            model: clock.text.split("")
            Grid {
                required property string modelData
                readonly property var rows: clock.glyphs[modelData] ?? []
                columns: rows.length ? rows[0].length : 0
                Repeater {
                    model: parent.rows.join("").split("")
                    Rectangle {
                        required property string modelData
                        width: clock.p
                        height: clock.p
                        color: modelData === "1" ? f.tint : "transparent"
                    }
                }
            }
        }
    }

    Face { x: clock.p / 3; y: clock.p / 3; tint: clock.shadow }
    Face { id: face; tint: clock.color }
}
