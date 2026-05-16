local renderer = require("templator.renderer")

---@class TemplatorTemplate
---@field name string
---@field description? string
---@field path string
---@field files_dir string
---@field variables? table<string, string>

---@class TemplatorWriterConfig
---@field overwrite boolean
---@field target_dir string

---@class TemplatorTemplateFile
---@field absolute string
---@field relative string

---@class TemplatorWriteResult
---@field files_written integer

local M = {}
local uv = vim.uv or vim.loop

local function read_file(path)
	local file = io.open(path, "r")

	if not file then
		return nil, "Unable to read template file: " .. path
	end

	local content = file:read("*a")
	file:close()

	return content
end

local function write_file(path, content)
	local file = io.open(path, "w")

	if not file then
		return false, "Unable to write file: " .. path
	end

	file:write(content)
	file:close()

	return true
end

local function mkdir(path)
	if vim.fn.isdirectory(path) == 1 then
		return true
	end

	local ok = vim.fn.mkdir(path, "p")

	if ok == 0 then
		return false, "Unable to create directory: " .. path
	end

	return true
end

local function exists(path)
	return uv.fs_stat(path) ~= nil
end

---@param root string
---@param current string
---@param files TemplatorTemplateFile[]
---@return TemplatorTemplateFile[]? files
---@return string? error
local function collect_files(root, current, files)
	local dir = uv.fs_scandir(current)

	if not dir then
		return nil, "Unable to read template files directory: " .. current
	end

	while true do
		local name, kind = uv.fs_scandir_next(dir)

		if not name then
			break
		end

		local path = vim.fs.joinpath(current, name)

		if kind == "directory" then
			local _, err = collect_files(root, path, files)

			if err then
				return nil, err
			end
		elseif kind == "file" then
			table.insert(files, {
				absolute = path,
				relative = path:sub(#root + 2),
			})
		end
	end

	return files, nil
end

---@param template TemplatorTemplate
---@param target_dir string
---@return table<string, string>
local function default_variables(template, target_dir)
	local project_name = vim.fn.fnamemodify(target_dir, ":t")
	local module_name = project_name:gsub("[^%w_]", "_")

	return vim.tbl_extend("force", {
		project_name = project_name,
		module_name = module_name,
	}, template.variables or {})
end

local function normalize_dir(path)
	local normalized = vim.fn.fnamemodify(path, ":p")

	if #normalized > 1 then
		normalized = normalized:gsub("[/\\]$", "")
	end

	return normalized
end

---@param template TemplatorTemplate
---@param config TemplatorWriterConfig
---@return TemplatorWriteResult? result
---@return string? error
M.write = function(template, config)
	local target_dir = normalize_dir(config.target_dir)
	local variables = default_variables(template, target_dir)
	local files, collect_err = collect_files(template.files_dir, template.files_dir, {})

	if not files then
		return nil, collect_err
	end

	for _, file in ipairs(files) do
		local relative_path = renderer.render(file.relative, variables)
		local target_path = vim.fs.joinpath(target_dir, relative_path)

		if not config.overwrite and exists(target_path) then
			return nil, "Refusing to overwrite existing file: " .. target_path
		end
	end

	for _, file in ipairs(files) do
		local relative_path = renderer.render(file.relative, variables)
		local target_path = vim.fs.joinpath(target_dir, relative_path)
		local target_parent = vim.fs.dirname(target_path)
		local content, read_err = read_file(file.absolute)

		if not content then
			return nil, read_err
		end

		content = renderer.render(content, variables)

		local mkdir_ok, mkdir_err = mkdir(target_parent)

		if not mkdir_ok then
			return nil, mkdir_err
		end

		local write_ok, write_err = write_file(target_path, content)

		if not write_ok then
			return nil, write_err
		end
	end

	return {
		files_written = #files,
	}
end

return M
