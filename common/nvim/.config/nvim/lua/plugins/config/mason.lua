require("mason").setup()

-- Language servers are installed by mason-lspconfig (see plugins.config.lsp.servers).
require("mason-tool-installer").setup({
	ensure_installed = require("plugins.config.registry").tools(),
})
