#!/usr/bin/env bash
# Bootstrap: hand off to the installer for this OS.
#   Linux: ./install.sh [theme]                  (common/install-linux.py; default theme: gruvbox)
#   macOS: ./install.sh [--no-brew] [--dry-run]  (common/install-mac.py; terminal + desktop, gruvbox)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

if [[ "$(uname)" == Darwin ]]; then
    exec python3 common/install-mac.py "$@"
fi
exec python3 common/install-linux.py "$@"
