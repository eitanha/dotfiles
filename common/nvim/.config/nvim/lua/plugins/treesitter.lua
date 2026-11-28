return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			local parsers = {
				"bash", "c", "c_sharp", "cpp", "css", "diff", "gitcommit", "gitignore",
				"hyprlang", "ini", "json", "kdl", "lua", "markdown", "python", "toml",
				"vim", "vimdoc", "yaml",
			}
			require("nvim-treesitter").install(parsers)

			local filetypes = {}
			for _, parser in ipairs(parsers) do
				vim.list_extend(filetypes, vim.treesitter.language.get_filetypes(parser))
			end

			vim.api.nvim_create_autocmd("FileType", {
				pattern = filetypes,
				callback = function()
					vim.treesitter.start()
					vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end,
			})
		end,
	},
	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		opts = { select = { lookahead = true } },
	},
	{
		"nvim-treesitter/nvim-treesitter-context",
		opts = { enable = true, mode = "topline", line_numbers = true },
	},
}
