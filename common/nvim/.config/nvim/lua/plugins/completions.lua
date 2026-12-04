return {
	{
		"saghen/blink.cmp",
		-- Release tags ship a prebuilt fuzzy matcher; see airgap/nvim-bundle.lua.
		version = "1.*",
		event = { "InsertEnter", "CmdlineEnter" },
		dependencies = {
			{
				"L3MON4D3/LuaSnip",
				version = "v2.*",
				dependencies = { "rafamadriz/friendly-snippets" },
				config = function()
					require("plugins.config.lsp.snippets")
				end,
			},
		},
		config = function()
			require("plugins.config.lsp.completions")
		end,
	},
}
