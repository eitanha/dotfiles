return {
	{
		"supermaven-inc/supermaven-nvim",
		event = "InsertEnter",
		config = function()
			require("plugins.config.autosuggestions")
		end,
	},
}
