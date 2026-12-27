local S = require("../src/shared/Sprites")
for i in S.List do for t = 1, 7 do for _, c in S.cells(i, t, false) do print(i, t, c.x, c.y, c.r // 1, c.g // 1, c.b // 1) end end end
