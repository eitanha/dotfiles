return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		-- The main branch does not support lazy-loading.
		lazy = false,
		build = ":TSUpdate",
		config = function()
			require("plugins.config.treesitter")
		end,
	},
	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		config = function()
			require("plugins.config.treesitter.textobjects")
		end,
	},
	{
		"nvim-treesitter/nvim-treesitter-context",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		config = function()
			require("plugins.config.treesitter.context")
		end,
	},
}
