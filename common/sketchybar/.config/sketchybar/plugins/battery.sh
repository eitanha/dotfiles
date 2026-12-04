#!/bin/bash
# Battery percent; hidden on Macs without one. Yellow under 30%, red under
# 15%, unless charging.

source "$CONFIG_DIR/colors.sh"

info=$(pmset -g batt)
pct=$(grep -Eo '[0-9]+%' <<<"$info" | head -1 | tr -d %)
if [[ -z "$pct" ]]; then
    sketchybar --set "$NAME" drawing=off --set sep.battery drawing=off
    exit 0
fi

if   [[ "$info" == *"AC Power"* ]]; then icon=󰂄; color="$GREEN"
elif (( pct < 15 )); then icon=󰂃; color="$RED"
elif (( pct < 30 )); then icon=󰁼; color="$YELLOW"
elif (( pct < 70 )); then icon=󰁿; color="$FG"
else icon=󰁹; color="$FG"
fi
sketchybar --set "$NAME" drawing=on icon="$icon" icon.color="$color" label="${pct}%"
