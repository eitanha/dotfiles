local registry = require("plugins.config.registry")

return {
	{
		"mfussenegger/nvim-dap",
		dependencies = vim.list_extend({
			"igorlfs/nvim-dap-view",
			{
				"jay-babu/mason-nvim-dap.nvim",
				dependencies = { "mason-org/mason.nvim" },
			},
		}, registry.debugger_plugins()),
		keys = vim.list_extend(require("plugins.config.dap.keys"), registry.debugger_keys()),
		config = function()
			require("plugins.config.dap")
		end,
	},
}
