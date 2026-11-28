// Text in the Win95 UI font.

import QtQuick
import qs

Text {
    color: Theme.text
    font.family: Theme.fontName
    font.pixelSize: Theme.fontSize
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
