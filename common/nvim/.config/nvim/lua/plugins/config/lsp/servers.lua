if vim.g.vscode then
	return
end

local registry = require("plugins.config.registry")
local names = registry.server_names()

vim.lsp.config("*", {
	capabilities = require("blink.cmp").get_lsp_capabilities(),
})

for name, config in pairs(registry.servers()) do
	vim.lsp.config(name, config)
end

require("mason-lspconfig").setup({
	ensure_installed = names,
	-- Enable only the servers declared above, including after Mason installs one.
	automatic_enable = names,
})
