local M = {}
local uv = vim.uv or vim.loop

local function plugin_root()
	local source = debug.getinfo(1, "S").source:sub(2)
	return vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(source)))
end

local function builtin_templates_dir()
	return vim.fs.joinpath(plugin_root(), "templates")
end

local function template_dir(name)
	return vim.fs.joinpath(builtin_templates_dir(), name)
end

local function metadata_path(name)
	return vim.fs.joinpath(template_dir(name), "template.lua")
end

M.find = function(name)
	local path = metadata_path(name)

	if vim.fn.filereadable(path) ~= 1 then
		return nil
	end

	local ok, metadata = pcall(dofile, path)

	if not ok then
		return nil, "Unable to load template metadata: " .. metadata
	end

	metadata.name = metadata.name or name
	metadata.path = template_dir(name)
	metadata.files_dir = vim.fs.joinpath(metadata.path, "files")

	return metadata, nil
end

M.list = function()
	local names = {}
	local dir = uv.fs_scandir(builtin_templates_dir())

	if not dir then
		return names
	end

	while true do
		local name, kind = uv.fs_scandir_next(dir)

		if not name then
			break
		end

		if kind == "directory" and vim.fn.filereadable(metadata_path(name)) == 1 then
			table.insert(names, name)
		end
	end

	table.sort(names)
	return names
end

M.complete = function(arg_lead)
	local matches = {}

	for _, name in ipairs(M.list()) do
		if vim.startswith(name, arg_lead) then
			table.insert(matches, name)
		end
	end

	return matches
end

return M
