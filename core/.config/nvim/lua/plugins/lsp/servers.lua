local M = {}

M = {
	lua_ls = {
		settings = {
			Lua = {
				diagnostics = { globals = { "vim" } },
				workspace = { checkThirdParty = false },
			},
		},
	},
	ts_ls = {},
	svelte = {
		settings = {
			svelte = {
				plugin = {
					svelte = {
						-- файлы проектов свёрстаны под ~120 колонок, а не под 80
						format = { config = { printWidth = 120 } },
					},
				},
			},
		},
	},
	html = {},
	cssls = {},
	jsonls = {},
	gopls = {},
	bashls = {},
	clangd = {},
	marksman = {},
	zls = {},
}

return M
