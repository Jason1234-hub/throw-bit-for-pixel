-- Prints every hero's blocks at every tier, in painting order, for drawing a preview sheet.
local S = require("../src/shared/Sprites")
for i in S.List do for t = 1, 7 do
	local cells, w, h = S.cells(i, t)
	for _, c in cells do print(i, t, w, h, c.x, c.y, c.width, c.height, c.r, c.g, c.b) end
end end
