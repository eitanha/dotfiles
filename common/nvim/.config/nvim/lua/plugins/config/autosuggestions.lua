require("supermaven-nvim").setup({
	keymaps = {
		accept_suggestion = "<Tab>",
		accept_word = "<M-j>",
		clear_suggestion = "<C-]>",
	},
	ignore_filetypes = {
		["neo-tree"] = true,
	},
	disable_inline_completion = false,
})
