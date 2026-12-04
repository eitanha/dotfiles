require("nvim-treesitter-textobjects").setup({
	select = { lookahead = true },
})

local select = require("nvim-treesitter-textobjects.select")
local objects = {
	af = "@function.outer",
	["if"] = "@function.inner",
	ac = "@class.outer",
	ic = "@class.inner",
	aa = "@parameter.outer",
	ia = "@parameter.inner",
}
for lhs, query in pairs(objects) do
	vim.keymap.set({ "x", "o" }, lhs, function()
		select.select_textobject(query, "textobjects")
	end, { silent = true, desc = "Select " .. query })
end
