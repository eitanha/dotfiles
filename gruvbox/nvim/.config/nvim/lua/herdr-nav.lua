-- herdr pane navigation: ctrl+w h/j/k/l (and hold-ctrl variants) move
-- between nvim windows, and flow into the neighboring herdr pane when
-- nvim runs out of windows that way. Outside herdr, behaves like native nvim.
local M = {}

local directions = { h = "left", j = "down", k = "up", l = "right" }

function M.navigate(dir)
    local start = vim.fn.winnr()
    vim.cmd("wincmd " .. dir)
    if vim.fn.winnr() ~= start then
        return -- an nvim window existed that way
    end
    if vim.env.HERDR_ENV == "1" then
        -- no nvim window that way: hand off to the neighboring herdr pane
        local bin = vim.env.HERDR_BIN_PATH or "herdr"
        vim.fn.system({ bin, "pane", "focus", "--direction", directions[dir] })
    end
end

-- Map both grammar variants so fast typing resolves either way:
--   <C-w> then h/j/k/l        (release ctrl after w)
--   <C-w> then <C-h/j/k/l>    (hold ctrl through the sequence)
function M.setup()
    local maps = {
        h = "h", j = "j", k = "k", l = "l",
        ["<C-h>"] = "h", ["<C-j>"] = "j", ["<C-k>"] = "k", ["<C-l>"] = "l",
    }
    for lhs, dir in pairs(maps) do
        vim.keymap.set("n", "<C-w>" .. lhs, function() M.navigate(dir) end,
            { silent = true, desc = "herdr navigate " .. dir })
    end
end

return M
