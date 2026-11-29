-- Run by airgap/build.py in a headless nvim with throwaway XDG dirs. It
-- fills the data dir with what the config would otherwise download on the
-- airgap: lazy.nvim plugins at lazy-lock.json's commits, the tree-sitter
-- parsers, and the Mason packages. Mason gets the config's LSP servers plus
-- $AIRGAP_MASON_EXTRA (name or name@version). Parsers come from
-- $AIRGAP_PARSERS. Both are comma-separated. Exits 0 when everything is installed.

local TIMEOUT = 30 * 60 * 1000
local failed = false

local function say(msg)
    io.stdout:write("nvim-bundle: " .. msg .. "\n")
end

local function list(var)
    local out = {}
    for item in (os.getenv(var) or ""):gmatch("[^,]+") do
        table.insert(out, item)
    end
    return out
end

local ok, err = pcall(function()
    -- 1. plugins, at the lockfile's commits
    say("restoring plugins from lazy-lock.json")
    require("lazy").restore({ wait = true, show = false })

    -- 2. tree-sitter parsers (the config started installing these at startup;
    -- install() waits for any already in progress)
    local parsers = list("AIRGAP_PARSERS")
    if #parsers > 0 then
        say("installing parsers: " .. table.concat(parsers, " "))
        require("nvim-treesitter").install(parsers):wait(TIMEOUT)
        local installed = {}
        for _, p in ipairs(require("nvim-treesitter").get_installed()) do
            installed[p] = true
        end
        for _, p in ipairs(parsers) do
            if not installed[p] then
                say("parser missing: " .. p)
                failed = true
            end
        end
    end

    -- 3. Mason packages: the config's servers (lspconfig names, mapped to
    -- Mason's) + the extra ones from deps.toml
    local registry = require("mason-registry")
    local refreshed = false
    registry.refresh(function() refreshed = true end)
    vim.wait(TIMEOUT, function() return refreshed end, 200)

    local names, seen, versions = {}, {}, {}
    local function add(spec)
        if not spec then
            return
        end
        local name, version = spec:match("^([^@]+)@?(.*)$")
        if version ~= "" then
            versions[name] = version
        end
        if not seen[name] then
            seen[name] = true
            table.insert(names, name)
        end
    end
    local to_package = require("mason-lspconfig").get_mappings().lspconfig_to_package
    for server in pairs(require("plugins.config.languages").servers()) do
        add(to_package[server] or server)
    end
    for _, name in ipairs(list("AIRGAP_MASON_EXTRA")) do
        add(name)
    end
    table.sort(names)
    local shown = {}
    for _, name in ipairs(names) do
        table.insert(shown, versions[name] and (name .. "@" .. versions[name]) or name)
    end
    say("installing Mason packages: " .. table.concat(shown, " "))

    local pending = {}
    for _, name in ipairs(names) do
        if not registry.has_package(name) then
            say("no such Mason package: " .. name)
            failed = true
        else
            local pkg = registry.get_package(name)
            if not pkg:is_installed() then
                pending[name] = pkg
                if not pkg:is_installing() then
                    pkg:install({ version = versions[name] })
                end
            end
        end
    end
    vim.wait(TIMEOUT, function()
        for _, pkg in pairs(pending) do
            if pkg:is_installing() then
                return false
            end
        end
        return true
    end, 500)
    for name, pkg in pairs(pending) do
        if not pkg:is_installed() then
            say("Mason package failed to install: " .. name)
            failed = true
        end
    end
end)

if not ok then
    say("error: " .. tostring(err))
    failed = true
end
say(failed and "FAILED" or "done")
vim.cmd(failed and "cquit 1" or "qall!")
