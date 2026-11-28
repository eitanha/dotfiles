// Text in the shell font, with color changes faded in.

import QtQuick
import qs

Text {
    color: Theme.fg
    font.family: Theme.fontName
    font.pixelSize: Theme.fontSize

    Behavior on color {
        ColorAnimation { duration: Theme.hoverFadeMs }
    }
}
