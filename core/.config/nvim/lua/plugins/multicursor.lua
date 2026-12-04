-- multiple cursors (VS Code style). Cursors are added with <leader>m group or <C-n>,
-- after that vim works as usual; <Esc> collapses back to one cursor.
-- Keys from addKeymapLayer are active only while several cursors exist.
-- :h multicursor
local M = {}

function M.setup()
	local mc = require("multicursor-nvim")
	mc.setup()

	local function map(mode, lhs, rhs, desc)
		vim.keymap.set(mode, lhs, rhs, { desc = desc })
	end

	-- add cursors by match: word under cursor, or every selection in visual mode
	map({ "n", "x" }, "<C-n>", function() mc.matchAddCursor(1) end, "Cursor at next match")
	map({ "n", "x" }, "<leader>mN", function() mc.matchAddCursor(-1) end, "Cursor at previous match")
	map({ "n", "x" }, "<leader>mA", mc.matchAllAddCursors, "Cursor at all matches in buffer")
	map({ "n", "x" }, "<leader>ms", function() mc.matchSkipCursor(1) end, "Skip next match")
	map({ "n", "x" }, "<leader>mS", function() mc.matchSkipCursor(-1) end, "Skip previous match")

	-- add cursors by line
	map({ "n", "x" }, "<leader>mj", function() mc.lineAddCursor(1) end, "Cursor on line below")
	map({ "n", "x" }, "<leader>mk", function() mc.lineAddCursor(-1) end, "Cursor on line above")
	map({ "n", "x" }, "<leader>mJ", function() mc.lineSkipCursor(1) end, "Skip line below")
	map({ "n", "x" }, "<leader>mK", function() mc.lineSkipCursor(-1) end, "Skip line above")

	-- cursor per match of a motion inside a range: <leader>moiwap
	map({ "n", "x" }, "<leader>mo", mc.operator, "Cursors per match of motion")

	-- toggle: while off only the main cursor moves
	map({ "n", "x" }, "<leader>mq", mc.toggleCursor, "Toggle multicursor")

	-- insert/append at every visual selection (multicursor-aware <C-v> I/A)
	map("x", "I", mc.insertVisual, "Insert at each selection")
	map("x", "A", mc.appendVisual, "Append at each selection")

	-- layerSet takes vim.keymap.set opts as 4th arg, not a desc string
	mc.addKeymapLayer(function(layerSet)
		layerSet({ "n", "x" }, "<left>", mc.prevCursor, { desc = "Previous cursor" })
		layerSet({ "n", "x" }, "<right>", mc.nextCursor, { desc = "Next cursor" })
		-- shadows <leader>x = close window, but only while cursors are active
		layerSet({ "n", "x" }, "<leader>x", mc.deleteCursor, { desc = "Delete cursor" })
		layerSet("n", "<Esc>", function()
			if not mc.cursorsEnabled() then
				mc.enableCursors()
			else
				mc.clearCursors()
			end
		end, { desc = "Collapse cursors" })
	end)
end

return M
