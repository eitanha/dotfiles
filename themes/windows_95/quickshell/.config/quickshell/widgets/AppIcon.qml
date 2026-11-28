// An app's icon by desktop-entry name, trying in turn: the icon theme
// (Chicago95, then hicolor), an absolute path, /usr/share/pixmaps (where
// some apps, e.g. IDA, still put theirs) and finally a generic program icon.

import Quickshell
import QtQuick
import qs

Image {
    id: root

    property string name
    property int size: Theme.iconSize
    property int attempt: 0

    readonly property string fallback: Quickshell.iconPath("application-x-executable")
    readonly property var candidates: {
        const n = name;
        if (!n)
            return [fallback];
        if (n.startsWith("/"))
            return [`file://${n}`, fallback];
        return [Quickshell.iconPath(n, true),
                ...["png", "svg", "xpm"].map(ext => `file:///usr/share/pixmaps/${n}.${ext}`),
                fallback].filter(c => c !== "");
    }

    width: size
    height: size
    sourceSize: Qt.size(size, size)
    fillMode: Image.PreserveAspectFit
    source: candidates[Math.min(attempt, candidates.length - 1)]

    onNameChanged: attempt = 0
    // deferred: an Error can arrive while `source` is still being assigned
    onStatusChanged: if (status === Image.Error) Qt.callLater(next)

    function next(): void {
        if (attempt < candidates.length - 1)
            attempt++;
    }
}
