// A background that fades in while `hovered`.

import QtQuick
import qs

Rectangle {
    property bool hovered
    property color hoverColor: Theme.bg2

    // fade from a transparent hoverColor, not "transparent" (which is
    // transparent black and would dim through dark grays mid-fade)
    color: Qt.rgba(hoverColor.r, hoverColor.g, hoverColor.b, hovered ? 1 : 0)

    Behavior on color {
        ColorAnimation { duration: Theme.hoverFadeMs }
    }
}
