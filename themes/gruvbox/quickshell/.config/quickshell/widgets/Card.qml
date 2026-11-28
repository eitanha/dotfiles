// A popup card with a small gray title; children stack below it.

import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: card

    property string title
    default property alias content: body.data

    Layout.fillWidth: true
    implicitHeight: body.implicitHeight + 24
    color: Theme.bg1

    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        SmallText { text: card.title; color: Theme.gray }
    }
}
