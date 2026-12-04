# CLAUDE.md

## Dependencies live in `airgap/deps.toml`

`airgap/deps.toml` is the single source of truth for every package the dotfiles need. It
feeds the airgap drive (`airgap/build.py`, see `airgap/README.md`), so a dependency missing
from it is missing on the airgapped machine.

Every change that adds a dependency adds it to `deps.toml` in the same change.
Dependencies include a program a config runs (`hl.exec_cmd`, a QML `command:`,
`spawn`/`have`/`run` in a `theme.py`, a shell alias), a font, an icon or SDDM base theme,
or a library a build needs. A change that drops the last use of a package removes its line.

- A pacman package goes in the matching `[packages.<group>]` table as `name = "what uses it"`.
  Use the package name, and leave out where it comes from: `build.py` checks the official
  repos first, then `airgap/pkgbuilds/`, then the AUR.
- A language's Mason packages (LSP servers, formatters, debug adapters) and tree-sitter
  parsers need no entry: the nvim bundle reads them from
  `common/nvim/.config/nvim/lua/plugins/config/languages.lua`. Only a Mason package no
  language lists goes in `[mason]`, as `name = "note"` or
  `name = { version = "...", note = "..." }` to pin a version. The system programs those
  packages run (`go`, `nodejs`, a JDK) still need a `[packages.<group>]` line.
- A command that's optional or macOS-only goes in `[ignore]`.
- A package that exists nowhere gets a PKGBUILD in `airgap/pkgbuilds/<name>/` and a `deps.toml` line.
- A dependency of a package the Mac installs (`MAC_COMMON` in `common/install-mac.py`) also goes in
  `[mac.brew]`, `[mac.cask]`, `[mac.git]`, `[mac.cargo]` or `[mac.manual]`.
- nvim plugins need no entry: the nvim bundle is built from `lazy-lock.json`.

Done when `python3 airgap/build.py check` prints `every command the configs run is covered`.
