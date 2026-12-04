local parsers = {
	"c",
	"cpp",
	"lua",
	"vim",
	"vimdoc",
	"query",
	"typescript",
	"javascript",
	"tsx",
	"html",
	"css",
	"svelte",
	"sql",
	"embedded_template",
	"gitignore",
	"jsdoc",
	"json",
	"markdown",
	"markdown_inline",
	"bash",
	"zig",
}

require("nvim-treesitter").setup({
	install_dir = vim.fn.stdpath("data") .. "/site",
})

require("nvim-treesitter").install(parsers)

-- Enable treesitter highlighting and indentation per filetype
local ft_to_parser = {
	c = "c",
	cpp = "cpp",
	lua = "lua",
	vim = "vim",
	help = "vimdoc",
	typescript = "typescript",
	javascript = "javascript",
	typescriptreact = "tsx",
	javascriptreact = "tsx",
	html = "html",
	css = "css",
	svelte = "svelte",
	sql = "sql",
	json = "json",
	markdown = "markdown",
	bash = "bash",
	sh = "bash",
	gitignore = "gitignore",
	zig = "zig",
}

vim.api.nvim_create_autocmd("FileType", {
	pattern = vim.tbl_keys(ft_to_parser),
	callback = function(ev)
		local ok, err = pcall(vim.treesitter.start, ev.buf)
		if not ok then
			vim.notify("treesitter: " .. tostring(err), vim.log.levels.WARN)
		end
		vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
	end,
})

-- Hypr parser registration (only if compiled)
local hypr_so = vim.fn.stdpath("data") .. "/site/parser/hypr.so"
if vim.uv.fs_stat(hypr_so) then
	vim.treesitter.language.add("hypr", {
		path = hypr_so,
		symbol_name = "tree_sitter_hypr",
	})
	vim.api.nvim_create_autocmd("FileType", {
		pattern = { "hypr" },
		callback = function(ev)
			pcall(vim.treesitter.start, ev.buf)
		end,
	})
end
