# dotfiles

GNU stow, split into a shared base and swappable themes. A theme is a whole
rice (bar, launcher, lock screen, GTK, decorations, wallpaper), not a palette.

```
common/            stow packages used by every theme (nvim, zsh, herdr, hypr behavior, bin/theme, ...)
themes/<name>/     stow packages owned by one theme (quickshell, wofi, gtk, kitty, hypr look, ...)
  hooks/apply.sh   run after switching to the theme (start its bar, set wallpaper)
  hooks/unapply.sh run before switching away (stop its bar)
legacy/            old X11 setup (i3, polybar, picom), not stowed
```

## Install / switch

```sh
./install.sh [theme]     # stow all of common/, then activate a theme (default: gruvbox)
theme list               # * marks the active theme
theme set <name>         # unstow the old theme, stow the new one, reload hyprland/kitty/gtk, run hooks
```

The active theme is recorded in `~/.local/state/dotfiles/theme`.

## Where does a file go?

- Looks the same in every theme → `common/<app>`.
- Mostly look (bar, launcher, terminal, lock screen) → the theme owns the whole app.
- Big shared behavior plus a themed part → split the app. Common loads a file the theme provides:
  - **hypr**: `common` has `hyprland.lua` (binds, input, rules) ending in `require("theme")`. The theme has
    `theme.lua` (borders, gaps, decoration, animations, groupbar, its bar autostart), `hyprlock.conf` and `hyprpaper.conf`.
  - **nvim**: the theme ships `lua/plugins/theme.lua` (its colorscheme); lualine uses `auto`.
  - **zsh**: `.zshrc` sources `~/.config/zsh/theme.zsh` (fzf colors, `BAT_THEME`).

For split apps, `theme set` restows the common package with `--no-folding`,
so those dirs (`~/.config/hypr`, `~/.config/nvim`) are real dirs with
per-file links. Everything else stays a single folded symlink.
