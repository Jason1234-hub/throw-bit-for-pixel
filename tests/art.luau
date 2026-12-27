-- Every drawing is well formed and every tier of every creature has its own silhouette.
local S = require("../src/shared/Sprites")
local F = require("../src/shared/Forms")
assert(#S.List == 44 and #F.List == #S.List)
local per, shapes, total = {}, {}, 0
for i, sp in S.List do
	per[sp.zone] = (per[sp.zone] or 0) + 1
	assert(#sp.rows == 8, sp.name)
	for _, r in sp.rows do assert(#r == 8 and not r:find("[^%.#abwe]"), sp.name .. " " .. r) end
	for size, rows in { [12] = F.List[i].mid, [16] = F.List[i].big } do
		assert(#rows == size, sp.name .. " has " .. #rows .. " rows, needs " .. size)
		for n, r in rows do assert(#r == size / 2 and not r:find("[^%.#ashbdweyrmlkn]"), sp.name .. " " .. size .. " row " .. n .. ": " .. r) end
	end
	for t = 1, 7 do
		local cells, w = S.cells(i, t, true)
		local n = 0
		for _, c in cells do n += c.width end
		assert(n == #(S.cells(i, t, false)))
		local shape = table.concat(S.art(i, t), "/"):gsub("[^%./]", "#")
		assert(not shapes[shape], sp.name .. " tier " .. t .. " repeats another shape")
		shapes[shape] = true; total += 1
		for _, r in S.art(i, t) do assert(#r == w) end
	end
end
for z = 1, 8 do assert(per[z] == (if z <= 4 then 5 else 6), "zone " .. z) end
print("art tests passed: " .. total .. " different silhouettes")
