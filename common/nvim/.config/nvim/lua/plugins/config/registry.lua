-- Reads plugins.config.languages and hands each consumer its slice of it. Keep it free of
-- plugin requires at load time: lazy.nvim specs and airgap/nvim-bundle.lua call it early.

local languages = require("plugins.config.languages")

local M = {}

-- Language names, sorted, so everything built from the registry has a stable order.
local function names()
	local out = vim.tbl_keys(languages)
	table.sort(out)
	return out
end

local function each(field, fn)
	for _, name in ipairs(names()) do
		local value = languages[name][field]
		if value ~= nil then
			fn(value, name, languages[name])
		end
	end
end

local function unique(list)
	local seen, out = {}, {}
	for _, item in ipairs(list) do
		if not seen[item] then
			seen[item] = true
			table.insert(out, item)
		end
	end
	return out
end

-- Formatter entries are "name" or { "name", mason = "package" | false }.
local function formatter(entry)
	if type(entry) == "string" then
		return entry, entry
	end
	local package = entry.mason
	if package == nil then
		package = entry[1]
	end
	return entry[1], package or nil
end

function M.parsers()
	local out = {}
	each("parsers", function(parsers)
		vim.list_extend(out, parsers)
	end)
	return unique(out)
end

-- lspconfig name -> vim.lsp.config settings.
function M.servers()
	local out = {}
	each("servers", function(servers, name)
		for server, config in pairs(servers) do
			assert(not out[server], ("languages.lua: server %s is listed twice (again in %s)"):format(server, name))
			out[server] = config
		end
	end)
	return out
end

function M.server_names()
	local out = vim.tbl_keys(M.servers())
	table.sort(out)
	return out
end

-- conform's formatters_by_ft.
function M.formatters_by_ft()
	local out = {}
	each("formatters", function(formatters, name, language)
		local list = {}
		for _, entry in ipairs(formatters) do
			table.insert(list, (formatter(entry)))
		end
		for _, ft in ipairs(language.filetypes or { name }) do
			out[ft] = vim.deepcopy(list)
		end
	end)
	return out
end

-- The debugger tables, in language order.
function M.debuggers()
	local out = {}
	each("debugger", function(debugger)
		table.insert(out, debugger)
	end)
	return out
end

function M.debugger_plugins()
	local out = {}
	for _, debugger in ipairs(M.debuggers()) do
		table.insert(out, debugger.plugin)
	end
	return unique(out)
end

function M.debugger_keys()
	local out = {}
	for _, debugger in ipairs(M.debuggers()) do
		vim.list_extend(out, debugger.keys or {})
	end
	return out
end

-- Mason packages other than LSP servers (mason-lspconfig installs those): the
-- formatters' and the debug adapters'.
function M.tools()
	local out = {}
	each("formatters", function(formatters)
		for _, entry in ipairs(formatters) do
			local _, package = formatter(entry)
			if package then
				table.insert(out, package)
			end
		end
	end)
	for _, debugger in ipairs(M.debuggers()) do
		table.insert(out, debugger.mason)
	end
	return unique(out)
end

return M
