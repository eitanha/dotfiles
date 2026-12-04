# Neovim configuration

Requires Neovim 0.12 or newer. Plugins are managed by `lazy.nvim` and pinned in
`lazy-lock.json`. Languages are declared in `lua/plugins/config/languages.lua`; the
system programs their tools need are in `../../../../airgap/deps.toml` in the dotfiles repo.

## Layout

- `lua/plugins/<name>.lua`: lazy.nvim specs only: source, dependencies, load
  triggers, and `config = function() require("plugins.config.<name>") end`.
- `lua/plugins/config/`: everything that configures a plugin: `setup()` calls,
  options, and keymaps. Lazy-loading key specs live there too
  (`plugins/config/dap/keys.lua`).
- `lua/plugins/config/languages.lua`: one table per language: tree-sitter parsers,
  LSP servers and their settings, formatters, and the debugger. It holds nothing else.
- `lua/plugins/config/registry.lua`: reads `languages.lua` and hands treesitter,
  LSP, conform, Mason, nvim-dap and the airgap bundle their part of it.

## Language support

To add a language, add an entry to `languages.lua` (its header documents the fields),
and add any system program its tools need to `airgap/deps.toml`. Nothing else changes.

- Lua: LuaLS + StyLua
- Go: gopls + gofumpt/goimports + Delve
- Python: Pyright + Ruff + debugpy
- C/C++: clangd + clang-format + CodeLLDB
- CMake: neocmakelsp + gersemi
- LaTeX/prose: LTeX+; Markdown: Marksman

Use `<leader>vf` (or `gq`) to format the current buffer or selection. Conform
uses an external formatter when configured and falls back to LSP formatting.

Neovim's default `gr*` LSP mappings are removed so `gr` fires immediately.

| Key | Action |
| --- | --- |
| `gr` / `<leader>lr` | References (Telescope) |
| `gi` / `<leader>li` | Implementations (Telescope) |
| `gd` / `gD` / `go` | Definition / declaration / type definition |
| `K` / `gs` | Error under cursor (else hover) / signature help |
| `<leader>rn` / `<leader>ca` | Rename / code action |
| `<leader>cd`, `[d` / `]d` | Line diagnostics, previous / next diagnostic |
| `gO`, `<leader>ls` / `<leader>lS` | Document / workspace symbols |
| `<leader>ih` | Toggle inlay hints |

## Completion

blink.cmp, with LSP, path, LuaSnip, buffer and (in Lua) lazydev sources.
Supermaven owns `<Tab>` for inline suggestions.

| Key | Action |
| --- | --- |
| `<C-Space>` | Open menu / toggle documentation |
| `<C-n>` / `<C-p>` | Select next / previous |
| `<CR>` | Accept the selected item (inserts a newline if none is selected) |
| `<C-y>` | Accept the first or selected item |
| `<C-e>` | Close the menu |
| `<C-j>` / `<C-k>` | Next / previous snippet stop |

blink.cmp uses a prebuilt Rust fuzzy matcher that it downloads for its release
tag on first start; offline, it falls back to a Lua matcher with a warning. The
airgap bundle includes the prebuilt matcher.

## Debugging

nvim-dap with nvim-dap-view as the UI. The view window opens at the bottom when a
session starts and closes when it ends. Its tabs (Scopes, Watches, Breakpoints,
Threads, Exceptions, REPL) switch with their capital letter shown in the bar, or
`]v` / `[v`; `g?` lists every key in a tab. While stopped, variable values show
inline next to the code.

| Key | Action |
| --- | --- |
| `<leader>dc` | Start or continue |
| `<leader>dsn` | Step over (next line) |
| `<leader>dsi` | Step into |
| `<leader>dso` | Step out |
| `<leader>dq` | Terminate |
| `<leader>db` | Toggle breakpoint |
| `<leader>dB` | Conditional breakpoint |
| `<leader>dl` | Run last configuration |
| `<leader>dr` | Open REPL |
| `<leader>du` | Toggle the view window |
| `<leader>de` | Evaluate expression under cursor / selection |
| `<leader>dw` | Add expression under cursor / selection to Watches |
| `<leader>dgt` | Debug nearest Go test |
| `<leader>dpt` | Debug nearest Python test |

Build the program with debug information before starting C/C++ debugging.
`nvim-dap` automatically reads a project's `.vscode/launch.json` when starting a
session. It supports a useful subset of VS Code's format; launch configurations
still need an adapter `type` registered by this config (`python`, `go`, or
`codelldb`).

A configuration's `preLaunchTask` and `postDebugTask` run through overseer.nvim,
which reads the project's `.vscode/tasks.json`: the session starts once the
pre-launch task succeeds (a background task, once its problem matcher reports
it ready), and doesn't start if it fails. `compounds` aren't supported.

## Tasks

overseer.nvim runs `.vscode/tasks.json` tasks, plus the tasks it detects (make,
npm scripts, and others).

| Key | Action |
| --- | --- |
| `<leader>tr` | Run a task |
| `<leader>tt` | Toggle the task list |

## Maintenance

- `:Lazy sync` installs/cleans/updates plugins and rewrites the lockfile. The
  update checker runs in the background; pending updates show in `:Lazy`.
- `:Lazy restore` restores the commits in the lockfile.
- `:Mason` manages external tools.
- `:ConformInfo` shows configured and available formatters.
- `:checkhealth vim.lsp` shows enabled clients and buffer attachment.
- `:TSUpdate` updates Treesitter parsers.

After adding or removing files in this package, refresh the Stow links from the
dotfiles root:

```sh
stow -R -d common -t "$HOME" nvim
stow -R -d themes/gruvbox -t "$HOME" nvim
```

On the Arch/airgap build machine, verify dependency coverage with
`python3 airgap/build.py check` (that command requires `pacman`).
