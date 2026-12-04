#!/bin/bash
# Workspace row: show the occupied workspaces and the focused one; focused in
# green, the rest gray (Workspaces.qml). Runs on aerospace_workspace_change
# (sent by aerospace.toml), app switches and window changes, never on a timer.

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
source "$CONFIG_DIR/colors.sh"

focused="${FOCUSED:-$(aerospace list-workspaces --focused)}"
occupied=" $(aerospace list-workspaces --monitor all --empty no | tr '\n' ' ') "

args=()
for sid in 1 2 3 4 5 6 7 8 9 10; do
    if [[ "$sid" == "$focused" ]]; then
        args+=(--set "space.$sid" drawing=on label.color="$GREEN")
    elif [[ "$occupied" == *" $sid "* ]]; then
        args+=(--set "space.$sid" drawing=on label.color="$GRAY")
    else
        args+=(--set "space.$sid" drawing=off)
    fi
done
sketchybar "${args[@]}"
