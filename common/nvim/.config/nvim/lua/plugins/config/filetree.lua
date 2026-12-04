require("window-picker").setup({
	hint = "floating-big-letter",
})

require("neo-tree").setup({
	close_if_last_window = true,
	enable_git_status = false,
	enable_diagnostics = true,
	event_handlers = {
		{
			event = "neo_tree_buffer_enter",
			handler = function()
				vim.wo.number = true
				vim.wo.relativenumber = true
			end,
		},
	},
	filesystem = {
		follow_current_file = {
			enabled = true,
			leave_dirs_open = false,
		},
		filtered_items = {
			hide_dotfiles = false,
			hide_gitignored = false,
			never_show = {
				"node_modules",
			},
		},
	},
})

vim.keymap.set("n", "<C-n>", "<Cmd>Neotree reveal<CR>", { silent = true, desc = "Reveal current file in Neo-tree" })
