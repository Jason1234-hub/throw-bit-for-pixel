-- Every drawing is well formed and every tier of every hero has its own silhouette.
local S = require("../src/shared/Sprites")
assert(#S.List == 44)
local per, shapes, names, total = {}, {}, {}, 0
for i, sp in S.List do
	per[sp.zone] = (per[sp.zone] or 0) + 1
	assert(not names[sp.name], sp.name .. " is used twice")
	names[sp.name] = true
	for t = 1, 8 do
		local what = sp.name .. " drawing " .. t
		local rows = S.art(i, t)
		local cells, w, h = S.cells(i, t)
		assert(h == #rows and h >= 14 and h <= 44 and w <= 54, what .. " is " .. w .. "x" .. h)
		for _, r in rows do assert(#r == w and not r:find("[^%.a-z]"), what .. ": " .. r) end
		assert(#cells < 560, what .. " needs " .. #cells .. " blocks")
		-- painting the blocks in order gives the drawing back, for normal and for low blocks
		for _, tall in { 99, 3 } do
			local seen, last = {}, 0
			for _, c in S.cells(i, t, tall) do
				assert(c.layer >= last and c.height <= tall, what)
				last = c.layer
				for x = c.x, c.x + c.width - 1 do for y = c.y, c.y + c.height - 1 do seen[(h - y) * w + x] = c.layer end end
			end
			for y, r in rows do for x = 1, w do
				local want = r:sub(x, x)
				local got = seen[(y - 1) * w + x]
				assert((want == "." and not got) or got == want:byte() - 97, what .. " is painted wrong at " .. x .. "," .. y)
			end end
		end
		if t <= 7 then
			local shape = table.concat(rows, "/"):gsub("[^%./]", "#")
			assert(not shapes[shape], what .. " repeats another shape")
			shapes[shape] = true; total += 1
		end
	end
end
for z = 1, 8 do assert(per[z] == (if z <= 4 then 5 else 6), "zone " .. z) end
print("art tests passed: " .. total .. " different silhouettes")
