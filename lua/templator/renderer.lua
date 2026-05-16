local M = {}

M.render = function(value, variables)
	return (value:gsub("{{%s*([%w_]+)%s*}}", function(key)
		return variables[key] or ""
	end))
end

return M
