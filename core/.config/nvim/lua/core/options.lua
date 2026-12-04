local opt = require('core/utils').opt
local g = require('core/utils').g

g.mapleader = " " -- должно стоять до require("keymaps") в init.lua
g.netrw_banner = 0

opt.termguicolors = true

opt.colorcolumn = "80"    -- Разделитель на 80 символов
opt.cursorline = true     -- Подсветка строки с курсором
opt.number = true         -- Включаем нумерацию строк
opt.relativenumber = true -- Вкл. относительную нумерацию строк
opt.so = 999              -- Курсор всегда в центре экрана
opt.undofile = true       -- Возможность отката назад
opt.splitright = true     -- Вертикальные сплиты становятся справа
opt.splitbelow = true     -- Горизонтальные сплиты становятся снизу
opt.signcolumn = "yes"    -- Не прыгать из-за диагностик
opt.updatetime = 300
opt.backup = false
opt.writebackup = false

opt.ignorecase = true  -- Игнорировать регистр при поиске
opt.smartcase = true   -- Не игнорировать регистр, если есть символы в верхнем регистре
opt.showmatch = true   -- Подсвечивать найденные текстовые объекты

opt.shiftwidth = 4     -- shift 4 spaces when tab
opt.tabstop = 4        -- 1 tab == 4 spaces
opt.smartindent = true -- Подстраивать новые строки под предыдущий отступ

opt.list = true
opt.listchars = { eol = "󰘌", tab = "--.", trail = "⊥", leadmultispace = ". ", extends = "#", precedes = "#" } -- отображение конца строки и тд

-- Env is unreliable here: a zellij session started locally (WAYLAND_DISPLAY set, no SSH_*)
-- and later attached over ssh spawns panes with the local env. So copy goes to BOTH:
-- OSC 52 (reaches the terminal of whoever is attached, local or remote) and wl-copy
-- (desktop clipboard) when there is a display. Paste never uses OSC 52: zellij doesn't
-- answer OSC 52 read queries, so nvim would hang waiting. Over ssh paste with the
-- terminal (ctrl+shift+v) instead.
do
  local osc52 = require('vim.ui.clipboard.osc52')
  local has_wl = vim.env.WAYLAND_DISPLAY and vim.fn.executable('wl-copy') == 1

  local function copy(reg)
    local osc = osc52.copy(reg)
    return function(lines, regtype)
      osc(lines, regtype)
      if has_wl then
        local args = reg == '*' and { 'wl-copy', '--primary' } or { 'wl-copy' }
        vim.system(args, { stdin = table.concat(lines, '\n') })
      end
    end
  end

  local function paste(reg)
    if has_wl then
      return reg == '*' and { 'wl-paste', '--no-newline', '--primary' } or { 'wl-paste', '--no-newline' }
    end
    return function()
      return { vim.fn.split(vim.fn.getreg('"'), '\n'), vim.fn.getregtype('"') }
    end
  end

  vim.g.clipboard = {
    name = 'OSC 52 + wl-copy',
    copy = { ['+'] = copy('+'), ['*'] = copy('*') },
    paste = { ['+'] = paste('+'), ['*'] = paste('*') },
  }
end
opt.clipboard = "unnamedplus"
opt.completeopt = "menuone,noselect" -- Автодополнение (встроенное в Neovim)

-- spellcheck
-- opt.spell = true
opt.spelllang = "en_us,ru"

-- windows specific
vim.opt.updatetime = 500  -- Увеличьте для WSL
vim.opt.timeoutlen = 500
vim.opt.ttimeoutlen = 100

-- normal/visual-mode commands (hjkl, dd, yy, etc.) keep working when the OS
-- keyboard layout is switched to Cyrillic (ЙЦУКЕН) — remaps each Russian key
-- back to its Latin counterpart for command lookup only; insert-mode typing
-- is unaffected since 'langremap' defaults off.
vim.opt.langmap = "йцукенгшщзфывапролдячсмитьЙЦУКЕНГШЩЗФЫВАПРОЛДЯЧСМИТЬ;qwertyuiopasdfghjklzxcvbnmQWERTYUIOPASDFGHJKLZXCVBNM"
