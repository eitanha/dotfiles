-- Every language the config supports, one table each. Adding a language means adding an
-- entry here and nothing else: plugins.config.registry turns these tables into the
-- tree-sitter, LSP, formatter, Mason and debugger setup, and airgap/nvim-bundle.lua
-- bundles the same parsers and Mason packages for the airgap.
--
-- Every field is optional:
--   filetypes   filetypes the formatters run on (default: the entry's name)
--   parsers     tree-sitter parsers
--   servers     LSP servers, by lspconfig name, mapped to their vim.lsp.config settings
--               (Mason installs them)
--   formatters  conform formatters. A name is also the Mason package that provides it;
--               write { "name", mason = "package" } when the package has another name,
--               or mason = false when nothing needs installing.
--   debugger    mason    the Mason package of the debug adapter
--               plugin   a plugin that sets the adapter up (lazy.nvim spec string)
--               setup    function that registers the adapter and its configurations;
--                        without it mason-nvim-dap's default setup is used
--               keys     extra lazy.nvim key specs; pressing one loads the debugger
--
-- System programs these need (go, node, a JDK, ...) still go in airgap/deps.toml.

return {
	lua = {
		parsers = { "lua" },
		servers = {
			lua_ls = {
				settings = {
					Lua = {
						completion = { autoRequire = false },
					},
				},
			},
		},
		formatters = { "stylua" },
	},

	go = {
		parsers = { "go", "gomod", "gosum", "gotmpl", "gowork" },
		servers = { gopls = {} },
		formatters = { "gofumpt", "goimports" },
		debugger = {
			mason = "delve",
			plugin = "leoluz/nvim-dap-go",
			setup = function()
				require("dap-go").setup()
				-- Attach to a Delve that is already running (`dlv --headless`, e.g. started by
				-- a launch.json preLaunchTask). dap-go's "go" adapter always starts a Delve of
				-- its own, which clashes with the one already on the port. Named "delve" so
				-- nvim-dap-view treats its sessions as Go (it knows only "go" and "delve").
				require("dap").adapters.delve = function(callback, config)
					callback({ type = "server", host = config.host or "127.0.0.1", port = config.port })
				end
			end,
			keys = {
				{
					"<leader>dgt",
					function()
						require("dap-go").debug_test()
					end,
					desc = "Debug: Nearest Go test",
				},
			},
		},
	},

	python = {
		parsers = { "python" },
		servers = {
			pyright = {},
			ruff = {
				on_attach = function(client, _)
					-- Leave hover documentation to Pyright.
					client.server_capabilities.hoverProvider = false
				end,
			},
		},
		formatters = {
			{ "ruff_format", mason = "ruff" },
			{ "ruff_organize_imports", mason = "ruff" },
		},
		debugger = {
			mason = "debugpy",
			plugin = "mfussenegger/nvim-dap-python",
			setup = function()
				local python = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", "debugpy", "venv", "bin", "python")
				require("dap-python").setup(python)
			end,
			keys = {
				{
					"<leader>dpt",
					function()
						require("dap-python").test_method()
					end,
					desc = "Debug: Nearest Python test",
				},
			},
		},
	},

	cpp = {
		filetypes = { "c", "cpp" },
		parsers = { "c", "cpp" },
		servers = { clangd = {} },
		formatters = { "clang-format" },
		debugger = { mason = "codelldb" },
	},

	cmake = {
		parsers = { "cmake" },
		-- neocmakelsp, without cmake-language-server's old Python constraint.
		servers = { neocmake = {} },
		formatters = { "gersemi" },
	},

	latex = {
		parsers = { "latex" },
		-- LTeX+ checks prose in LaTeX, Markdown and other text filetypes.
		servers = { ltex_plus = {} },
	},

	markdown = {
		parsers = { "markdown", "markdown_inline" },
		servers = { marksman = {} },
	},

	-- Highlighting only.
	bash = { parsers = { "bash" } },
	css = { parsers = { "css" } },
	git = { parsers = { "diff", "gitcommit", "gitignore" } },
	hyprlang = { parsers = { "hyprlang" } },
	ini = { parsers = { "ini" } },
	json = { parsers = { "json" } },
	kdl = { parsers = { "kdl" } },
	toml = { parsers = { "toml" } },
	vim = { parsers = { "vim", "vimdoc" } },
	yaml = { parsers = { "yaml" } },
}
