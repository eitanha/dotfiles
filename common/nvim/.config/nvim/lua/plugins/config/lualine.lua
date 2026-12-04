if vim.g.vscode then
	return
end

require("lualine").setup({
	options = {
		theme = "auto", -- follows the theme's colorscheme
	},
	sections = {
		lualine_a = {
			{
				"mode",
				-- Show debug step mode (plugins.config.dap.step) in place of NORMAL.
				fmt = function(mode)
					local ok, step = pcall(require, "plugins.config.dap.step")
					if ok and step.active() and mode == "NORMAL" then
						return "STEP"
					end
					return mode
				end,
			},
		},
	},
})
