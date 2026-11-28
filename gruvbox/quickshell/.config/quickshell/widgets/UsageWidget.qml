// CPU / RAM / GPU / TEMP row. Hovering raises one capsule behind the
// whole row; the hovered stat itself brightens. Click for details.

import QtQuick
import qs
import qs.services

Item {
    id: root

    // value -1 means "not known yet" and renders as "--"
    component Stat: BarLabel {
        required property string name
        required property int value
        required property int level
        property string unit: "%"

        padding: 7
        implicitHeight: Theme.barHeight - 10
        acceptedButtons: Qt.NoButton    // clicks fall through to the pill
        text: name + " " + (value < 0 ? "--" : value + unit)
        color: Theme.levelColor(level, Theme.fg)
        hoverColor: level > 0 ? color : Theme.fg0   // warning colors stay put
    }

    implicitWidth: pill.width + 12      // fixed 6px channel each side
    implicitHeight: Theme.barHeight

    HoverFill {
        id: pill
        anchors.centerIn: parent
        width: row.implicitWidth
        height: Theme.barHeight - 10
        radius: height / 2
        hovered: hover.hovered || popup.visible

        HoverHandler { id: hover }

        MouseArea {
            anchors.fill: parent
            onClicked: popup.visible = !popup.visible
        }

        Row {
            id: row
            anchors.centerIn: parent

            Stat { name: "CPU";  value: CpuInfo.usage;  level: CpuInfo.level }
            Stat { name: "RAM";  value: MemInfo.usage;  level: MemInfo.level }
            Stat { name: "GPU";  value: GpuInfo.usage;  level: GpuInfo.level }
            Stat { name: "TEMP"; value: TempInfo.temperature; level: TempInfo.level; unit: "°C" }
        }
    }

    UsagePopup {
        id: popup
        anchor.item: root
    }
}
