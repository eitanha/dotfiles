#!/usr/bin/env bash
# Bootstrap: stow every common/ package, then activate a theme.
#   ./install.sh [theme]     (default: gruvbox)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
command -v stow >/dev/null || { echo "install.sh: GNU stow is required" >&2; exit 1; }

# where each theme links its wallpaper, and waypaper's folder
mkdir -p "$HOME/Pictures/Wallpapers"

mapfile -t pkgs < <(cd common && ls -d */ | tr -d /)
stow -d common -t "$HOME" "${pkgs[@]}"
echo "stowed common: ${pkgs[*]}"

exec common/bin/.local/bin/theme set "${1:-gruvbox}"
