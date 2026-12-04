require("lazydev").setup({
	library = {
		{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
		{ path = "nvim-dap-view", words = { "dap%-view" } },
	},
})
