require("blink.cmp").setup({
	-- Supermaven owns <Tab>, so completion uses none of the presets that bind it.
	keymap = {
		preset = "none",
		["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
		["<C-e>"] = { "hide", "fallback" },
		-- Enter only accepts an item that was explicitly selected.
		["<CR>"] = { "accept", "fallback" },
		["<C-y>"] = { "select_and_accept", "fallback" },
		["<C-n>"] = { "select_next", "fallback_to_mappings" },
		["<C-p>"] = { "select_prev", "fallback_to_mappings" },
		["<Down>"] = { "select_next", "fallback" },
		["<Up>"] = { "select_prev", "fallback" },
		["<C-b>"] = { "scroll_documentation_up", "fallback" },
		["<C-f>"] = { "scroll_documentation_down", "fallback" },
		["<C-j>"] = { "snippet_forward", "fallback" },
		["<C-k>"] = { "snippet_backward", "fallback" },
	},
	completion = {
		list = {
			selection = { preselect = false, auto_insert = true },
		},
		documentation = {
			auto_show = true,
			auto_show_delay_ms = 200,
		},
	},
	signature = { enabled = true },
	snippets = { preset = "luasnip" },
	sources = {
		default = { "lazydev", "lsp", "path", "snippets", "buffer" },
		providers = {
			lazydev = {
				name = "LazyDev",
				module = "lazydev.integrations.blink",
				-- Rank above LuaLS, which offers the same items with less context.
				score_offset = 100,
			},
		},
	},
	-- Without the prebuilt binary (e.g. offline), fall back to the Lua matcher and say so.
	fuzzy = { implementation = "prefer_rust_with_warning" },
})
