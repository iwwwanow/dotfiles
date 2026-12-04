local im = require('keymaps.utils').im
local m = require('keymaps.utils').m

im("jj", "<Esc>", "Exit insert mode")

m("<leader>td", "iTODO ", "Insert TODO")
im("<leader>td", "TODO ", "Insert TODO")

m("<leader>fx", "iFIX ", "Insert FIX")
im("<leader>fx", "FIX ", "Insert FIX")

m("<leader>in", "iINFO ", "Insert INFO")
im("<leader>in", "INFO ", "Insert INFO")

-- vim.api.nvim_set_keymap('n', '<leader>td', 'iTODO <Esc>', { noremap = true, silent = true })
-- vim.api.nvim_set_keymap('n', '<leader>fx', 'iFIX <Esc>', { noremap = true, silent = true })
-- vim.api.nvim_set_keymap('n', '<leader>in', 'iINFO <Esc>', { noremap = true, silent = true })

m("<C-y>", "\"ay", "Yank to register a")
m("<C-p>", "\"ap", "Paste from register a")

-- TABS (Shift = sub-modifier for tab operations)
m("<leader>H", "gT", "Previous tab")
m("<leader>L", "gt", "Next tab")
m("<leader>N", "<cmd>:tabnew | :Oil<cr>", "New tab with Oil")

-- BUFFERS (jumplist history)
m("<BS>", "<C-O>", "Jumplist back")
m("<CR>", "<C-I>", "Jumplist forward")
-- quickfix/location list: Enter must jump to the entry, not the jumplist
vim.api.nvim_create_autocmd("FileType", {
	pattern = "qf",
	callback = function(ev)
		vim.keymap.set("n", "<CR>", "<CR>", { buffer = ev.buf })
	end,
})

-- TABS MOVE
m("<leader><", "<cmd>:tabm -1<cr>", "Move tab left")
m("<leader>>", "<cmd>:tabm +1<cr>", "Move tab right")

-- WINDOW FOCUS
m("<leader>h", "<C-W>h", "Focus window left")
m("<leader>j", "<C-W>j", "Focus window down")
m("<leader>k", "<C-W>k", "Focus window up")
m("<leader>l", "<C-W>l", "Focus window right")

-- WINDOW MOVE (bumped to Ctrl+Shift since Shift is now taken by tabs)
m("<leader><C-H>", "<C-W>H", "Move window left")
m("<leader><C-J>", "<C-W>J", "Move window down")
m("<leader><C-K>", "<C-W>K", "Move window up")
m("<leader><C-L>", "<C-W>L", "Move window right")

-- WINDOW RESIZE
m("<leader><A-h>", "<C-W><", "Narrower window")
m("<leader><A-j>", "<C-W>-", "Shorter window")
m("<leader><A-k>", "<C-W>+", "Taller window")
m("<leader><A-l>", "<C-W>>", "Wider window")
m("<leader>=", "<C-W>=", "Equalize windows")

-- NEW SPLIT (down/right, matches Zellij pane-mode d/r)
m("<leader>d", "<C-W>s", "Split down")
m("<leader>r", "<C-W>v", "Split right")

-- WINDOW CLOSE (matches Zellij CloseFocus)
m("<leader>x", "<cmd>:q<cr>", "Close window")

-- UNDO/REDO
m("<leader>u", "u", "Undo")
m("<leader>U", "<C-r>", "Redo")
