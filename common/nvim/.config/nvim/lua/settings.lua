vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

vim.o.shiftwidth = 4
vim.o.tabstop = 4
vim.o.expandtab = true

vim.o.wrap = false
vim.o.linebreak = true
vim.o.number = true
vim.o.relativenumber = true
vim.o.conceallevel = 2
vim.o.signcolumn = "yes"
vim.o.scrolloff = 4
vim.o.sidescrolloff = 8
vim.o.splitbelow = true
vim.o.splitright = true
vim.o.splitkeep = "screen"
vim.o.laststatus = 3
vim.o.showmode = false
vim.o.winborder = "rounded"

vim.o.hlsearch = false
vim.o.incsearch = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.inccommand = "split"

vim.o.undofile = true
vim.o.confirm = true
vim.g.netrw_bufsettings = "nu rnu ro"

local function map(mode, lhs, rhs, desc)
	vim.keymap.set(mode, lhs, rhs, { silent = true, desc = desc })
end

map("n", "<leader>rln", function()
	vim.wo.relativenumber = not vim.wo.relativenumber
end, "Toggle relative line numbers")
map("n", "<leader>w", function()
	vim.wo.wrap = not vim.wo.wrap
	vim.wo.linebreak = vim.wo.wrap
end, "Toggle line wrapping")

map("v", "J", ":m '>+1<CR>gv=gv", "Move selection down")
map("v", "K", ":m '<-2<CR>gv=gv", "Move selection up")
-- Search only inside the selection (\%V matches within the last visual area), so V then /
-- jumps around the current line. Not silent: the prompt has to show what's typed.
vim.keymap.set("x", "/", "<Esc>/\\%V", { desc = "Search forward inside selection" })
vim.keymap.set("x", "?", "<Esc>?\\%V", { desc = "Search backward inside selection" })
map("n", "J", "mzJ`z", "Join lines without moving the cursor")
map("n", "<C-d>", "<C-d>zz", "Scroll down and center")
map("n", "<C-u>", "<C-u>zz", "Scroll up and center")
map("n", "n", "nzzzv", "Next match and center")
map("n", "N", "Nzzzv", "Previous match and center")

map("n", "<leader>y", '"+y', "Yank to system clipboard")
map("v", "<leader>y", '"+y', "Yank selection to system clipboard")
map("n", "<leader>Y", '"+Y', "Yank line to system clipboard")
map("n", "<leader>ss", "<Cmd>update<CR>", "Save current buffer")
map("n", "<leader>sa", "<Cmd>wall<CR>", "Save all buffers")

-- Neovim's native commenting is sufficient; keep the familiar Ctrl-/ aliases.
for _, lhs in ipairs({ "<C-/>", "<C-_>" }) do
	vim.keymap.set("n", lhs, "gcc", { remap = true, desc = "Toggle comment" })
	vim.keymap.set("x", lhs, "gc", { remap = true, desc = "Toggle comment" })
end

require("herdr-nav").setup()
