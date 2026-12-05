local cmd = require("core/utils").cmd

-- svelte-language-server берёт отступы из клиента (insertSpaces/tabSize, т.е.
-- 'expandtab'/'shiftwidth'), поэтому без этого prettier внутри LSP пишет табы
-- шириной 4. Файлы проектов свёрстаны двумя пробелами
vim.api.nvim_create_autocmd("FileType", {
	pattern = "svelte",
	callback = function()
		vim.opt_local.expandtab = true
		vim.opt_local.shiftwidth = 2
		vim.opt_local.tabstop = 2
	end,
})

cmd([[autocmd TermOpen * startinsert]])
cmd([[autocmd BufEnter * set fo-=c fo-=r fo-=o]])

-- Reload files changed outside nvim (Claude/lazygit in a neighbouring Zellij pane).
-- 'autoread' alone only acts when nvim checks the file, so trigger :checktime on
-- focus return, buffer switch and idle (CursorHold fires after 'updatetime').
-- A buffer with unsaved edits is never overwritten — nvim asks instead.
vim.o.autoread = true
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "CursorHoldI", "TermLeave" }, {
	callback = function()
		-- :checktime is not allowed in the command-line window
		if vim.fn.getcmdwintype() == "" then
			vim.cmd("checktime")
		end
	end,
})
vim.api.nvim_create_autocmd("FileChangedShellPost", {
	callback = function(ev)
		vim.notify("Reloaded from disk: " .. vim.fn.fnamemodify(ev.file, ":~:."), vim.log.levels.INFO)
	end,
})
