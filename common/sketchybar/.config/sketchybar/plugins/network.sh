#!/bin/bash
# The interface carrying the default route (en0, ...), or a gray dash when
# offline, like NetworkWidget.qml. Runs on wifi_change and wake, plus a
# 60s fallback for wired changes.

source "$CONFIG_DIR/colors.sh"

iface=$(route -n get default 2>/dev/null | awk '/interface:/ {print $2}')
if [[ -n "$iface" ]]; then
    sketchybar --set "$NAME" icon.color="$AQUA" label="$iface" label.color="$FG"
else
    sketchybar --set "$NAME" icon.color="$GRAY" label="—" label.color="$GRAY"
fi
