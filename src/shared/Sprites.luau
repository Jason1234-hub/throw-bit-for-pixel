--!strict
-- Original 8x8 pixel creatures, two per zone, in zone order.
-- .=empty  #=outline  a=main  b=second  w=light  e=eye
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
} :: { Species }

export type Cell = { x: number, y: number, r: number, g: number, b: number, width: number, outline: boolean }

local function mix(p: { number }, q: { number }, t: number): { number }
	return { p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t }
end

local GREENS = { ["#"] = { 15, 56, 15 }, e = { 15, 56, 15 }, b = { 48, 98, 48 }, a = { 139, 172, 15 }, w = { 175, 200, 60 } }

function Sprites.rainbow(hue: number): { number }
	local function channel(offset: number): number
		return 155 + 100 * math.cos((hue - offset) * 2 * math.pi)
	end
	return { channel(0), channel(1 / 3), channel(2 / 3) }
end

-- Colour of one sprite character at a given tier (row is 1..8 from the top).
function Sprites.color(sp: Species, tier: number, ch: string, row: number): { number }
	ch = string.lower(ch)
	if tier == 1 then
		return if ch == "#" or ch == "e" then { 25, 25, 25 } elseif ch == "b" then { 25, 25, 25 } else { 240, 240, 240 }
	elseif tier == 2 then
		return GREENS[ch]
	end
	local c: { number }
	if ch == "#" and tier == 6 then
		return { 255, 200 - row * 6, 50 } -- gold outline
	elseif ch == "#" and tier == 7 then
		local rgb = Sprites.rainbow(row / 8)
		return rgb -- the client animates this one
	elseif ch == "#" then
		c = mix(sp.a, { 10, 10, 20 }, 0.78)
	elseif ch == "e" then
		c = { 15, 15, 25 }
	elseif ch == "w" then
		c = { 255, 255, 255 }
	elseif ch == "b" then
		c = sp.b
	else
		c = sp.a
	end
	if tier == 3 then -- crunchy limited palette
		return { math.round(c[1] / 85) * 85, math.round(c[2] / 85) * 85, math.round(c[3] / 85) * 85 }
	elseif tier >= 5 and ch ~= "e" and ch ~= "#" then -- smooth shading
		return if row <= 4 then mix(c, { 255, 255, 255 }, (5 - row) * 0.09) else mix(c, { 40, 20, 90 }, (row - 4) * 0.09)
	end
	return c
end

-- Reads 8x8 text art. merge=true joins equal neighbours to use fewer parts.
-- colorOf returns the colour of a character and whether to flag it.
function Sprites.scan(rows: { string }, merge: boolean, colorOf: (ch: string, row: number) -> ({ number }, boolean)): { Cell }
	local out: { Cell } = {}
	for row, line in rows do
		local x = 1
		while x <= 8 do
			local ch = string.sub(line, x, x)
			local width = 1
			if ch ~= "." then
				while merge and x + width <= 8 and string.sub(line, x + width, x + width) == ch do
					width += 1
				end
				local c, flag = colorOf(ch, row)
				table.insert(out, { x = x, y = 9 - row, r = c[1], g = c[2], b = c[3], width = width, outline = flag })
			end
			x += width
		end
	end
	return out
end

function Sprites.cells(speciesId: number, tier: number, merge: boolean): { Cell }
	local sp = Sprites.List[speciesId]
	return Sprites.scan(sp.rows, merge, function(ch, row)
		return Sprites.color(sp, tier, ch, row), ch == "#"
	end)
end

return Sprites
