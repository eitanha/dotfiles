// Entry point: one Bar per screen, added/removed as monitors come and go.

import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }
}
