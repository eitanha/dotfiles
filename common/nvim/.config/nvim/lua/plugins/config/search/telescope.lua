local telescope = require("telescope")

telescope.setup({
	pickers = require("plugins.config.search.pickers"),
	extensions = {
		["ui-select"] = {
			require("telescope.themes").get_dropdown({}),
		},
	},
})

telescope.load_extension("ui-select")

local builtin = require("telescope.builtin")
local function map(lhs, rhs, desc)
	vim.keymap.set("n", lhs, rhs, { desc = desc })
end

map("<leader>ff", builtin.find_files, "Find files")
map("<leader>pg", builtin.live_grep, "Grep project")
map("<leader>fg", builtin.current_buffer_fuzzy_find, "Find in current buffer")
map("<leader>/", function()
	builtin.live_grep({
		search_dirs = { vim.fn.expand("%:p") },
		path_display = { "hidden" },
		prompt_title = "Grep file",
	})
end, "Grep current file")
map("<leader>fb", builtin.buffers, "Find buffers")
map("<leader>fh", builtin.help_tags, "Find help")
