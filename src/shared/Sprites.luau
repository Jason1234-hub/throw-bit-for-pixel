--!strict
-- Original pixel creatures, three per zone. These are the 8x8 forms used at 1-Bit and 2-Bit;
-- the bigger forms are in Forms.luau. Every tier of a creature has its own silhouette.
-- .=empty  #=outline  a=main  b=second  w=light  e=eye
local Forms = require("./Forms")

local Sprites = {}

export type Species = { name: string, zone: number, mult: number, a: { number }, b: { number }, rows: { string } }

local function s(name: string, zone: number, mult: number, a: { number }, b: { number }, rows: { string }): Species
	return { name = name, zone = zone, mult = mult, a = a, b = b, rows = rows }
end

Sprites.List = {
	s("Blip", 1, 1, { 120, 220, 90 }, { 60, 160, 70 }, {
		"...##...", "..#ww#..", ".#aaaa#.", "#aeaaea#", "#aaaaaa#", "#abbbba#", "#aaaaaa#", ".######.",
	}),
	s("Bunbyte", 1, 1.6, { 245, 225, 215 }, { 255, 140, 165 }, {
		".#...#..", "#b#.#b#.", "#a###a#.", "#aaaaa#.", "#eaaae#.", "#aabaa#.", "#aaaaa##", ".#####w#",
	}),
	s("Cactibit", 2, 1, { 70, 175, 85 }, { 255, 110, 160 }, {
		"...bb...", "..#aa#..", "#.#aa#.#", "a#eaae#a", "aaaaaaaa", ".#aaaa#.", "..#aa#..", "..####..",
	}),
	s("Scorpixel", 2, 1.6, { 225, 125, 50 }, { 255, 210, 80 }, {
		".bb.....", "#..#....", "#a......", ".#a.####", "..#aaaa#", "#.#aeae#", "a#aaaaaa", "#.#.#.#.",
	}),
	s("Pingwin", 3, 1, { 60, 85, 140 }, { 255, 165, 50 }, {
		"..####..", ".#aaaa#.", "#aeaaea#", "#awbbwa#", "#awwwwa#", "#awwwwa#", ".#wwww#.", ".bb..bb.",
	}),
	s("Yetibyte", 3, 1.6, { 235, 245, 255 }, { 110, 170, 235 }, {
		"#.####.#", "#aaaaaa#", "#abbbba#", "abebbeba", "abbbbbba", "aab##baa", "#aaaaaa#", ".##..##.",
	}),
	s("Emberbug", 4, 1, { 230, 60, 40 }, { 255, 190, 40 }, {
		"#......#", ".#.##.#.", "..#aa#..", ".#eaae#.", "#abaaba#", "#aabbaa#", "#abaaba#", ".######.",
	}),
	s("Magmaw", 4, 1.6, { 125, 60, 65 }, { 255, 135, 30 }, {
		"#b.##.b#", "#aaaaaa#", "#aeaaea#", "#aaaaaa#", "#bwbwbw#", "#bbbbbb#", "#wbwbwb#", ".######.",
	}),
	s("Joystix", 5, 1, { 255, 75, 170 }, { 80, 230, 255 }, {
		"...aa...", "..awaa..", "..aaaa..", "...##...", ".######.", "#bebbeb#", "#bbbbbb#", "########",
	}),
	s("Invadot", 5, 1.6, { 150, 95, 255 }, { 255, 235, 90 }, {
		".#....#.", "..#..#..", ".aaaaaa.", "aaeaaeaa", "aaaaaaaa", "a.abba.a", "a.a..a.a", "..aa.aa.",
	}),
	s("Froglitch", 6, 1, { 105, 215, 60 }, { 230, 70, 230 }, {
		".##..##.", "#ea##ea#", "#aaaaaa#", "#abbbba#", "b#aaaa#b", "#aawwaa#", "#aawwaa#", "##.##.##",
	}),
	s("Snaketh", 6, 1.6, { 40, 165, 125 }, { 235, 225, 70 }, {
		".####...", "#aeae#..", "#aaaa#..", ".b##ab#.", "...#aa#.", ".##abb#.", "#aabaa##", ".######a",
	}),
	s("Cumulo", 7, 1, { 245, 250, 255 }, { 150, 200, 255 }, {
		"...###..", ".##www#.", "#wwaaa##", "#aaaaaa#", "#aeaaea#", "#baaaab#", ".######.", "..b..b..",
	}),
	s("Wingling", 7, 1.6, { 255, 215, 90 }, { 255, 255, 255 }, {
		"...bb...", "..#..#..", "b.#aa#.b", "bb#aa#bb", "bbeaaebb", ".b#aa#b.", "..#aa#..", "...##...",
	}),
	s("Voidling", 8, 1, { 90, 40, 160 }, { 200, 120, 255 }, {
		".#....#.", "#b#..#b#", "#aaaaaa#", "#awaawa#", "#aeaaea#", "#aaaaaa#", ".#abba#.", "..#..#..",
	}),
	s("Null King", 8, 1.6, { 45, 35, 75 }, { 255, 200, 50 }, {
		"b..bb..b", "bb.bb.bb", "bbbbbbbb", "#aaaaaa#", "#weaaew#", "#aaaaaa#", "#a#ww#a#", ".##..##.",
	}),
	-- Added later, so they sit at the end: saves refer to creatures by position.
	s("Shroomp", 1, 2.4, { 225, 60, 70 }, { 245, 225, 190 }, {
		"..####..", ".#aaaa#.", "#waaaaw#", "#aawwaa#", "########", ".#beeb#.", ".#bbbb#.", "..####..",
	}),
	s("Mummbit", 2, 2.4, { 230, 215, 175 }, { 60, 200, 190 }, {
		"..####..", ".#aaaa#.", "#a####a#", "#ab##ba#", "#a####a#", ".#aaaa#.", "#aa##aa#", ".##..##.",
	}),
	s("Frostag", 3, 2.4, { 170, 125, 95 }, { 190, 235, 255 }, {
		"b.b..b.b", ".bb..bb.", "..####..", "##aaaa##", ".#eaae#.", ".#aaaa#.", "..#ww#..", "...##...",
	}),
	s("Cinderfox", 4, 2.4, { 240, 120, 40 }, { 255, 225, 150 }, {
		"#......#", "a#....#a", "aa####aa", "#aaaaaa#", "#aeaaea#", "#wwaaww#", ".#w##w#.", "..####..",
	}),
	s("Robyte", 5, 2.4, { 165, 180, 200 }, { 70, 230, 255 }, {
		"...bb...", "########", "#aaaaaa#", "#abaaba#", "#aaaaaa#", "#a####a#", "########", ".##..##.",
	}),
	s("Oculag", 6, 2.4, { 235, 240, 235 }, { 170, 60, 220 }, {
		"..####..", ".#wwww#.", "#aabbaa#", "#abeeba#", "#aabbaa#", ".#aaaa#.", "#.####.#", ".#.##.#.",
	}),
	s("Skydrake", 7, 2.4, { 90, 170, 250 }, { 255, 235, 170 }, {
		"b......b", "#b####b#", "#aaaaaa#", "#eaaaae#", "#aaaaaa#", ".#b##b#.", ".#bbbb#.", "..####..",
	}),
	s("Reaperror", 8, 2.4, { 50, 45, 70 }, { 235, 235, 245 }, {
		"..####..", ".#aaaa#.", "#abbbba#", "#aebbea#", "#abbbba#", "#a#bb#a#", ".#aaaa#.", "#.#..#.#",
	}),
} :: { Species }

local function mix(p: { number }, q: { number }, t: number): { number }
	return { p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t }
end

local INK, FOREST, LIME, PALE = { 15, 56, 15 }, { 48, 98, 48 }, { 139, 172, 15 }, { 175, 200, 60 }
local GREENS: { [string]: { number } } = {
	["#"] = INK, e = INK, d = INK, n = INK, r = FOREST, b = FOREST, s = FOREST, k = FOREST, l = FOREST, m = FOREST,
	a = LIME, h = PALE, w = PALE, y = PALE,
}
local FIXED: { [string]: { number } } = {
	e = { 15, 15, 25 }, w = { 255, 255, 255 }, y = { 255, 205, 50 }, r = { 255, 70, 85 },
	m = { 90, 190, 255 }, l = { 95, 205, 85 }, k = { 130, 140, 160 }, n = { 145, 92, 50 },
}

function Sprites.rainbow(hue: number): { number }
	local function channel(offset: number): number
		return 155 + 100 * math.cos((hue - offset) * 2 * math.pi)
	end
	return { channel(0), channel(1 / 3), channel(2 / 3) }
end

-- Colour of one sprite character at a given tier. down is 0 at the top, 1 at the bottom.
function Sprites.color(sp: Species, tier: number, ch: string, down: number): { number }
	if tier == 1 then
		return if ch == "a" or ch == "w" then { 240, 240, 240 } else { 25, 25, 25 }
	elseif tier == 2 then
		return GREENS[ch]
	end
	if ch == "o" then -- outside edge at the top two tiers
		return if tier == 7 then Sprites.rainbow(down) else { 255, 200 - down * 60, 50 } -- rainbow (animated by the client) or gold
	end
	local c: { number }
	if ch == "#" then
		c = mix(sp.a, { 10, 10, 20 }, 0.78)
	elseif ch == "s" then
		c = mix(sp.a, { 30, 15, 70 }, 0.32)
	elseif ch == "h" then
		c = mix(sp.a, { 255, 255, 255 }, 0.45)
	elseif ch == "b" then
		c = sp.b
	elseif ch == "d" then
		c = mix(sp.b, { 60, 15, 60 }, 0.4)
	else
		c = FIXED[ch] or sp.a
	end
	if tier == 3 then -- crunchy limited palette
		return { math.round(c[1] / 85) * 85, math.round(c[2] / 85) * 85, math.round(c[3] / 85) * 85 }
	elseif tier >= 5 and ch ~= "e" and ch ~= "#" then -- smooth shading
		return if down < 0.5 then mix(c, { 255, 255, 255 }, (0.5 - down) * 0.4) else mix(c, { 40, 20, 90 }, (down - 0.5) * 0.45)
	end
	return c
end

---------------------------------------------------------------- Building each tier's drawing
local function mirror(rows: { string }): { string }
	local out = {}
	for i, r in rows do
		out[i] = r .. string.reverse(r)
	end
	return out
end

-- Draws `top` over `base` at column x, row y. under=true only fills empty pixels.
local function stamp(base: { string }, top: { string }, x: number, y: number, under: boolean)
	for i, line in top do
		local row = base[y + i - 1]
		if row then
			local chars = string.split(row, "")
			for c, ch in string.split(line, "") do
				local at = x + c - 1
				if ch ~= "." and chars[at] and (not under or chars[at] == ".") then
					chars[at] = ch
				end
			end
			base[y + i - 1] = table.concat(chars)
		end
	end
end

-- Puts a hat on the highest pixel in the middle of the head.
local function wear(rows: { string }, hat: { string }): { string }
	local width = #rows[1]
	local middle = width // 2
	local head = 1
	while head < #rows and string.sub(rows[head], middle, middle) == "." do
		head += 1
	end
	local out = table.clone(rows)
	while head <= #hat do
		table.insert(out, 1, string.rep(".", width))
		head += 1
	end
	stamp(out, hat, (width - #hat[1]) // 2 + 1, head - #hat, false)
	return out
end

-- Turns outline pixels that touch empty space into "o", so only the outside edge
-- glows at the top tiers and dark details such as mouths and visors stay readable.
local function markOuter(rows: { string }): { string }
	local out = {}
	for y, row in rows do
		local chars = string.split(row, "")
		for x, ch in chars do
			if ch == "#" then
				for _, d in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
					local near = rows[y + d[2]]
					local c = if near then string.sub(near, x + d[1], x + d[1]) else ""
					if x + d[1] < 1 or c == "" or c == "." then
						chars[x] = "o"
						break
					end
				end
			end
		end
		out[y] = table.concat(chars)
	end
	return out
end

local WING_SPACE = 5
local cache: { [string]: { string } } = {}

-- The finished drawing for a creature at a tier.
function Sprites.art(id: number, tier: number): { string }
	local key = id .. ":" .. tier
	if cache[key] then
		return cache[key]
	end
	local rows: { string }
	if tier <= 2 then
		rows = table.clone(Sprites.List[id].rows)
	elseif tier <= 4 then
		rows = mirror(Forms.List[id].mid)
	else
		rows = mirror(Forms.List[id].big)
	end
	if tier == 7 then
		local pad = string.rep(".", WING_SPACE)
		for i, r in rows do
			rows[i] = pad .. r .. pad
		end
		local left = Forms.Wings[(id - 1) % #Forms.Wings + 1]
		local right = {}
		for i, r in left do
			right[i] = string.reverse(r)
		end
		stamp(rows, left, 1, 4, true)
		stamp(rows, right, #rows[1] - #left[1] + 1, 4, true)
	end
	if tier == 2 then
		rows = wear(rows, Forms.SmallHats[(id - 1) % #Forms.SmallHats + 1])
	elseif tier == 4 then
		rows = wear(rows, Forms.BigHats[(id * 5) % #Forms.BigHats + 1])
	elseif tier >= 6 then
		rows = markOuter(wear(rows, Forms.Crowns[(id - 1) // 3 % #Forms.Crowns + 1]))
	end
	while not string.find(rows[1], "[^.]") do
		table.remove(rows, 1)
	end
	cache[key] = rows
	return rows
end

---------------------------------------------------------------- Reading drawings
-- x and y count from the bottom left. outline is a flag the caller chooses (used for glow).
export type Cell = { x: number, y: number, r: number, g: number, b: number, width: number, outline: boolean }

-- merge=true joins equal neighbours to use fewer parts. down runs 0 (top) to 1 (bottom).
function Sprites.scan(rows: { string }, merge: boolean, colorOf: (ch: string, down: number) -> ({ number }, boolean)): { Cell }
	local out: { Cell } = {}
	for row, line in rows do
		local x = 1
		while x <= #line do
			local ch = string.sub(line, x, x)
			local width = 1
			if ch ~= "." then
				while merge and x + width <= #line and string.sub(line, x + width, x + width) == ch do
					width += 1
				end
				local c, flag = colorOf(ch, (row - 1) / math.max(#rows - 1, 1))
				table.insert(out, { x = x, y = #rows + 1 - row, r = c[1], g = c[2], b = c[3], width = width, outline = flag })
			end
			x += width
		end
	end
	return out
end

-- Cells plus the drawing's width and height in pixels.
function Sprites.cells(id: number, tier: number, merge: boolean): ({ Cell }, number, number)
	local sp, rows = Sprites.List[id], Sprites.art(id, tier)
	return Sprites.scan(rows, merge, function(ch, down)
		return Sprites.color(sp, tier, ch, down), ch == "o"
	end), #rows[1], #rows
end

-- Solid black shape for creatures not found yet.
function Sprites.silhouette(id: number, tier: number): ({ Cell }, number, number)
	local rows = {}
	for i, r in Sprites.art(id, tier) do
		rows[i] = string.gsub(r, "[^.]", "#")
	end
	return Sprites.scan(rows, true, function()
		return { 0, 0, 0 }, false
	end), #rows[1], #rows
end

return Sprites
