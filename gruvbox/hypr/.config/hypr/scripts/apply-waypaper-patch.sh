#!/bin/sh
# Applies the search-performance patch to waypaper's app.py.
#
# What it does (only if waypaper's code still matches upstream 2.9):
#   1. Debounces the grid rebuild while typing (250 ms) instead of rebuilding
#      the entire wallpaper grid on every single keystroke.
#   2. Caps the rebuilt grid to 100 results while a search query is active,
#      so each rebuild stays fast even with hundreds of wallpapers.
#
# Usage:  sudo ~/.config/hypr/scripts/apply-waypaper-patch.sh
#         (optional argument: path to app.py, defaults to the system one)
#
# Re-run this after every waypaper package update. It aborts safely without
# touching anything if waypaper's code has changed and can no longer be
# patched automatically.

set -eu

TARGET="${1:-/usr/lib/python3.14/site-packages/waypaper/app.py}"

[ -f "$TARGET" ] || { echo "waypaper app.py not found at: $TARGET" >&2; exit 1; }

python3 - "$TARGET" <<'PYEOF'
import pathlib
import sys

target = pathlib.Path(sys.argv[1])
src = target.read_text()

if "_search_debounce_id" in src:
    print("already patched, nothing to do")
    sys.exit(0)

old_handler = '''    def on_search_entry_changed(self, entry, event=None):
        """This function is triggered when the user types in the search field"""
        self.load_image_grid()
'''
new_handler = '''    def on_search_entry_changed(self, entry, event=None):
        """This function is triggered when the user types in the search field"""
        # PATCHED (apply-waypaper-patch.sh): debounce the full grid rebuild
        # so typing stays responsive on large wallpaper folders.
        if getattr(self, "_search_debounce_id", None):
            GLib.source_remove(self._search_debounce_id)
        self._search_debounce_id = GLib.timeout_add(250, self._debounced_reload)

    def _debounced_reload(self):
        """PATCHED: rebuild the grid once typing has paused for 250ms"""
        self._search_debounce_id = None
        self.load_image_grid()
        return False
'''

old_filter = '''        return thumbnails, image_names, image_paths
'''
new_filter = '''        # PATCHED (apply-waypaper-patch.sh): cap the number of grid widgets
        # rebuilt while a search query is active; refine the query to see more.
        if search_query and len(image_names) > 100:
            image_names = image_names[:100]
            thumbnails = thumbnails[:100]
            image_paths = image_paths[:100]
        return thumbnails, image_names, image_paths
'''

if src.count(old_handler) != 1:
    print("ABORT: search handler no longer matches upstream - not patching", file=sys.stderr)
    sys.exit(1)
if src.count(old_filter) != 1:
    print("ABORT: filter return no longer matches upstream - not patching", file=sys.stderr)
    sys.exit(1)

src = src.replace(old_handler, new_handler)
src = src.replace(old_filter, new_filter)
target.write_text(src)
print("patched OK:", target)
PYEOF
