-- Prints every creature's pixels at every tier, for drawing a preview sheet.
local S = require("../src/shared/Sprites")
for i in S.List do for t = 1, 7 do
	local cells, w, h = S.cells(i, t, false)
	for _, c in cells do print(i, t, w, h, c.x, c.y, c.r // 1, c.g // 1, c.b // 1) end
end end
