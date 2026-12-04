return {
	{
		"folke/lazydev.nvim",
		ft = "lua",
		config = function()
			require("plugins.config.lazydev")
		end,
	},
}
