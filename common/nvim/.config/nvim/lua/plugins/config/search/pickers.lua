-- Follow symlinks: Stow-managed directories such as ~/.config/nvim contain only links.
return {
	find_files = {
		follow = true,
	},
	live_grep = {
		additional_args = { "--follow" },
	},
	buffers = {
		mappings = {
			i = {
				["<C-d>"] = require("telescope.actions").delete_buffer,
			},
			n = {
				["d"] = require("telescope.actions").delete_buffer,
			},
		},
	},
	lsp_references = {
		show_line = false,
	},
	lsp_implementations = {
		show_line = false,
	},
}
