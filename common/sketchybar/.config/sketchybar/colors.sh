#!/bin/bash
# Gruvbox, the same palette as the Quickshell bar's Theme.qml, as 0xAARRGGBB.

export BG1=0xff3c3836     # the bar
export BG3=0xff665c54     # separators
export FG=0xffebdbb2
export FG2=0xffd5c4a1
export GRAY=0xff928374    # unfocused workspaces, disconnected
export GREEN=0xff98971a   # focused workspace
export YELLOW=0xfffabd2f  # warning
export RED=0xfffb4934     # critical
export ORANGE=0xfffe8019
export AQUA=0xff8ec07c
export BLUE=0xff83a598
export PURPLE=0xffd3869b

# a 0-100 value as fg / yellow / red, like Theme.levelColor
# usage: level_color VALUE WARN CRIT
level_color() {
    if   (( $1 >= $3 )); then echo "$RED"
    elif (( $1 >= $2 )); then echo "$YELLOW"
    else echo "$FG"
    fi
}
