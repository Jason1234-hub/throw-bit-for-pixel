--!strict
-- The heroes, five or six per zone. Their drawings are in Heroes1.luau to Heroes8.luau, one file per zone:
-- a hero has its own drawing at every bit depth, with better gear, more pixels and more colours each time.
local Sprites = {}

-- a and b are typical colours of the hero, used for confetti.
export type Species = { name: string, zone: number, mult: number, a: { number }, b: { number } }
export type Art = { colors: string, glow: string?, rows: { string } }

local function s(name: string, zone: number, mult: number, a: { number }, b: { number }): Species
	return { name = name, zone = zone, mult = mult, a = a, b = b }
end

Sprites.List = {
	s("Bunpost", 1, 1, { 251, 209, 123 }, { 234, 71, 61 }),
	s("Lutebyte", 1, 1.6, { 28, 106, 144 }, { 247, 201, 103 }),
	s("Safarix", 2, 1, { 244, 195, 141 }, { 139, 95, 93 }),
	s("Brawlbit", 2, 1.6, { 248, 154, 62 }, { 213, 49, 48 }),
	s("Ursabit", 3, 1, { 200, 106, 81 }, { 250, 218, 106 }),
	s("Fangbyte", 3, 1.6, { 236, 199, 141 }, { 158, 109, 89 }),
	s("Punchip", 4, 1, { 215, 38, 80 }, { 246, 205, 169 }),
	s("Pyrobyte", 4, 1.6, { 244, 78, 60 }, { 252, 221, 101 }),
	s("Ollipix", 5, 1, { 249, 225, 132 }, { 107, 88, 134 }),
	s("Turbobit", 5, 1.6, { 224, 39, 63 }, { 98, 164, 252 }),
	s("Bambyte", 6, 1, { 234, 164, 68 }, { 246, 227, 198 }),
	s("Shinobit", 6, 1.6, { 147, 78, 198 }, { 71, 47, 105 }),
	s("Aeropix", 7, 1, { 248, 147, 52 }, { 240, 213, 193 }),
	s("Shieldbit", 7, 1.6, { 59, 113, 236 }, { 248, 203, 75 }),
	s("Cosmobit", 8, 1, { 219, 149, 116 }, { 245, 240, 235 }),
	s("Owlgebra", 8, 1.6, { 242, 177, 70 }, { 245, 240, 235 }),
	-- Added later, so they sit at the end: saves refer to heroes by position.
	s("Sporelle", 1, 2.4, { 221, 40, 56 }, { 224, 172, 164 }),
	s("Tigrix", 2, 2.4, { 250, 172, 58 }, { 194, 82, 46 }),
	s("Valkyrix", 3, 2.4, { 250, 225, 144 }, { 33, 59, 156 }),
	s("Kitsubit", 4, 2.4, { 248, 139, 88 }, { 165, 54, 43 }),
	s("Beatbyte", 5, 2.4, { 171, 216, 88 }, { 195, 86, 195 }),
	s("Sprayla", 6, 2.4, { 247, 218, 100 }, { 143, 114, 213 }),
	s("Voltbyte", 7, 2.4, { 244, 187, 76 }, { 24, 157, 253 }),
	s("Corvobit", 8, 2.4, { 96, 76, 123 }, { 241, 205, 145 }),
	s("Petalyn", 1, 3.2, { 173, 72, 101 }, { 248, 194, 191 }),
	s("Sylvabit", 1, 4.2, { 245, 221, 61 }, { 123, 213, 112 }),
	s("Crimbyte", 2, 3.2, { 229, 88, 72 }, { 248, 206, 127 }),
	s("Solarise", 2, 4.2, { 241, 168, 69 }, { 123, 64, 57 }),
	s("Glacielle", 3, 3.2, { 74, 110, 233 }, { 242, 204, 144 }),
	s("Frostbyte", 3, 4.2, { 76, 115, 230 }, { 28, 34, 105 }),
	s("Onibyte", 4, 3.2, { 209, 47, 63 }, { 253, 231, 107 }),
	s("Drakonix", 4, 4.2, { 231, 51, 53 }, { 247, 176, 62 }),
	s("Riffbit", 5, 3.2, { 67, 95, 183 }, { 199, 40, 88 }),
	s("Idolette", 5, 4.2, { 247, 157, 196 }, { 143, 51, 87 }),
	s("Hackitty", 5, 5.5, { 20, 215, 249 }, { 88, 68, 130 }),
	s("Shadowbit", 6, 3.2, { 245, 203, 115 }, { 159, 84, 172 }),
	s("Antlera", 6, 4.2, { 190, 108, 70 }, { 165, 212, 111 }),
	s("Hexabyte", 6, 5.5, { 81, 53, 122 }, { 205, 63, 251 }),
	s("Medibit", 7, 3.2, { 90, 210, 185 }, { 241, 174, 181 }),
	s("Lunabelle", 7, 4.2, { 106, 126, 230 }, { 247, 217, 180 }),
	s("Seraphix", 7, 5.5, { 247, 169, 220 }, { 182, 87, 146 }),
	s("Neonin", 8, 3.2, { 73, 54, 103 }, { 182, 68, 244 }),
	s("Eclipsa", 8, 4.2, { 128, 116, 199 }, { 245, 163, 57 }),
	s("Null Prince", 8, 5.5, { 245, 217, 104 }, { 201, 100, 194 }),
} :: { Species }

local art: { [number]: { Art } } = {}
for _, zone in {
	require("./Heroes1"), require("./Heroes2"), require("./Heroes3"), require("./Heroes4"),
	require("./Heroes5"), require("./Heroes6"), require("./Heroes7"), require("./Heroes8"),
} :: { { [number]: { Art } } } do
	for id, drawings in zone do
		art[id] = drawings
	end
end

Sprites.ROAMING = 8 -- the small drawing used for heroes that walk around the zones
-- Better drawings have more and smaller pixels. This is the size of one, next to a pixel of the old 16x16 art.
Sprites.PIXEL = { 0.51, 0.51, 0.57, 0.58, 0.61, 0.61, 0.62, 0.45 }

function Sprites.rainbow(hue: number): { number }
	local function channel(offset: number): number
		return 155 + 100 * math.cos((hue - offset) * 2 * math.pi)
	end
	return { channel(0), channel(1 / 3), channel(2 / 3) }
end

---------------------------------------------------------------- Reading drawings
-- A block of equal pixels. x and y are its bottom left pixel, counted from the bottom left of the drawing.
-- Blocks with a higher layer are painted over the ones below. outline is a flag for glowing pixels.
export type Cell = { x: number, y: number, r: number, g: number, b: number, width: number, height: number, layer: number, outline: boolean }

-- Simple drawings: joins equal neighbours in a row.
function Sprites.scan(rows: { string }, colorOf: (ch: string) -> ({ number }, boolean)): { Cell }
	local out: { Cell } = {}
	for row, line in rows do
		local x = 1
		while x <= #line do
			local ch = string.sub(line, x, x)
			local width = 1
			if ch ~= "." then
				while x + width <= #line and string.sub(line, x + width, x + width) == ch do
					width += 1
				end
				local c, flag = colorOf(ch)
				table.insert(out, { x = x, y = #rows + 1 - row, r = c[1], g = c[2], b = c[3], width = width, height = 1, layer = 0, outline = flag })
			end
			x += width
		end
	end
	return out
end

-- Heroes: covers each colour with as few blocks as possible. A block may run underneath colours that are
-- painted later, which needs less than half the blocks of joining rows. tall limits the height of a block.
local function cover(rows: { string }, tall: number): { Cell }
	local height, width = #rows, #rows[1]
	local rank: { { number } } = {}
	local top = 0
	for y, line in rows do
		local r = table.create(width, 0)
		for x = 1, width do
			local byte = string.byte(line, x)
			r[x] = if byte == 46 then 0 else byte - 96 -- "." is 0, "a" is 1
			top = math.max(top, r[x])
		end
		rank[y] = r
	end
	local out: { Cell } = {}
	for layer = 1, top do
		for y = 1, height do
			for x = 1, width do
				if rank[y][x] ~= layer then
					continue
				end
				local first = x
				while first > 1 and math.abs(rank[y][first - 1]) >= layer do
					first -= 1
				end
				local best, bestLeft, bestWidth, bestHeight = 0, x, 1, 1
				for left = first, x do
					local right, count = width, 0
					for down = y, math.min(height, y + tall - 1) do
						local line = rank[down]
						local edge = left
						while edge <= right and math.abs(line[edge]) >= layer do
							edge += 1
						end
						edge -= 1
						if edge < x then
							break
						end
						if edge < right then -- narrower from here on, so count again
							right, count = edge, 0
							for above = y, down - 1 do
								for at = left, right do
									count += if rank[above][at] == layer then 1 else 0
								end
							end
						end
						for at = left, right do
							count += if line[at] == layer then 1 else 0
						end
						if count > best then
							best, bestLeft, bestWidth, bestHeight = count, left, right - left + 1, down - y + 1
						end
					end
				end
				for down = y, y + bestHeight - 1 do
					for at = bestLeft, bestLeft + bestWidth - 1 do
						if rank[down][at] == layer then
							rank[down][at] = -layer -- done
						end
					end
				end
				table.insert(out, {
					x = bestLeft, y = height - (y + bestHeight - 1) + 1, r = 0, g = 0, b = 0,
					width = bestWidth, height = bestHeight, layer = layer - 1, outline = false,
				})
			end
		end
	end
	return out
end

function Sprites.art(id: number, tier: number): { string }
	return art[id][tier].rows
end

local cache: { [string]: { Cell } } = {}

-- The blocks of a hero's drawing, plus its width and height in pixels. Do not change the blocks: they are shared.
function Sprites.cells(id: number, tier: number, tall: number?): ({ Cell }, number, number)
	local drawing = art[id][tier]
	local key = id .. ":" .. tier .. ":" .. (tall or 0)
	local cells = cache[key]
	if not cells then
		cells = cover(drawing.rows, tall or 99)
		local colors = string.split(drawing.colors, " ")
		for _, c in cells do
			local hex = tonumber(colors[c.layer + 1], 16) :: number
			c.r, c.g, c.b = hex // 65536, hex // 256 % 256, hex % 256
			c.outline = drawing.glow ~= nil and string.find(drawing.glow, string.char(97 + c.layer), 1, true) ~= nil
		end
		cache[key] = cells
	end
	return cells, #drawing.rows[1], #drawing.rows
end

-- Solid black shape for heroes not found yet.
function Sprites.silhouette(id: number, tier: number): ({ Cell }, number, number)
	local rows = {}
	for i, r in Sprites.art(id, tier) do
		rows[i] = string.gsub(r, "[^.]", "a")
	end
	return cover(rows, 99), #rows[1], #rows
end

return Sprites
