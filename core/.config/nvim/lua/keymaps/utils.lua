local M={}

local map = vim.api.nvim_set_keymap
local default_opts = { noremap = true, silent = false }
local keyset = vim.keymap.set

-- desc is optional; which-key shows it instead of the raw rhs
local function with_desc(opts, desc)
	return desc and vim.tbl_extend("force", opts, { desc = desc }) or opts
end

M.m = function (key, command, desc)
	map("", key, command, with_desc(default_opts, desc))
end

M.nm = function (key, command)
	map("n", key, command, default_opts)
end

M.im = function (key, command, desc)
	map("i", key, command, with_desc(default_opts, desc))
end

M.vm = function (key, command)
	map("v", key, command, { noremap = true })
end

M.tm = function (key, command)
	map("t", key, command, { noremap = true })
end

return M
