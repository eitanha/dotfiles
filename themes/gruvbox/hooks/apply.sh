#!/usr/bin/env bash
# gruvbox: start its bar and set its wallpaper (runs after `theme set gruvbox`)

# launch as a Hyprland child, same as the login autostart in theme.lua
spawn() { hyprctl -q dispatch "hl.dsp.exec_cmd(\"$1\")" 2>/dev/null || setsid -f $1 >/dev/null 2>&1; }

pgrep -x quickshell >/dev/null || spawn quickshell

# also saves it as waypaper's pick, so `waypaper --restore` keeps it at login
command -v waypaper >/dev/null && spawn "waypaper --wallpaper $HOME/.local/share/wallpapers/gruvbox.png"
true
