return {
	{
		"stevearc/conform.nvim",
		event = "VeryLazy",
		cmd = "ConformInfo",
		config = function()
			require("plugins.config.lsp.formatter")
		end,
	},
}
