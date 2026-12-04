# airgap/

Puts these dotfiles, and every package they need, onto a USB drive for an Arch machine
with no internet, one whose network has an internal AUR and a mirror of the official repos.

```
deps.toml        the list of everything the dotfiles need (edit this)
build.py         builds / updates the drive from deps.toml
nvim-bundle.lua  run by build.py in a headless nvim to download plugins, parsers and LSP servers
pkgbuilds/       packages that exist nowhere else (dotfiles-nvim-bundle)
```

## Use

Mount the drive (ext4, so the repo's symlinks survive), then:

```sh
airgap/build.py build /mnt/usb      # first time and every update
airgap/build.py check               # just: does deps.toml cover what the configs run?
```

The drive ends up with:

```
README.md    install / update steps for the airgapped side (generated)
dotfiles/    this repo: working tree, .git and the hyprland-plugins clone
packages/    <name>-<ver>.src.tar.gz per package, MANIFEST.txt, UPLOAD.txt
```

Take it over and follow its README.md. On updates, `packages/UPLOAD.txt` lists the
tarballs that changed since the last run against that drive: only those need uploading.
The dotfiles are transferred with `cp -a` both times: on an update, `~/dotfiles` is
replaced with the drive's copy. Change them on the connected machine, not on the airgap.

## Adding a dependency

Add a line to the matching `[packages.<group>]` table in `deps.toml`, then run
`build.py build` again:

```toml
[packages.desktop]
some-tool = "what uses it"
```

The group name is only for humans. Leave out where the package comes from: each
name is checked against:

1. **official repos** (anything `pacman -S` can install here). The airgap's mirror has it, so it
   only goes into the drive's README and into `dotfiles-deps`.
2. **`pkgbuilds/<name>/`**: our own package.
3. **the AUR**: cloned and packed, along with every AUR-only package it depends on.

Neovim plugins, and the parsers and Mason packages that the nvim config's `languages.lua`
lists, need no entry. The two other tables:

```toml
[mason]    # Mason packages no language in languages.lua lists (Mason's names)
marksman  = "markdown"
marksman  = { version = "...", note = "pinned: why" }

[ignore]   # commands `check` skips: optional or macOS-only
pbcopy = "macOS clipboard"
```

The script rejects any other section, a package listed twice and a malformed entry,
so a typo fails loudly instead of quietly changing what a line means.

`check` also runs at the start of every build. It scans the configs for programs they
run (`hl.exec_cmd(...)`, QML `command: [...]`, `spawn()` / `have()` in `theme.py`, `.zshrc`
aliases, hypridle) and warns about any that no package in `deps.toml` provides. It's a
heuristic: it catches the usual case ("I bound a key to a new tool"), not every case.

## What a build does

For every custom and AUR package, dependencies first:

1. **Sources.** `makepkg --allsource` makes a tarball holding the PKGBUILD, .SRCINFO and
   every source file, with git sources as full clones. The airgap builds from it with no network.
2. **Downloads during the build.** Some builds fetch more than their sources: Rust crates,
   Go modules, npm packages. If a package's makedepends include `cargo`, `go`, `npm` or similar, it
   is built once here with those caches redirected, and the result is added to the tarball
   as `airgap-fetch-cache.tar.gz`. A snippet appended to its PKGBUILD points
   cargo/go/npm at that cache in offline mode.
3. **Offline test.** The tarball is unpacked and built again inside a network namespace
   with no network (`unshare -n`) and empty cargo/go/npm caches. The test is as close
   to a fresh airgapped machine as a local run gets. A package that fails is reported and left
   off the drive.

Then two generated packages:

- **`dotfiles-nvim-bundle`**: a headless nvim on throwaway XDG dirs, run once per theme.
  It installs the plugins at `lazy-lock.json`'s commits, blink.cmp's prebuilt fuzzy matcher,
  and the tree-sitter parsers and Mason packages (servers, formatters, debug adapters) that
  `lua/plugins/config/languages.lua` lists, plus deps.toml's `[mason]` table. The result is packaged into `/usr/share/dotfiles-nvim-bundle`. Users copy it
  into `~/.local/share/nvim` with `dotfiles-nvim-bundle-install`.
- **`dotfiles-deps`**: an empty meta-package that depends on everything in `deps.toml`.
  Installing it on the airgap pulls in the whole set.

Finally it refreshes the hyprland-plugins clone (`_hyprbars/hyprbars.py fetch`). It rsyncs the
repo to `dotfiles/`, skipping what git ignores but keeping that clone. It syncs
`packages/`, removing tarballs that aren't wanted any more, and writes the drive's README.

## Cache

Everything is kept in `~/.cache/dotfiles-airgap/`:

| | |
|---|---|
| `aur/` | AUR clones (`git pull`ed each run) |
| `out/` | the finished tarballs |
| `state.json` | what each tarball was built from |
| `logs/<pkg>.log` | full makepkg output: look here when a package fails |

A package is repacked only when what it's built from changes. For an AUR package that's
the AUR repo's commit. For the nvim bundle it's the nvim config, the themes' nvim dirs,
the bundle's PKGBUILD, `nvim-bundle.lua` and the Mason list. For `dotfiles-deps` it's the
package list. `-git` packages only change when their AUR PKGBUILD does. Add
`--refresh-vcs` to repack them with newer upstream code. Generated packages are versioned
by date (`2026.11.29`), with a pkgrel bump if they change twice in a day.

`--no-verify` skips the offline test builds. It's faster, but a package that needs the
network then fails only on the airgap.

## When a package fails

- **Missing makedepends here.** Packages with download caches (step 2) and the offline test are real
  builds, so their makedepends must be installed on this machine. The log says which
  are missing.
- **Fails the offline test.** The build downloads something that step 2 didn't catch,
  for example because the PKGBUILD sets its own `CARGO_HOME`. Copy the PKGBUILD into
  `pkgbuilds/<name>/`, make it offline (see `OFFLINE_SNIPPET` in `build.py` for the
  pattern), and rebuild. A custom PKGBUILD wins over the AUR one of the same name.
- **Not found.** The name isn't an official package, a provide, or on the AUR. Check the
  spelling, or give it a PKGBUILD in `pkgbuilds/`.
