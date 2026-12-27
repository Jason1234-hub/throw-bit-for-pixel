-- Prints every Bit's pixels, for drawing a preview sheet.
local B = require("../src/shared/BitArt")
for i in B.List do for _, c in B.cells(i) do for k = 0, c.width - 1 do print(i, c.x + k, c.y, c.r, c.g, c.b) end end end
