return {
	{
		"nvim-neo-tree/neo-tree.nvim",
		-- Neo-tree lazy-loads itself; loading at startup lets it replace netrw for `nvim <dir>`.
		lazy = false,
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-tree/nvim-web-devicons",
			"MunifTanjim/nui.nvim",
			"s1n7ax/nvim-window-picker",
		},
		config = function()
			require("plugins.config.filetree")
		end,
	},
}
