# CLAUDE.md

## Dependencies live in `airgap/deps.md`

`airgap/deps.md` is the single source of truth for every package the dotfiles need. It
feeds the airgap drive (`airgap/build.py`, see `airgap/README.md`), so a dependency missing
from it is missing on the airgapped machine.

Every change that adds a dependency adds it to `deps.md` in the same change, under the
matching section. Dependencies include a program a config runs (`hl.exec_cmd`, a QML
`command:`, `spawn`/`have`/`run` in a `theme.py`, a shell alias), a font, an icon or SDDM
base theme, or a library a build needs. A change that drops the last use of a package
removes its line.

- Write it as `` - `pkgname` — what uses it ``. Use the package name, and leave out where
  it comes from: `build.py` checks the official repos first, then `airgap/pkgbuilds/`, then the AUR.
- An extra Mason LSP server goes under **Mason**.
- A command that's optional or macOS-only goes under **Ignored commands**.
- A package that exists nowhere gets a PKGBUILD in `airgap/pkgbuilds/<name>/` and a `deps.md` line.
- nvim plugins and tree-sitter parsers need no entry: the nvim bundle is built from
  `lazy-lock.json` and `lua/plugins/treesitter.lua`.

Done when `python3 airgap/build.py check` prints `every command the configs run is covered`.
