# dotfiles

GNU stow, split into a shared base and swappable themes. A theme is a whole
rice (bar, launcher, lock screen, GTK, decorations, wallpaper), not a palette.

```
common/            stow packages used by every theme (nvim, zsh, herdr, hypr/kitty behavior, bin/theme, ...)
themes/<name>/     one theme
  theme.py         its installer: class Theme with install() / uninstall()
  <wallpaper>      its default wallpaper, linked into ~/Pictures/Wallpapers (set_wallpaper)
  <app>/           stow packages owned by the theme (quickshell, wofi, gtk, kitty look, hypr look, ...)
  _sddm/           its login screen: an SDDM theme (see below), not stowed
common/install-*.py  the per-OS installers ./install.sh runs (plain files, not stow packages)
lib/dotfiles.py    helpers for theme.py files (StowTheme base class, stow, spawn, kill, reloads)
legacy/            old X11 setup (i3, polybar, picom), not stowed
```

## Install / switch

```sh
./install.sh [theme]     # stow common/ (minus the Mac-only desktop), then activate a theme (default: gruvbox)
theme list               # * marks the active theme
theme set <name>         # old theme's uninstall(), then the new theme's install()
```

`theme` only orchestrates. It finds themes (any `themes/*/` with a `theme.py`), records
the active one in `~/.local/state/dotfiles/theme`, and rolls back to the old theme
if `install()` raises.

## macOS

On a Mac, `./install.sh` runs `common/install-mac.py` instead (Linux runs
`common/install-linux.py`). Always gruvbox: the terminal setup (nvim, kitty, zsh,
Claude Code, herdr, fastfetch, bat) and a Hyprland-style desktop:

- **AeroSpace** (`common/aerospace`): tiling with the Hyprland binds, Option in place
  of Super (alt-hjkl focus, alt-shift-hjkl move, alt-1..0 workspaces, alt-enter
  kitty, alt-q close, alt-shift-s resize mode, alt-shift-r reload).
- **SketchyBar** (`common/sketchybar`): the Quickshell bar's layout, event-driven.
- **JankyBorders** (`common/borders`): green focused / gray unfocused borders.
- macOS settings (`DEFAULTS` in install-mac.py): auto-hide the menu bar and Dock,
  Ctrl+Cmd+drag to move windows, fast key repeat.

These three packages are Mac only: install-linux.py skips them. It doesn't stow
Hyprland, quickshell, GTK or SDDM, and doesn't set up the `theme` switcher. On the
first run, allow AeroSpace under Privacy & Security > Accessibility, and log out
once.

```sh
./install.sh             # brew/git/cargo installs from deps.toml's [mac.*], then stow
./install.sh --no-brew   # configs only
./install.sh --dry-run   # print what would change
```

Old links into this repo that no longer match a package are removed, and real
files in the way are kept as `<name>.pre-dotfiles-<time>`.

## Writing a theme

Each theme installs itself. `theme.py` defines `class Theme`, which must be a
`BaseTheme` (abstract: `install()` / `uninstall()`). Subclass `BaseTheme` directly
for a theme that does its own thing, or `StowTheme`, the stow implementation. Its
`install()` stows every subdirectory of the theme as a package, unfolds any
shared common/ package (see below) and reloads hyprland, kitty, ghostty and gtk. You add
your own steps around it:

```python
from dotfiles import StowTheme, kill, spawn

class Theme(StowTheme):
    def install(self):
        super().install()
        spawn("quickshell")          # started through Hyprland, like a login autostart

    def uninstall(self):
        kill("quickshell")
        super().uninstall()
```

A theme with non-standard parts can do anything in `install()`, such as building something,
fetching assets or skipping stow entirely. It just has to undo it in `uninstall()`.

## Where does a file go?

- Looks the same in every theme → `common/<app>`.
- Mostly look (bar, launcher, terminal, lock screen) → the theme owns the whole app.
- Big shared behavior plus a themed part → split the app. Common loads a file the theme provides:
  - **hypr**: `common` has `hyprland.lua` (binds, input, rules) ending in `require("theme")`. The theme has
    `theme.lua` (borders, gaps, decoration, animations, groupbar, its bar autostart), `hyprlock.conf` and `hyprpaper.conf`.
  - **nvim**: the theme ships `lua/plugins/theme.lua` (its colorscheme); lualine uses `auto`.
  - **kitty**: `common` has `kitty.conf` (behavior, keybinds) ending in `include theme.conf`. The theme has
    `theme.conf` (cursor, opacity, padding), which includes its `color_scheme.conf` and `fonts.conf`.
  - **quickshell**: `common` has `services/` (CPU, memory, GPU, temperature, network readers). The theme has
    the bar itself (`shell.qml`, widgets) and may add its own `services/` files, which land in the same dir.
  - **zsh**: `.zshrc` sources `~/.config/zsh/theme.zsh` (fzf colors, `BAT_THEME`).

For split apps, `theme set` restows the common package with `--no-folding`,
so those dirs (`~/.config/hypr`, `~/.config/nvim`, `~/.config/kitty`, `~/.config/quickshell`) are real dirs with
per-file links. Everything else stays a single folded symlink.

A file added to a theme's package while that theme is active shows up on its
own when the package is a folded symlink, but not inside an unfolded split
dir (e.g. a new `quickshell/services/*.qml`): run `theme set <current>` to restow.

## Login screen (SDDM)

SDDM is system-wide, so `theme set` installs the theme's `_sddm/` with sudo
(it asks for your password only when the login screen actually changes; without a
terminal it skips that step and says so). `_sddm/` is a whole SDDM theme
(`metadata.desktop`, `Main.qml`, ...). It is copied to `/usr/share/sddm/themes/dotfiles`
and made the greeter (`/etc/sddm.conf.d/dotfiles.conf`, plus any `Current=` / `InputMethod=` in `/etc/sddm.conf`;
astronaut setup.sh's `virtualkbd.conf` is removed).
Symlinks in it are copied as the files they point to, which lets it reuse the theme's wallpaper, fonts and icons.

- **gruvbox**: its own QML, a getty-style console login in gruvbox dark: the wallpaper's
  hat-man sun as ASCII art (`art.js`), a tty-clock and a rounded console box (F1-F4: power).
- **windows_95**: its own QML, the "Welcome to Windows" logon dialog.

A theme can instead ship only a config laid over a theme installed on the system
(`sddm_base` in `theme.py`, e.g. [sddm-astronaut-theme](https://github.com/Keyitdev/sddm-astronaut-theme));
`sddm_virtual_keyboard = True` turns on Qt's on-screen keyboard for one whose QML places it
(otherwise Qt pops it up as a floating window).

Test one without logging out: `cp -rL themes/<name>/_sddm /tmp/t`,
then `sddm-greeter-qt6 --test-mode --theme /tmp/t`.
A theme without `_sddm/` leaves the login screen as it was.
