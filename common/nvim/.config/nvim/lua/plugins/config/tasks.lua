require("overseer").setup({
	-- Left off here so loading overseer doesn't load nvim-dap; plugins.config.dap
	-- turns the hook on when the debugger loads.
	dap = false,
})
