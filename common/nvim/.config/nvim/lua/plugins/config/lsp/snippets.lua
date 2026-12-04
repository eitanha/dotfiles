local vscode = require("luasnip.loaders.from_vscode")

-- friendly-snippets, plus this config's own snippets.
vscode.lazy_load()
vscode.load_standalone({
	path = vim.fs.joinpath(vim.fn.stdpath("config"), "snippets", "latex.code-snippets"),
})
