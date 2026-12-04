-- Step mode: while debugging, <leader>ds turns n/i/o into step over/into/out until <Esc>.
-- The keys are global normal-mode maps, so they survive stepping into another buffer;
-- any global maps they shadow (like n = "nzzzv") are put back on exit.
local M = {}

local steps = {
	n = { "step_over", "Debug: Step over (next line)" },
	i = { "step_into", "Debug: Step into" },
	o = { "step_out", "Debug: Step out" },
}

-- lhs -> the global normal-mode map it replaced, or false. nil while not in step mode.
local saved = nil

local function refresh_statusline()
	pcall(function()
		require("lualine").refresh()
	end)
end

local function global_map(lhs)
	for _, m in ipairs(vim.api.nvim_get_keymap("n")) do
		if m.lhs == lhs then
			return m
		end
	end
	return false
end

local function restore(m)
	vim.keymap.set("n", m.lhs, m.callback or m.rhs, {
		desc = m.desc,
		silent = m.silent == 1,
		expr = m.expr == 1,
		nowait = m.nowait == 1,
		remap = m.noremap == 0,
	})
end

function M.active()
	return saved ~= nil
end

function M.exit()
	if not saved then
		return
	end
	for lhs, m in pairs(saved) do
		pcall(vim.keymap.del, "n", lhs)
		if m then
			restore(m)
		end
	end
	saved = nil
	refresh_statusline()
end

function M.enter()
	if saved then
		return
	end
	local dap = require("dap")
	if not dap.session() then
		vim.notify("Step mode: no debug session", vim.log.levels.WARN)
		return
	end

	saved = {}
	for lhs, step in pairs(steps) do
		saved[lhs] = global_map(lhs)
		vim.keymap.set("n", lhs, function()
			dap[step[1]]()
		end, { nowait = true, desc = step[2] })
	end
	saved["<Esc>"] = global_map("<Esc>")
	vim.keymap.set("n", "<Esc>", M.exit, { nowait = true, desc = "Debug: Leave step mode" })

	-- Leave step mode on its own when the session ends.
	for _, event in ipairs({ "event_terminated", "event_exited", "disconnect" }) do
		dap.listeners.before[event]["step_mode"] = M.exit
	end
	refresh_statusline()
end

return M
