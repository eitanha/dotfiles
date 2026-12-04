require("dap-view").setup({
	-- Open when a session starts, close when the last one ends.
	auto_toggle = true,
	winbar = {
		sections = { "scopes", "watches", "breakpoints", "threads", "exceptions", "repl" },
		default_section = "scopes",
	},
	-- Variable values inline next to their definitions while stopped.
	virtual_text = { enabled = true },
})

-- The languages' debuggers: those with a setup() register themselves; the rest get
-- mason-nvim-dap's default adapter and configurations.
local default = {}
for _, debugger in ipairs(require("plugins.config.registry").debuggers()) do
	if debugger.setup then
		debugger.setup()
	else
		default[debugger.mason] = true
	end
end

local to_package = require("mason-nvim-dap.mappings.source").nvim_dap_to_package
require("mason-nvim-dap").setup({
	-- Adapter packages are installed by mason-tool-installer (see plugins.config.mason).
	handlers = {
		function(config)
			if default[to_package[config.name]] then
				require("mason-nvim-dap").default_setup(config)
			end
		end,
	},
})

-- Run a launch.json's preLaunchTask before the session and postDebugTask after it,
-- from .vscode/tasks.json. Loads overseer.
require("overseer").enable_dap()
