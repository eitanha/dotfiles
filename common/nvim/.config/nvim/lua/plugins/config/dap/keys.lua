-- lazy.nvim key specs: pressing any of these loads nvim-dap. Keys for one language's
-- debugger live in that language's entry in plugins.config.languages.
local function dap(method)
	return function()
		require("dap")[method]()
	end
end

return {
	{ "<leader>dc", dap("continue"), desc = "Debug: Continue or start" },
	{ "<leader>dsn", dap("step_over"), desc = "Debug: Step over (next line)" },
	{ "<leader>dsi", dap("step_into"), desc = "Debug: Step into" },
	{ "<leader>dso", dap("step_out"), desc = "Debug: Step out" },
	{ "<leader>dq", dap("terminate"), desc = "Debug: Terminate session" },
	{ "<leader>db", dap("toggle_breakpoint"), desc = "Debug: Toggle breakpoint" },
	{
		"<leader>dB",
		function()
			require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
		end,
		desc = "Debug: Set conditional breakpoint",
	},
	{ "<leader>dl", dap("run_last"), desc = "Debug: Run last configuration" },
	{
		"<leader>dr",
		"<Cmd>DapViewJump repl<CR>",
		desc = "Debug: Open REPL",
	},
	{
		"<leader>du",
		"<Cmd>DapViewToggle<CR>",
		desc = "Debug: Toggle UI",
	},
	{
		"<leader>de",
		function()
			require("dap-view").hover()
		end,
		mode = { "n", "x" },
		desc = "Debug: Evaluate expression",
	},
	{
		"<leader>dw",
		"<Cmd>DapViewWatch<CR>",
		mode = { "n", "x" },
		desc = "Debug: Watch expression",
	},
}
