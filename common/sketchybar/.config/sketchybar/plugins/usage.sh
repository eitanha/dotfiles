#!/bin/bash
# CPU and memory use in percent, colored at the same thresholds as the
# Quickshell services (CpuInfo: 70/90, MemInfo: 75/90). One run every 5s
# sets both items.

source "$CONFIG_DIR/colors.sh"

ncpu=$(sysctl -n hw.ncpu)
cpu=$(ps -A -o %cpu= | awk -v n="$ncpu" '{s += $1} END {printf "%d", s / n}')
(( cpu > 100 )) && cpu=100

# used = active + wired + compressed pages, like Activity Monitor's "Memory Used"
mem=$(vm_stat | awk -v total="$(sysctl -n hw.memsize)" '
    /page size of/              { page = $8 }
    /Pages active/              { used += $3 }
    /Pages wired down/          { used += $4 }
    /occupied by compressor/    { used += $5 }
    END { printf "%d", used * page * 100 / total }')

sketchybar --set cpu label="${cpu}%" label.color="$(level_color "$cpu" 70 90)" \
           --set memory label="${mem}%" label.color="$(level_color "$mem" 75 90)"
