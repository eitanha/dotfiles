-- windows_95: no colorscheme plugin. Draw with the terminal's 16 ANSI
-- colors (kitty sets them to the VGA palette) using nvim's built-in
-- "vim" scheme, which is written for a 16-color terminal.
vim.o.termguicolors = false
vim.o.background = "dark"
vim.cmd.colorscheme("vim")

return {}
