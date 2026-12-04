local parsers = require("plugins.config.registry").parsers()

local filetypes = {}
for _, parser in ipairs(parsers) do
	vim.list_extend(filetypes, vim.treesitter.language.get_filetypes(parser))
end

local function enable(bufnr)
	local lang = vim.treesitter.language.get_lang(vim.bo[bufnr].filetype)
	if not lang or not vim.tbl_contains(parsers, lang) then
		return
	end
	if not vim.treesitter.language.add(lang) then
		return -- The asynchronous install below will retry loaded buffers.
	end
	vim.treesitter.start(bufnr, lang)
	vim.bo[bufnr].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
end

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("user-treesitter", { clear = true }),
	pattern = filetypes,
	callback = function(args)
		enable(args.buf)
	end,
})

require("nvim-treesitter").install(parsers):await(function()
	vim.schedule(function()
		for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
			if vim.api.nvim_buf_is_loaded(bufnr) then
				enable(bufnr)
			end
		end
	end)
end)
