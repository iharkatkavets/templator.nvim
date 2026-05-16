vim.api.nvim_create_user_command("TemplatorMake", function(opts)
	require("templator").make(opts)
end, {
	nargs = 1,
	complete = function(arg_lead)
		return require("templator").complete_templates(arg_lead)
	end,
	desc = "Create a project from a template",
})
