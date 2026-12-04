require("conform").setup({
	formatters_by_ft = require("plugins.config.registry").formatters_by_ft(),
	default_format_opts = {
		lsp_format = "fallback",
	},
})

-- Lets gq use the same formatters.
vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"

vim.keymap.set({ "n", "v" }, "<leader>vf", function()
	require("conform").format({ async = true, timeout_ms = 5000 })
end, { desc = "Format buffer or selection" })
