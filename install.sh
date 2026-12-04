#!/usr/bin/env bash
# Bootstrap: stow every common/ package, then activate a theme.
#   ./install.sh [theme]     (default: gruvbox)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

# macOS: terminal tools only (nvim, kitty, zsh, claude, ...), always gruvbox
if [[ "$(uname)" == Darwin ]]; then
    exec python3 install-mac.py "$@"
fi

command -v stow >/dev/null || { echo "install.sh: GNU stow is required" >&2; exit 1; }

# where each theme links its wallpaper, and waypaper's folder
mkdir -p "$HOME/Pictures/Wallpapers"
# real dirs, so stow links into them: on a fresh home it would otherwise
# fold all of ~/.local (or ~/.config) into the repo as one symlink, and
# everything apps write there would land in common/
mkdir -p "$HOME/.config" "$HOME/.local/bin" "$HOME/.local/share" "$HOME/.local/state"

pkgs=()
for d in common/*/; do pkgs+=("$(basename "$d")"); done
stow -d common -t "$HOME" "${pkgs[@]}"
echo "stowed common: ${pkgs[*]}"

exec common/bin/.local/bin/theme set "${1:-gruvbox}"
