-- git hunks in the sign column + per-hunk actions; <leader>v = "version control"
-- (<leader>g is LSP goto, <leader>h is window focus)
require("gitsigns").setup({
	on_attach = function(bufnr)
		local gs = require("gitsigns")
		local function map(mode, lhs, rhs, desc)
			vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
		end

		map("n", "]h", function() gs.nav_hunk("next") end, "Next git hunk")
		map("n", "[h", function() gs.nav_hunk("prev") end, "Previous git hunk")

		map("n", "<leader>vp", gs.preview_hunk_inline, "Preview hunk (inline)")
		map("n", "<leader>vs", gs.stage_hunk, "Stage / unstage hunk")
		map("n", "<leader>vr", gs.reset_hunk, "Reset hunk")
		map("v", "<leader>vs", function() gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, "Stage selected lines")
		map("v", "<leader>vr", function() gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, "Reset selected lines")
		map("n", "<leader>vS", gs.stage_buffer, "Stage whole file")
		map("n", "<leader>vR", gs.reset_buffer, "Reset whole file")
		map("n", "<leader>vb", function() gs.blame_line({ full = true }) end, "Blame line")
		map("n", "<leader>vB", gs.toggle_current_line_blame, "Toggle inline blame")
		map("n", "<leader>vd", gs.diffthis, "Diff file vs index")
		map("n", "<leader>vq", function() gs.setqflist("all") end, "All hunks in repo → quickfix")
	end,
})
