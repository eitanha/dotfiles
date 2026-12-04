return {
	{
		"nvim-telescope/telescope.nvim",
		tag = "v0.2.1",
		-- Not deferred to a key: ui-select must replace vim.ui.select before the first code action.
		event = "VeryLazy",
		cmd = "Telescope",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-telescope/telescope-ui-select.nvim",
		},
		config = function()
			require("plugins.config.search.telescope")
		end,
	},
}
