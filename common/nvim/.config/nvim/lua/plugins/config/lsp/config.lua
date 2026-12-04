vim.diagnostic.config({
	severity_sort = true,
	virtual_text = {
		current_line = true,
		source = "if_many",
	},
	jump = {
		float = true,
	},
	float = {
		border = "rounded",
		source = "if_many",
	},
})

-- Remove Neovim's default gr* LSP mappings so `gr` (references) fires without
-- waiting for timeoutlen. Rename and code action stay on <leader>rn / <leader>ca.
for _, lhs in ipairs({ "grn", "grr", "gri", "grt", "grx" }) do
	pcall(vim.keymap.del, "n", lhs)
end
pcall(vim.keymap.del, { "n", "x" }, "gra")

vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("user-lsp-attach", { clear = true }),
	callback = function(args)
		local bufnr = args.buf

		local function map(mode, lhs, rhs, desc)
			vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, nowait = true, desc = desc })
		end

		-- Neovim already provides K, gO and CTRL-S.
		map("n", "gd", vim.lsp.buf.definition, "LSP definition")
		map("n", "gD", vim.lsp.buf.declaration, "LSP declaration")
		map("n", "go", vim.lsp.buf.type_definition, "LSP type definition")
		map("n", "gs", vim.lsp.buf.signature_help, "LSP signature help")
		map("n", "gi", function()
			require("telescope.builtin").lsp_implementations()
		end, "LSP implementations")
		map("n", "gr", function()
			require("telescope.builtin").lsp_references()
		end, "LSP references")
		map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "LSP code action")
		map("n", "<leader>rn", vim.lsp.buf.rename, "LSP rename")
		map("n", "<leader>cd", vim.diagnostic.open_float, "Show line diagnostics")
		map("n", "<leader>lr", function()
			require("telescope.builtin").lsp_references()
		end, "LSP references")
		map("n", "<leader>li", function()
			require("telescope.builtin").lsp_implementations()
		end, "LSP implementations")
		map("n", "<leader>ls", function()
			require("telescope.builtin").lsp_document_symbols()
		end, "LSP document symbols")
		map("n", "<leader>lS", function()
			require("telescope.builtin").lsp_dynamic_workspace_symbols()
		end, "LSP workspace symbols")
		map("n", "<leader>ih", function()
			vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr }), { bufnr = bufnr })
		end, "Toggle LSP inlay hints")
	end,
})
