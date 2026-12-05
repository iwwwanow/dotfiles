return {
	-- тема из токенов uiu (colors/uiu.lua генерирует packages/theme-gen)
	{
		"iwwwanow/uiu",
		lazy = false,
		priority = 1000,
		config = function()
			vim.cmd.colorscheme("uiu")
		end,
	},

	{ "ngynkvn/gotmpl.nvim", opts = {} },

	-- browser preview for markdown (+ mermaid, KaTeX), HTML, SVG, AsciiDoc; pure Lua,
	-- no Node/binary (replaced iamcco/markdown-preview.nvim, whose binary never
	-- got installed). :LivePreview start | close | pick
	{
		"brianhuster/live-preview.nvim",
		cmd = "LivePreview",
		dependencies = { "nvim-telescope/telescope.nvim" },
	},

	-- {
	-- 	"Mofiqul/adwaita.nvim",
	-- 	lazy = false,
	-- 	priority = 1000,
	--
	-- 	-- configure and set on startup
	-- 	config = function()
	-- 		vim.g.adwaita_darker = false -- for darker version
	-- 		vim.g.adwaita_disable_cursorline = false -- to disable cursorline
	-- 		vim.g.adwaita_transparent = false -- makes the background transparent
	-- 		vim.cmd("colorscheme adwaita")
	-- 	end,
	-- },
	{
		"nvim-lualine/lualine.nvim",
		config = function()
			require("plugins.lualine").setup()
		end,
	},
	-- commenting is built in (gc/gcc, nvim 0.10+) and follows treesitter injections
	-- (svelte/vue <script>/<style> get // and /* */ on their own); this plugin is
	-- only for JSX/TSX markup, where it hooks the built-in gc to emit {/* */}
	{
		"JoosepAlviste/nvim-ts-context-commentstring",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		config = function()
			require("plugins/nvim-ts-context-commentstring")
		end,
	},
	{
		"folke/todo-comments.nvim",
		dependencies = { "nvim-lua/plenary.nvim" },
		config = function()
			require("todo-comments").setup()
		end,
	},
	{
		"tpope/vim-surround",
	},
	{
		"jake-stewart/multicursor.nvim",
		branch = "1.0",
		config = function()
			require("plugins.multicursor").setup()
		end,
	},
	{
		"windwp/nvim-autopairs",
		config = function()
			require("nvim-autopairs").setup()
		end,
	},
	{
		"nvim-telescope/telescope.nvim",
		dependencies = { "nvim-lua/plenary.nvim" },
		lazy = true,
		config = function()
			require("plugins/telescope")
		end,
	},
	{
		-- popup with the next possible keys after a prefix (<leader>, g, [, ...);
		-- labels come from each keymap's desc
		"folke/which-key.nvim",
		event = "VeryLazy",
		opts = {
			spec = {
				{ "<leader>f", group = "find (telescope) / FIX" },
				{ "<leader>g", group = "LSP goto / hover" },
				{ "<leader>c", group = "code" },
				{ "<leader>t", group = "TODO" },
				{ "<leader>i", group = "INFO" },
				{ "<leader>v", group = "git (gitsigns)" },
				{ "<leader>m", group = "multicursor" },
			},
		},
	},
	{
		"lewis6991/gitsigns.nvim",
		event = { "BufReadPre", "BufNewFile" },
		config = function()
			require("plugins/gitsigns")
		end,
	},
	{
		"lbrayner/vim-rzip",
	},
	{
		"stevearc/oil.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		config = function()
			require("plugins/oil")
		end,
	},
	{
		"mason-org/mason.nvim",
		build = ":MasonUpdate",
		config = function()
			require("plugins.mason").setup()
		end,
	},
	-- {
	-- 	"pmizio/typescript-tools.nvim",
	-- 	dependencies = { "nvim-lua/plenary.nvim", "neovim/nvim-lspconfig" },
	-- 	opts = {},
	-- },
	{
		"mason-org/mason-lspconfig.nvim",
		opts = {},
		dependencies = {
			{ "mason-org/mason.nvim", opts = {} },
			"neovim/nvim-lspconfig",
		},
		config = function()
			require("plugins/lsp").setup()
		end,
	},
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			require("plugins/treesitter")
		end,
	},
	{
		"luckasRanarison/tree-sitter-hypr",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
	},
	{
		"stevearc/conform.nvim",
		event = { "BufReadPre", "BufNewFile" },
		config = function()
			vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
				pattern = { "*.tmpl" },
				callback = function()
					vim.bo.filetype = "gotmpl"
				end,
			})

			require("conform").setup({
				formatters = {
					eslint_d = {
						condition = function(_, ctx)
							return vim.fs.find(
								{ "eslint.config.js", "eslint.config.mjs", ".eslintrc.js", ".eslintrc.cjs", ".eslintrc.json", ".eslintrc.yml", ".eslintrc.yaml" },
								{ upward = true, path = ctx.filename }
							)[1] ~= nil
						end,
					},
				},
				formatters_by_ft = {
					-- eslint_d когда есть конфиг, иначе prettier
					typescript = { "eslint_d", "prettier", stop_after_first = true },
					javascript = { "eslint_d", "prettier", stop_after_first = true },
					typescriptreact = { "eslint_d", "prettier", stop_after_first = true },
					javascriptreact = { "eslint_d", "prettier", stop_after_first = true },
					go = { "gofumpt", "goimports-reviser", "golines" },
					zig = { "zigfmt" },
					gotmpl = { "prettier" },
					json = { "prettier" },
					html = { "prettier" },
					css = { "prettier" },
					lua = { "stylua" },
					markdown = { "prettier" },
				},
				-- LSP форматирует только filetype без форматтера в conform:
				-- svelte идёт через svelte-language-server (свой prettier + plugin-svelte)
				format_on_save = function()
					return { timeout_ms = 5000, lsp_format = "fallback" }
				end,
			})
		end,
	},
	{
		"nvim-lua/plenary.nvim",
	},
	{
		"nvim-tree/nvim-web-devicons",
		config = function()
			-- все иконки одним цветом. devicons сам ставит DevIconDefault (#6d8086)
			-- при setup и на каждый ColorScheme — тема его не перебьёт, поэтому
			-- цвет роли accent-interactive из uiu отдаём самому devicons
			local devicons = require("nvim-web-devicons")
			devicons.setup({
				color_icons = false,
			})
			local ok, uiu = pcall(require, "uiu")
			if ok then
				local d = devicons.get_default_icon()
				devicons.set_default_icon(d.icon, uiu.colors.accent_interactive, d.cterm_color)
			end
		end,
	},
	{
		"terrastruct/d2-vim",
		ft = { "d2" },
	},
	{
		"ziglang/zig.vim",
		ft = { "zig" },
	},

	-- cmp
	{
		"hrsh7th/nvim-cmp",
		event = "InsertEnter",
		dependencies = {
			"hrsh7th/cmp-nvim-lsp",
			"hrsh7th/cmp-buffer",
			"hrsh7th/cmp-path",
			"saadparwaiz1/cmp_luasnip",
			"L3MON4D3/LuaSnip",
			"rafamadriz/friendly-snippets",
			-- TODO: didnt work
			"David-Kunz/cmp-npm",
			-- TODO: test it
			"Snikimonkd/cmp-go-pkgs",
			-- TODO: test it: vim.g.css_variables_files = { "variables.css" }
			"roginfarrer/cmp-css-variables",
			-- TODO: install it
			-- "kristijanhusak/vim-dadbod-completion",
		},
		config = function()
			require("plugins.cmp").setup()
		end,
	},

	{
		"Jezda1337/nvim-html-css",
		dependencies = { "hrsh7th/nvim-cmp", "nvim-treesitter/nvim-treesitter" }, -- Use this if you're using nvim-cmp
		-- dependencies = { "saghen/blink.cmp", "nvim-treesitter/nvim-treesitter" }, -- Use this if you're using blink.cmp
		opts = {
			enable_on = { -- Example file types
				"html",
				"htmldjango",
				"tsx",
				"jsx",
				"erb",
				"svelte",
				"vue",
				"blade",
				"php",
				"templ",
				"tmpl",
				"astro",
			},
			handlers = {
				definition = {
					bind = "gd",
				},
				hover = {
					bind = "K",
					wrap = true,
					border = "none",
					position = "cursor",
				},
			},
			documentation = {
				auto_show = true,
			},
			style_sheets = {
				"https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css",
				"https://cdnjs.cloudflare.com/ajax/libs/bulma/1.0.3/css/bulma.min.css",
				-- TODO: path to styles
				"./index.css", -- `./` refers to the current working directory.
			},
		},
	},
}
