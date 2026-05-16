local M = {}

local templates = require("templator.templates")
local writer = require("templator.writer")

local default_config = {
	overwrite = false,
	target_dir = nil,
}

M.config = vim.deepcopy(default_config)

M.setup = function(config)
	M.config = vim.tbl_deep_extend("force", vim.deepcopy(default_config), config or {})
end

M.complete_templates = function(arg_lead)
	return templates.complete(arg_lead)
end

M.make = function(opts)
	local template = opts and opts.args or ""

	if not template or template == "" then
		vim.notify("Usage: :TemplatorMake <template>", vim.log.levels.ERROR)
		return
	end

	if template:find("%s") then
		vim.notify("Usage: :TemplatorMake <template>", vim.log.levels.ERROR)
		return
	end

	local found_template, find_err = templates.find(template)

	if not found_template then
		if find_err then
			vim.notify(find_err or "Templator: failed to load template", vim.log.levels.ERROR)
			return
		end

		vim.notify("Unknown template: " .. template, vim.log.levels.ERROR)
		return
	end

	local target_dir = M.config.target_dir or vim.fn.getcwd()
	local result, err = writer.write(found_template, {
		overwrite = M.config.overwrite,
		target_dir = target_dir,
	})

	if not result then
		vim.notify(err or "Templator: failed to create project", vim.log.levels.ERROR)
		return
	end

	vim.notify(
		string.format("Templator: created %s project with %d files", template, result.files_written),
		vim.log.levels.INFO
	)
end

return M
