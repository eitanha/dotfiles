local templates = {
	homework = vim.fs.joinpath(vim.fn.stdpath("config"), "templates", "latex", "homework.tex"),
}

local function template_names()
	local names = vim.tbl_keys(templates)
	table.sort(names)
	return names
end

local function load_template(name, force)
	local path = templates[name]
	if not path then
		vim.notify("Unknown template: " .. name, vim.log.levels.ERROR)
		return
	end
	if vim.bo.buftype ~= "" or not vim.bo.modifiable then
		vim.notify("Templates can only be loaded into a normal, modifiable buffer.", vim.log.levels.ERROR)
		return
	end

	local first_line = vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] or ""
	local occupied = vim.api.nvim_buf_line_count(0) > 1 or first_line ~= ""
	if (vim.bo.modified or occupied) and not force then
		vim.notify("Buffer is not empty. Use :LoadTemplate! to overwrite it.", vim.log.levels.WARN)
		return
	end

	local ok, lines = pcall(vim.fn.readfile, path)
	if not ok then
		vim.notify("Could not read template: " .. path, vim.log.levels.ERROR)
		return
	end

	vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
	vim.notify("Loaded template: " .. name, vim.log.levels.INFO)
end

vim.api.nvim_create_user_command("LoadTemplate", function(opts)
	load_template(opts.args, opts.bang)
end, {
	nargs = 1,
	bang = true,
	complete = function(arglead)
		return vim.tbl_filter(function(name)
			return vim.startswith(name, arglead)
		end, template_names())
	end,
	desc = "Load a file template",
})

vim.api.nvim_create_user_command("ListTemplates", function()
	vim.notify("Available templates: " .. table.concat(template_names(), ", "), vim.log.levels.INFO)
end, { desc = "List available templates" })
