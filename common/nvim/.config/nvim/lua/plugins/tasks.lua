-- Disabled: the plugin spec below is commented out. Uncomment it (and drop the
-- 'return {}') to re-enable.
-- return {
-- 	{
-- 		-- Runs .vscode/tasks.json tasks, and a launch.json's preLaunchTask/postDebugTask
-- 		-- (hooked into nvim-dap by plugins.config.dap).
-- 		"stevearc/overseer.nvim",
-- 		cmd = { "OverseerRun", "OverseerToggle", "OverseerOpen", "OverseerShell", "OverseerTaskAction" },
-- 		keys = {
-- 			{ "<leader>tr", "<Cmd>OverseerRun<CR>", desc = "Tasks: Run a task" },
-- 			{ "<leader>tt", "<Cmd>OverseerToggle<CR>", desc = "Tasks: Toggle task list" },
-- 		},
-- 		config = function()
-- 			require("plugins.config.tasks")
-- 		end,
-- 	},
-- }

return {}
