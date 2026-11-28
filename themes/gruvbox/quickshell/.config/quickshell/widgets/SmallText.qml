// Popup body text: small, and elided when it runs out of room.

import QtQuick
import qs

StyledText {
    font.pixelSize: Theme.fontSizeSmall
    elide: Text.ElideRight
}
