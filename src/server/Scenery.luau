--!strict
-- Themed scenery for each zone: floor, props between the lanes, and a skyline along both edges.
-- Props, canyons and ridges are only in the strips between throwing lanes, so they never hide a landing or a reveal.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local PixelModel = require(Shared.PixelModel)

local Scenery = {}

-- Adds a block. x, z = centre and y = bottom, measured from the prop's own spot on the ground.
-- look: "neon", "glass", or nil for plain.
type Put = (sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3, look: string?) -> Part
type Prop = (put: Put, rng: Random) -> ()
type Theme = {
	props: { Prop },
	edge: (put: Put, rng: Random, k: number) -> (), -- one 10-stud slice of a side wall, k = 0 to 9; +X faces the field
	tiles: { Color3 },
	tileChance: number,
	tileLook: string?,
	extra: Prop?, -- built once, centred on the zone
}

local rgb = Color3.fromRGB
local WHITE = rgb(238, 242, 250)
local BLACK = rgb(20, 18, 28)

local function pick<T>(rng: Random, list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

-- Makes a part drift up and down on every client (see Ambience.luau).
-- Parts of one prop share a phase, so they move together.
local function bob(p: Part, height: number, phase: number)
	p:SetAttribute("Bob", height)
	p:SetAttribute("Phase", phase)
	p.CanCollide = false
	CollectionService:AddTag(p, "SceneryBob")
end

-- Makes a neon part switch on and off, like a status light.
local function blink(p: Part, phase: number)
	p:SetAttribute("Phase", phase)
	CollectionService:AddTag(p, "SceneryBlink")
end

-- A picture made of upright pixels, one block per run of the same letter.
local function picture(put: Put, rows: { string }, palette: { [string]: Color3 }, size: number, y: number, look: string?): { Part }
	local parts = {}
	for r, row in rows do
		local x = 1
		while x <= #row do
			local ch = string.sub(row, x, x)
			local width = 1
			while string.sub(row, x + width, x + width) == ch do
				width += 1
			end
			if ch ~= "." then
				table.insert(parts, put(width * size, size, size, (x + (width - 1) / 2 - (#row + 1) / 2) * size, y + (#rows - r) * size, 0, palette[ch], look))
			end
			x += width
		end
	end
	for _, p in parts do
		p:SetAttribute("Small", size < 1) -- a picture is hidden whole or not at all
	end
	return parts
end

-- Turns a Put so things built facing -Z face the field instead. Used on the side walls.
local function facing(put: Put, dx: number, dy: number, dz: number): Put
	return function(sx, sy, sz, x, y, z, color, look)
		return put(sz, sy, sx, dx - z, dy + y, dz + x, color, look)
	end
end

-- Three rows of ground climbing away from the field, split into small columns so the cliff looks
-- natural. Gives back the ground height of each row, for standing things on.
local ROW_X = { 0, -13, -26 }
type Ground = { body: { Color3 }, top: { Color3 }, rise: { number }, rough: number, cap: number, seed: number }
local function terraces(put: Put, rng: Random, k: number, ground: Ground): { number }
	local heights = {}
	for row, x in ROW_X do
		local lowest = math.huge
		for half = 0, 1 do
			local n = math.noise((k + half * 0.5) * 0.45, row * 5.7, ground.seed) + 0.5
			local h = ground.rise[row] + math.floor(n * ground.rough * row)
			local z, sx = half * 5 - 2.5, 14 + rng:NextInteger(-1, 0)
			put(sx, h + 4, 5, x, -4, z, ground.body[(k + half + row) % #ground.body + 1])
			put(sx + 0.8, ground.cap, 5, x, h, z, ground.top[(k * 2 + half + row) % #ground.top + 1])
			lowest = math.min(lowest, h + ground.cap)
			if rng:NextNumber() < 0.55 and h > 4 then -- a stone sticking out of the cliff
				put(1.2, 1.4, rng:NextInteger(2, 4), x + 7, h * rng:NextNumber(0.25, 0.7), z, ground.body[(k + half + row + 1) % #ground.body + 1])
			end
		end
		heights[row] = lowest
	end
	return heights
end

-- Liquid pouring down all three rows into a pool.
local function falls(put: Put, h: { number }, color: Color3, foam: Color3, look: string?)
	for row, x in ROW_X do
		put(14.8, 0.5, 4, x, h[row] + 0.1, 0, color, look)
		put(0.8, h[row] - (if row > 1 then h[row - 1] else 0) + 0.6, 4, x + 7.5, if row > 1 then h[row - 1] else 0, 0, color, look)
		put(1.6, 1, 5, x + 8, if row > 1 then h[row - 1] else 0, 0, foam, look)
		put(0.3, h[row] * 0.4, 0.7, x + 8, h[row] * 0.4, 1, foam, look)
	end
end

-- A dark opening at the foot of a cliff, with a frame and a light on each side.
local function cave(put: Put, x: number, y: number, frame: Color3, light: Color3)
	put(1, 6, 5.6, x + 0.2, y, 0, rgb(14, 12, 20))
	put(1.6, 1.4, 8, x + 0.4, y + 6, 0, frame)
	for side = -1, 1, 2 do
		put(1.6, 6, 1.4, x + 0.4, y, side * 3.4, frame)
		put(0.8, 1.2, 0.8, x + 1.6, y + 4, side * 3.4, light, "neon")
	end
end

---------------------------------------------------------------- 1. Grass Grid
local BARK, LEAF, LEAF2 = rgb(112, 76, 46), rgb(58, 138, 62), rgb(84, 168, 70)
local function oak(put: Put, rng: Random)
	local h = rng:NextInteger(5, 8)
	put(3, h, 3, 0, 0, 0, BARK)
	put(13, 5, 13, 0, h, 0, LEAF)
	put(9, 4, 9, 0, h + 5, 0, LEAF2)
	put(5, 2, 5, 0, h + 9, 0, LEAF)
	for _, at in { { 5, 6.8 }, { -4, 6.8 }, { -6.8, 3 }, { 6.8, -4 } } do -- apples
		put(1.5, 1.5, 1.5, at[1], h + 1, at[2], rgb(225, 60, 60))
	end
end
local function pine(put: Put)
	put(2, 4, 2, 0, 0, 0, BARK)
	for i = 0, 3 do
		put(11 - i * 2.7, 3.5, 11 - i * 2.7, 0, 3 + i * 3.5, 0, if i % 2 == 0 then LEAF else LEAF2)
	end
end
local function flowers(put: Put, rng: Random)
	put(13, 0.6, 13, 0, 0, 0, LEAF)
	for i = 0, 6 do
		local a = i * 0.9
		local x, z, h = math.cos(a) * 5, math.sin(a) * 5, rng:NextNumber(1.5, 3.5)
		put(0.5, h, 0.5, x, 0.6, z, LEAF2)
		put(2, 1.2, 2, x, 0.6 + h, z, pick(rng, { rgb(255, 110, 150), rgb(255, 215, 80), rgb(150, 120, 255), WHITE }))
	end
end
local function pond(put: Put)
	put(15, 0.8, 13, 0, 0, 0, rgb(150, 155, 160))
	put(13, 0.9, 11, 0, 0, 0, rgb(70, 160, 225))
	put(3, 0.3, 3, -3, 0.9, 2, LEAF2)
	put(2, 0.3, 2, 3, 0.9, -2, LEAF2)
	put(1, 1, 1, -3, 1.2, 2, rgb(255, 150, 190))
end
local DIRT, DIRT2, STONE = rgb(134, 96, 62), rgb(116, 82, 54), rgb(134, 138, 142)
local function smallTree(put: Put, x: number, y: number, z: number, size: number)
	put(1.4, 3 * size, 1.4, x, y, z, BARK)
	put(6 * size, 3 * size, 6 * size, x, y + 2.6 * size, z, LEAF)
	put(4 * size, 2 * size, 4 * size, x, y + 5.6 * size, z, LEAF2)
end
local function cottage(put: Put, y: number)
	put(8, 5, 7, 0, y, 0, rgb(226, 206, 168))
	put(9.6, 1.4, 8.6, 0, y + 5, 0, rgb(188, 74, 58))
	put(7, 1.4, 8.6, 0, y + 6.4, 0, rgb(204, 88, 66))
	put(4, 1.4, 8.6, 0, y + 7.8, 0, rgb(188, 74, 58))
	put(1.4, 3, 1.4, -2.4, y + 8, 2, STONE)
	put(0.4, 3.4, 2, 4.1, y, 1.4, BARK)
	put(0.4, 1.8, 1.8, 4.1, y + 2, -1.8, rgb(255, 226, 130), "neon")
	put(1, 0.8, 2.4, 4.4, y + 1.1, -1.8, rgb(255, 120, 150))
end
local function hill(put: Put, rng: Random, k: number)
	local h = terraces(put, rng, k, { body = { DIRT, DIRT2, DIRT, STONE }, top = { LEAF, LEAF2 }, rise = { 2, 7, 13 }, rough = 3, cap = 1.4, seed = 1.5 })
	if k == 2 or k == 7 then
		falls(put, h, rgb(80, 170, 235), WHITE)
	elseif k == 4 then
		cottage(put, h[1])
	elseif k == 9 then
		cave(put, -6, h[1], STONE, rgb(255, 190, 80))
	else
		smallTree(put, rng:NextNumber(-3, 2), h[1], rng:NextNumber(-1, 1), 0.8)
		for _ = 1, 3 do -- flowers along the front
			local z = rng:NextNumber(-4, 4)
			put(0.4, 1.2, 0.4, 5.4, h[1], z, LEAF)
			put(1, 0.8, 1, 5.4, h[1] + 1.2, z, pick(rng, { rgb(255, 110, 150), rgb(255, 215, 80), WHITE }))
		end
	end
	if k % 2 == 1 and k ~= 7 then
		smallTree(put, -13, h[2], 1, 1.1)
		put(0.4, 3.4, 1, -5.6, h[2] - 3.6, -2, LEAF) -- vines
		put(0.4, 2.2, 0.8, -5.6, h[2] - 2.4, -3.4, LEAF2)
	end
	if k % 3 == 0 then
		smallTree(put, -26, h[3], 0, 1.7)
	end
end

---------------------------------------------------------------- 2. Sandy Sectors
local SAND, SAND2, CACTUS = rgb(222, 178, 112), rgb(196, 146, 86), rgb(62, 140, 78)
local function pyramid(put: Put)
	for i = 0, 3 do
		put(16 - i * 4, 3.2, 16 - i * 4, 0, i * 3.2, 0, if i % 2 == 0 then SAND else SAND2)
	end
	put(2.4, 2.4, 2.4, 0, 12.8, 0, rgb(255, 205, 70), "neon")
	put(4, 4, 0.6, 0, 0, -8.1, rgb(80, 52, 36))
end
local function cactus(put: Put, rng: Random)
	local h = rng:NextInteger(9, 13)
	put(3, h, 3, 0, 0, 0, CACTUS)
	put(3, 2, 2, 3, h * 0.35, 0, CACTUS)
	put(2, 5, 2, 5, h * 0.35, 0, CACTUS)
	put(3, 2, 2, -3, h * 0.5, 0, CACTUS)
	put(2, 4, 2, -5, h * 0.5, 0, CACTUS)
	put(2, 1.2, 2, 0, h, 0, rgb(255, 105, 160))
end
local function palm(put: Put)
	for i = 0, 5 do
		put(2, 2.6, 2, i * i * 0.13, i * 2.5, 0, if i % 2 == 0 then BARK else rgb(140, 98, 60))
	end
	for side = -1, 1, 2 do
		put(6, 1, 3, 3.2 + side * 4, 15, 0, LEAF2)
		put(3, 1, 3, 3.2 + side * 8, 14, 0, LEAF)
		put(3, 1, 6, 3.2, 15, side * 4, LEAF2)
		put(3, 1, 3, 3.2, 14, side * 8, LEAF)
		put(1.5, 1.5, 1.5, 3.2 + side * 1.5, 13.4, 1, rgb(90, 58, 36))
	end
end
local function ruins(put: Put, rng: Random)
	for i, x in { -6, 0, 6 } do
		local h = pick(rng, { 4, 8, 11 })
		put(4.4, 1.2, 4.4, x, 0, 0, SAND2)
		put(3, h, 3, x, 1.2, 0, SAND)
		if h > 4 then
			put(4.4, 1.2, 4.4, x, 1.2 + h, 0, SAND2)
		end
		put(1.5, 1.5, 1.5, x + 2, 0, 3 + i, SAND2)
	end
end
local function ribs(put: Put)
	local bone = rgb(240, 230, 205)
	for i = 0, 3 do
		local z, h = i * 4 - 6, 8 - i
		put(1.2, h, 1.2, -4, 0, z, bone)
		put(1.2, h, 1.2, 4, 0, z, bone)
		put(9.2, 1.2, 1.2, 0, h, z, bone)
	end
	put(1.6, 1.6, 15, 0, 8, 0, bone)
end
local RED, ORANGE, CREAM = rgb(178, 98, 64), rgb(214, 142, 86), rgb(232, 190, 130)
local function mesa(put: Put, rng: Random, k: number)
	local h = terraces(put, rng, k, { body = { ORANGE, RED }, top = { CREAM, SAND }, rise = { 2, 9, 17 }, rough = 3.4, cap = 1.2, seed = 8.1 })
	for row = 2, 3 do -- bands of coloured rock
		local x, low = ROW_X[row] + 7, h[row - 1]
		put(1, 1.2, 10, x, low + 1.4, 0, CREAM)
		put(0.8, 1, 10, x, low + 4.4, 0, if k % 2 == 0 then RED else SAND2)
	end
	if k == 1 or k == 6 then -- village cut into the cliff
		for i, at in { { 0, -2.6 }, { 0, 2.4 }, { 4, 0 } } do
			put(1.2, 3, 2, -5.6, h[1] + at[1], at[2], rgb(60, 36, 28))
			put(1.8, 0.7, 3.2, -5.2, h[1] + at[1] + 3, at[2], CREAM)
			if i == 3 then
				put(0.5, 4, 0.4, -4.8, h[1], at[2] + 0.8, BARK)
				put(0.5, 4, 0.4, -4.8, h[1], at[2] - 0.8, BARK)
			end
		end
	elseif k == 3 or k == 8 then -- stone arch
		put(4, 11, 3, 0, h[1], -3.4, ORANGE)
		put(4, 9, 3, 0, h[1], 3.6, RED)
		put(4.6, 3, 10, 0, h[1] + 10, 0, ORANGE)
		put(3.4, 1.4, 6, 0, h[1] + 13, 0, CREAM)
	elseif k == 5 then -- obelisk
		put(6, 1.4, 6, 0, h[1], 0, SAND2)
		put(3, 13, 3, 0, h[1] + 1.4, 0, CREAM)
		put(2, 2, 2, 0, h[1] + 14.4, 0, rgb(255, 205, 70), "neon")
		for i = 0, 2 do
			put(0.4, 1, 1.4, 1.6, h[1] + 4 + i * 3, 0, rgb(70, 170, 190))
		end
	else
		put(1.6, 6, 1.6, 1, h[1], 1, CACTUS)
		put(1.4, 1.2, 3, 1, h[1] + 2, 2.4, CACTUS)
		put(1.4, 2.6, 1.4, 1, h[1] + 2, 4, CACTUS)
		put(1.2, 0.7, 1.2, 1, h[1] + 6, 1, rgb(255, 105, 160))
		put(3, 1.6, 2.4, 2, h[1], -3, RED)
	end
	if k % 3 == 0 then -- balanced rocks
		put(4, 3, 4, -26, h[3], 0, RED)
		put(2.4, 2, 2.4, -26, h[3] + 3, 0.6, ORANGE)
		put(6, 2.6, 6, -26, h[3] + 5, 0, CREAM)
	elseif k % 3 == 1 then
		put(2, 7, 2, -13, h[2], 0, CACTUS)
		put(1.6, 1.4, 5, -13, h[2] + 3, 0, CACTUS)
		put(1.6, 3, 1.6, -13, h[2] + 3, 2.6, CACTUS)
	end
end

---------------------------------------------------------------- 3. Frozen Cache
local ICE, ICE2, SNOW = rgb(120, 200, 245), rgb(80, 150, 230), rgb(222, 234, 250)
local function snowPine(put: Put)
	put(2, 3, 2, 0, 0, 0, rgb(86, 66, 62))
	for i = 0, 3 do
		local w = 11 - i * 2.6
		put(w, 2.2, w, 0, 2.5 + i * 3.4, 0, rgb(44, 104, 112))
		put(w - 0.6, 1.2, w - 0.6, 0, 4.7 + i * 3.4, 0, SNOW)
	end
end
local function iceSpikes(put: Put, rng: Random)
	put(12, 1, 10, 0, 0, 0, SNOW)
	for i = 1, 5 do
		local h = rng:NextNumber(5, 16)
		local w = 1.6 + h * 0.14
		local p = put(w, h, w, rng:NextNumber(-4.5, 4.5), 0, rng:NextNumber(-3.5, 3.5), if i % 2 == 0 then ICE else ICE2, "glass")
		p.CFrame *= CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 1), rng:NextNumber(-0.25, 0.25))
	end
end
local function snowman(put: Put)
	put(7, 5, 7, 0, 0, 0, SNOW)
	put(5, 4, 5, 0, 5, 0, WHITE)
	put(4, 3.5, 4, 0, 9, 0, SNOW)
	put(0.7, 0.7, 0.4, -0.9, 11, -2.1, BLACK)
	put(0.7, 0.7, 0.4, 0.9, 11, -2.1, BLACK)
	put(0.7, 0.7, 2, 0, 10.1, -2.8, rgb(255, 140, 50))
	put(5.4, 1.2, 5.4, 0, 8.6, 0, rgb(220, 60, 80))
	put(5.4, 0.7, 5.4, 0, 12.5, 0, BLACK)
	put(3.4, 3, 3.4, 0, 13.2, 0, BLACK)
end
local function igloo(put: Put)
	for i = 0, 2 do
		put(14 - i * 3.6, 3, 14 - i * 3.6, 0, i * 3, 0, if i % 2 == 0 then SNOW else rgb(186, 212, 240))
	end
	put(6, 5, 4, 0, 0, -8, SNOW)
	put(3.4, 3.6, 0.4, 0, 0, -10.1, rgb(40, 66, 110))
end
local CLIFF, CLIFF2 = rgb(120, 158, 210), rgb(98, 134, 190)
local function penguin(put: Put, x: number, y: number, z: number)
	put(1.6, 2.6, 1.8, x, y, z, rgb(40, 48, 74))
	put(0.3, 1.8, 1.2, x + 0.9, y + 0.2, z, WHITE)
	put(0.8, 0.4, 0.6, x + 1.1, y + 1.9, z, rgb(255, 165, 60))
end
local function icePeak(put: Put, rng: Random, k: number)
	local h = terraces(put, rng, k, { body = { CLIFF, CLIFF2, rgb(140, 178, 226) }, top = { SNOW, WHITE }, rise = { 2, 9, 18 }, rough = 4, cap = 1.6, seed = 14.3 })
	for row = 2, 3 do -- icicles under each ledge
		for i = 0, 3 do
			local long = rng:NextNumber(1.2, 4)
			put(0.7, long, 0.7, ROW_X[row] + 7.3, h[row] - 1.6 - long, i * 2.5 - 3.8, ICE, "glass")
		end
	end
	if k == 3 or k == 8 then
		falls(put, h, rgb(150, 215, 250), WHITE, "glass")
	elseif k == 5 then
		cave(put, -6, h[1], WHITE, rgb(90, 220, 255))
	elseif k % 3 == 1 then
		penguin(put, 3, h[1], -2.6)
		penguin(put, 1, h[1], 0.4)
		penguin(put, 4, h[1], 2.8)
	else
		for i = 0, 2 do
			local p = put(1.8, 4 + i * 2, 1.8, i * 1.6 - 1, h[1], i * 2.6 - 2.6, if i == 1 then ICE2 else ICE, "glass")
			p.CFrame *= CFrame.Angles(rng:NextNumber(-0.2, 0.2), 0.5, rng:NextNumber(-0.25, 0.25))
		end
	end
	if k % 2 == 0 and k ~= 8 then
		for i = 0, 2 do -- pine
			put(7 - i * 2, 2, 7 - i * 2, -13, h[2] + 1.4 + i * 3, 0, rgb(44, 104, 112))
			put(6.4 - i * 2, 1, 6.4 - i * 2, -13, h[2] + 3.4 + i * 3, 0, SNOW)
		end
		put(1.4, 1.6, 1.4, -13, h[2], 0, BARK)
	end
	put(9, 6, 8, -27, h[3], 0, CLIFF) -- summit
	put(5, 4 + k % 3 * 2, 5, -27, h[3] + 6, if k % 2 == 0 then 1 else -1, SNOW)
end

---------------------------------------------------------------- 4. Lava Kernel
local ROCK, ROCK2, LAVA, EMBER = rgb(64, 42, 48), rgb(44, 30, 38), rgb(255, 96, 24), rgb(255, 176, 40)
local function volcano(put: Put)
	for i = 0, 3 do
		put(16 - i * 3.4, 3.4, 16 - i * 3.4, 0, i * 3.4, 0, if i % 2 == 0 then ROCK else ROCK2)
		put(1.6, 3.5, 0.5, i * 0.5 - 1, i * 3.4, -(8.1 - i * 1.7), LAVA, "neon")
	end
	put(3.6, 0.6, 3.6, 0, 13.4, 0, EMBER, "neon")
end
local function basalt(put: Put, rng: Random)
	for x = -1, 1 do
		for z = -1, 1 do
			local h = rng:NextInteger(2, 11)
			put(3.8, h, 3.8, x * 4, 0, z * 4, if (x + z) % 2 == 0 then ROCK else ROCK2)
		end
	end
	put(11, 0.8, 11, 0, 0, 0, LAVA, "neon")
end
local function lavaPool(put: Put, rng: Random)
	put(15, 1, 14, 0, 0, 0, ROCK2)
	put(12, 1.1, 11, 0, 0, 0, LAVA, "neon")
	put(5, 1.2, 4, -2, 0, 1, EMBER, "neon")
	for _ = 1, 3 do -- embers
		bob(put(0.9, 0.9, 0.9, rng:NextNumber(-5, 5), rng:NextNumber(4, 10), rng:NextNumber(-4, 4), EMBER, "neon"), 2.5, rng:NextNumber(0, 6))
	end
end
local function burntTree(put: Put)
	put(2.4, 11, 2.4, 0, 0, 0, BLACK)
	put(5, 1.5, 1.5, 3, 7, 0, BLACK)
	put(1.5, 4, 1.5, 5, 7, 0, BLACK)
	put(4, 1.5, 1.5, -2.5, 9, 0, BLACK)
	put(1.5, 3.5, 1.5, -4.5, 9, 0, BLACK)
	put(1.2, 1.2, 1.2, 5, 11, 0, LAVA, "neon")
	put(1.2, 1.2, 1.2, -4.5, 12.5, 0, EMBER, "neon")
	put(1, 3, 0.4, 0, 2, -1.3, LAVA, "neon")
end
local function lavaPeak(put: Put, rng: Random, k: number)
	local h = terraces(put, rng, k, { body = { ROCK, ROCK2, rgb(78, 50, 52) }, top = { ROCK2, rgb(88, 58, 58) }, rise = { 2, 8, 15 }, rough = 4, cap = 1, seed = 21.7 })
	for row = 2, 3 do -- glowing cracks, bent like lightning
		local x, low, z = ROW_X[row] + 7.3, h[row - 1], rng:NextNumber(-3, 1)
		put(0.5, 2.4, 0.7, x, low + 0.6, z, LAVA, "neon")
		put(0.5, 0.7, 2.2, x, low + 2.6, z + 0.8, LAVA, "neon")
		put(0.5, 2.4, 0.7, x, low + 2.6, z + 1.8, EMBER, "neon")
	end
	if k == 2 or k == 7 then
		falls(put, h, LAVA, EMBER, "neon")
	elseif k == 5 then
		cave(put, -6, h[1], rgb(88, 58, 58), LAVA)
	else
		for i = 0, 4 do -- basalt pillars
			local tall = rng:NextNumber(2, 7)
			local x, z = 3 - i % 2 * 3, i * 2.1 - 4.2
			put(2, tall, 2, x, h[1], z, if i % 2 == 0 then ROCK2 else ROCK)
			if i % 3 == 0 then
				put(1.4, 0.4, 1.4, x, h[1] + tall, z, EMBER, "neon")
			end
		end
	end
	if k == 4 then -- a big smoking crater
		for i = 0, 4 do
			put(26 - i * 4.4, 5, 26 - i * 4.4, -31, h[3] + i * 5 - 3, 0, if i % 2 == 0 then ROCK else ROCK2)
			put(0.8, 5.2, 2.4, -17.6 - i * 2.2, h[3] + i * 5 - 3, i % 2 * 1.4, LAVA, "neon")
		end
		put(6, 1, 6, -31, h[3] + 22, 0, EMBER, "neon")
		for i = 0, 3 do
			bob(put(4 + i * 1.6, 3, 4 + i * 1.6, -31 - i * 1.5, h[3] + 27 + i * 5, i % 2 * 3, rgb(84, 72, 80)), 1.4, i)
		end
	elseif k % 3 == 0 then -- burnt tree
		put(1.4, 7, 1.4, -13, h[2], 0, BLACK)
		put(1, 1, 4, -13, h[2] + 4.4, 1.6, BLACK)
		put(1, 2.4, 1, -13, h[2] + 4.4, 3.4, BLACK)
		put(0.9, 0.9, 0.9, -13, h[2] + 6.8, 3.4, LAVA, "neon")
	elseif k % 3 == 1 then -- obsidian spikes
		for i = 0, 2 do
			local p = put(2.4, 9 + i * 3, 2.4, -26, h[3] - 1, i * 3 - 3, rgb(34, 24, 40))
			p.CFrame *= CFrame.Angles((i - 1) * 0.22, 0.6, 0)
		end
	end
end

---------------------------------------------------------------- 5. Neon Arcade
local NAVY, CYAN, MAGENTA, GOLD = rgb(34, 28, 74), rgb(60, 225, 255), rgb(255, 70, 200), rgb(255, 210, 60)
local function cabinet(put: Put, rng: Random)
	local color = pick(rng, { CYAN, MAGENTA, GOLD })
	put(8, 5, 8, 0, 0, 0, NAVY)
	put(8, 9, 5, 0, 5, 1.5, NAVY)
	put(8.4, 2.6, 7, 0, 14, 0.6, color, "neon")
	put(6.4, 5.4, 0.4, 0, 7.6, -1.2, BLACK)
	for i = 0, 2 do -- a little bar chart on the screen
		put(1.2, 1.5 + i, 0.3, i * 1.8 - 1.8, 8.4, -1.5, ({ CYAN, GOLD, MAGENTA })[i + 1], "neon")
	end
	put(0.6, 1.6, 0.6, -2, 5, -2.6, WHITE)
	put(1.2, 1.2, 1.2, -2, 6.4, -2.6, rgb(255, 60, 80), "neon")
	put(1.1, 0.5, 1.1, 1, 5, -2.6, GOLD, "neon")
	put(1.1, 0.5, 1.1, 2.8, 5, -2.6, CYAN, "neon")
end
local function joystick(put: Put)
	put(12, 3, 12, 0, 0, 0, NAVY)
	put(12.4, 0.6, 12.4, 0, 2.4, 0, MAGENTA, "neon")
	put(1.8, 8, 1.8, 0, 3, 0, rgb(170, 175, 200))
	put(4.6, 4.6, 4.6, 0, 11, 0, rgb(255, 60, 90), "neon")
end
local function heart(put: Put, rng: Random)
	put(9, 1.5, 5, 0, 0, 0, NAVY)
	local phase = rng:NextNumber(0, 6)
	for _, p in picture(put, { ".hh.hh.", "hwhhhhh", "hhhhhhh", ".hhhhh.", "..hhh..", "...h..." }, { h = rgb(255, 60, 110), w = WHITE }, 1.7, 5, "neon") do
		bob(p, 1, phase)
	end
end
local function coins(put: Put, rng: Random)
	for i, x in { -4.5, 0, 4.5 } do
		for y = 0, rng:NextInteger(1, 4) do
			put(4, 1.2, 4, x, y * 1.4, i % 2 * 2, if y % 2 == 0 then GOLD else rgb(225, 160, 40))
		end
	end
	local phase = rng:NextNumber(0, 6)
	bob(put(4, 4, 1.2, 0, 10, 0, GOLD, "neon"), 1.2, phase)
	bob(put(1.2, 2.4, 1.6, 0, 10.8, 0, rgb(225, 150, 30)), 1.2, phase)
end
local SIGNS = {
	{ "...c...", "..cc...", ".cccccc", "ccccccc", ".cccccc", "..cc...", "...c..." }, -- arrow
	{ "...c...", "..ccc..", "ccccccc", ".ccccc.", ".ccccc.", "cc...cc" }, -- star
	{ "..cccc", "..c..c", "..c..c", "..c..c", "ccc.cc", "ccc.cc" }, -- note
	{ ".ccccccc.", "cc.ccc.cc", "c...cc.cc", "cc.cccc.c", "ccccccccc", "cc.....cc" }, -- gamepad
}
local function tower(put: Put, rng: Random, x: number, wide: number, h: number, body: Color3, color: Color3)
	put(11, h, wide, x, 0, 0, body)
	put(11.6, 0.7, wide + 0.6, x, h, 0, color, "neon")
	put(12, 1.2, wide + 0.8, x, h * 0.55, 0, body:Lerp(WHITE, 0.12))
	for side = -1, 1, 2 do -- corner ribs
		put(0.8, h, 0.8, x + 5.5, 0, side * (wide / 2 - 0.4), body:Lerp(WHITE, 0.18))
	end
	local y = 11
	while y < h - 3 do -- windows, some of them dark
		for i = -1, 1 do
			local lit = rng:NextNumber() < 0.65
			put(0.4, 1.8, 1.5, x + 5.6, y, i * 2.4, if lit then (if rng:NextNumber() < 0.75 then color else rgb(255, 236, 170)) else rgb(16, 13, 34), if lit then "neon" else nil)
		end
		y += 4.6
	end
end
local function skyscraper(put: Put, rng: Random, k: number)
	local colors = { CYAN, MAGENTA, GOLD, rgb(150, 115, 255) }
	local color, other = colors[k % 4 + 1], colors[(k + 1) % 4 + 1]
	-- Shop on the street
	local low = 13 + k * 7 % 3 * 5
	put(14, 0.6, 10, 0, 0, 0, rgb(66, 58, 104))
	tower(put, rng, -2, 9, low, if k % 2 == 0 then rgb(52, 40, 104) else rgb(40, 34, 88), color)
	put(0.4, 4, 5, 3.7, 1, -1.4, other:Lerp(BLACK, 0.45), "neon") -- shop window
	put(0.4, 4.4, 2, 3.7, 0.6, 3, rgb(18, 14, 36))
	for i = 0, 3 do -- striped awning
		put(2.6, 0.8, 2.25, 4.8, 5.6, i * 2.25 - 3.4, if i % 2 == 0 then color else WHITE)
	end
	if k % 2 == 0 then -- sign on the wall
		put(0.6, 7.6, 9, 3.6, low + 1, 0, rgb(16, 13, 34))
		picture(facing(put, 4.2, low + 1.6, 0), SIGNS[k // 2 % #SIGNS + 1], { c = other }, 0.95, 0, "neon")
	else -- street lamp and rooftop tank
		put(0.6, 9, 0.6, 6, 0.6, -4, rgb(90, 86, 130))
		put(2.4, 0.8, 1, 5.2, 9.4, -4, GOLD, "neon")
		put(4, 3.4, 4, -3, low + 2, 0, rgb(112, 80, 90))
		put(0.6, 1.6, 4, -3, low + 0.6, 0, rgb(80, 60, 80))
		put(4.6, 0.8, 4.6, -3, low + 5.4, 0, rgb(80, 60, 80))
	end
	-- Tall one behind
	local h = 32 + k * 11 % 4 * 8
	tower(put, rng, -17, 9.4, h, if k % 2 == 0 then NAVY else rgb(26, 20, 56), other)
	if k % 3 == 0 then
		put(7, 6, 6, -17, h, 0, NAVY)
		put(0.8, 10, 0.8, -17, h + 6, 0, rgb(120, 116, 160))
		blink(put(1.6, 1.6, 1.6, -17, h + 16, 0, rgb(255, 60, 80), "neon"), k)
	elseif k % 3 == 1 then
		put(8, 2, 7, -17, h + 0.6, 0, NAVY)
		put(6, 2, 5, -17, h + 2.6, 0, NAVY)
		put(4, 3, 3, -17, h + 4.6, 0, color, "neon")
	end
end
local function arcadeGrid(put: Put) -- glowing lines across the whole floor
	for i = 1, Config.ZONE_LENGTH // 20 - 1 do
		put(Layout.PLOTS * Layout.PLOT_WIDTH, 0.25, 0.6, 0, 0, i * 20 - Config.ZONE_LENGTH / 2, if i % 2 == 0 then CYAN else MAGENTA, "neon")
	end
	for i = 1, Layout.PLOTS - 1 do -- both edges of every strip
		for side = -1, 1, 2 do
			put(0.6, 0.3, Config.ZONE_LENGTH - 4, (i - Layout.PLOTS / 2) * Layout.PLOT_WIDTH + side * 10.6, 0, 1, rgb(140, 90, 255), "neon")
		end
	end
end

---------------------------------------------------------------- 6. Glitch Swamp
local MUD, MOSS, SLIME = rgb(62, 50, 44), rgb(74, 110, 52), rgb(120, 235, 70)
local function toadstool(put: Put, rng: Random)
	local h = rng:NextInteger(6, 10)
	local cap = pick(rng, { rgb(150, 70, 190), rgb(60, 130, 120), rgb(180, 60, 110) })
	put(3.4, h, 3.4, 0, 0, 0, rgb(205, 200, 170))
	put(14, 3, 14, 0, h, 0, cap)
	put(9, 2.4, 9, 0, h + 3, 0, cap)
	put(2.4, 0.5, 2.4, -4.4, h + 3, -4.6, SLIME, "neon")
	put(2, 0.5, 2, 5.2, h + 3, 3, SLIME, "neon")
	put(2.6, 0.5, 2.6, 0.6, h + 5.4, 0, SLIME, "neon")
	put(1.6, 1.6, 0.4, 3, h + 0.8, -7.1, SLIME, "neon")
end
local function swampTree(put: Put, rng: Random)
	put(5, 3, 5, 0, 0, 0, MUD)
	put(3, 11, 3, 0, 2, 0, MUD)
	put(14, 3, 9, 1, 12, 0, MOSS)
	put(8, 2.4, 6, -1, 15, 0, rgb(56, 88, 48))
	for i = 0, 4 do -- hanging moss
		local h = rng:NextNumber(3, 7)
		put(1, h, 1, i * 3 - 5, 12 - h, if i % 2 == 0 then 4 else -4, rgb(98, 140, 66))
	end
end
local function ooze(put: Put, rng: Random)
	put(15, 0.7, 14, 0, 0, 0, MUD)
	put(12, 0.8, 11, 0, 0, 0, rgb(74, 170, 60), "neon")
	for i = 1, 3 do
		bob(put(i * 0.7, i * 0.7, i * 0.7, rng:NextNumber(-4, 4), 1.5, rng:NextNumber(-4, 4), SLIME, "neon"), 1.5, i * 2)
	end
	for i = 0, 3 do -- reeds
		put(0.6, 5 + i, 0.6, 6, 0.7, i * 1.6 - 3, MOSS)
		put(1.1, 2, 1.1, 6, 5.7 + i, i * 1.6 - 3, rgb(120, 78, 46))
	end
end
local function glitch(put: Put, rng: Random) -- a tower whose colours have come apart
	for i = 0, 3 do
		local x, phase = rng:NextNumber(-2.4, 2.4), i * 1.3
		bob(put(6, 3, 6, x, 1 + i * 3.6, 0, BLACK), 0.7, phase)
		bob(put(6, 0.9, 6.2, x + 1.1, 2 + i * 3.6, 0, CYAN, "neon"), 0.7, phase)
		bob(put(6, 0.7, 6.2, x - 1.1, 3.1 + i * 3.6, 0, MAGENTA, "neon"), 0.7, phase)
	end
end
local function mangrove(put: Put, rng: Random, k: number)
	local h = terraces(put, rng, k, { body = { MUD, rgb(50, 42, 40), rgb(56, 66, 44) }, top = { MOSS, rgb(58, 90, 48) }, rise = { 1, 4, 8 }, rough = 2.4, cap = 1, seed = 30.9 })
	-- Big tree standing on arched roots
	local tall = 17 + k * 5 % 4 * 3
	local z = rng:NextNumber(-1, 1)
	put(3.6, tall, 3.6, -13, h[2] + 3, z, MUD)
	for side = -1, 1, 2 do
		put(1.4, 5, 1.4, -13 + side * 3.6, h[2], z, MUD)
		put(1.4, 5, 1.4, -13, h[2], z + side * 3.6, MUD)
		put(8.6, 1.4, 1.4, -13, h[2] + 4.4, z, MUD)
	end
	put(2, 1, 1.8, -10.4, h[2] + 9, z, rgb(190, 90, 200)) -- shelf mushrooms
	put(1.6, 0.8, 1.4, -10.6, h[2] + 12, z + 0.8, SLIME, "neon")
	local leaf = if k % 2 == 0 then MOSS else rgb(52, 84, 46)
	put(13, 3, 11, -13, h[2] + tall, z, leaf)
	put(9, 3, 8, -11, h[2] + tall + 3, z + 1, rgb(88, 126, 58))
	put(8, 2.4, 7, -18, h[2] + tall - 2.4, z - 1, rgb(48, 78, 44))
	for i = 0, 4 do -- hanging vines
		local long = rng:NextNumber(3, 9)
		put(0.5, long, 0.5, -7.2, h[2] + tall - long, i * 2.3 - 4.6, if i % 2 == 0 then rgb(98, 140, 66) else MOSS)
	end
	if k == 4 then -- hut on stilts
		for x = -1, 1, 2 do
			for side = -1, 1, 2 do
				put(0.8, 6, 0.8, 1 + x * 3, h[1], side * 3, BARK)
			end
		end
		put(8, 0.8, 8.4, 1, h[1] + 6, 0, rgb(120, 86, 56))
		put(6, 5, 6.4, 0.4, h[1] + 6.8, 0, rgb(98, 70, 48))
		put(8, 1.4, 8.4, 0.4, h[1] + 11.8, 0, rgb(130, 122, 60))
		put(5, 1.4, 5.4, 0.4, h[1] + 13.2, 0, rgb(150, 140, 72))
		put(0.4, 1.8, 1.8, 3.6, h[1] + 8.6, 1.4, rgb(255, 214, 110), "neon")
		put(0.4, 3.6, 1.8, 3.6, h[1] + 6.8, -1.6, rgb(40, 28, 24))
	elseif k == 1 or k == 7 then
		falls(put, h, rgb(96, 200, 66), SLIME, "neon")
	elseif k % 3 == 2 then -- a chunk of world that failed to load
		local phase = k
		bob(put(6, 4, 6, 0, h[1] + 5, 0, BLACK), 0.8, phase)
		bob(put(6.2, 0.7, 6.4, 0.8, h[1] + 6, 0.6, CYAN, "neon"), 0.8, phase)
		bob(put(6.2, 0.7, 6.4, -0.4, h[1] + 7.8, -0.6, MAGENTA, "neon"), 0.8, phase)
	else -- toadstools
		for i = 0, 2 do
			local x, at = 3 - i * 2.4, i * 2.8 - 2.8
			put(0.9, 2 + i, 0.9, x, h[1], at, rgb(205, 200, 170))
			put(3, 1, 3, x, h[1] + 2 + i, at, if i == 1 then rgb(60, 140, 128) else rgb(168, 66, 128))
			put(0.8, 0.3, 0.8, x + 0.6, h[1] + 3 + i, at, SLIME, "neon")
		end
	end
	if k % 2 == 0 then -- something is watching
		local y = h[3] + rng:NextNumber(2, 5)
		put(6, 9, 9, -28, h[3], 0, rgb(26, 34, 26))
		blink(put(0.4, 1, 1.4, -24.8, y, -1.4, GOLD, "neon"), k * 0.7)
		blink(put(0.4, 1, 1.4, -24.8, y, 1.4, GOLD, "neon"), k * 0.7)
	end
	put(12, 7, 10, -28, h[3] + 8 + k % 3 * 3, 0, rgb(44, 72, 42))
end

---------------------------------------------------------------- 7. Cloud Server
local CLOUD, CLOUD2, SKY, STEEL = rgb(232, 240, 252), rgb(204, 220, 244), rgb(90, 180, 255), rgb(176, 190, 214)
local function cloud(put: Put, rng: Random)
	local phase, y = rng:NextNumber(0, 6), rng:NextNumber(3, 9)
	for _, b in { { 14, 3.5, 8, 0, 0 }, { 8, 3, 6, -1.5, 3 }, { 5, 2.2, 5, 3.6, 3 }, { 9, 2, 10, 0.5, 0.4 } } do
		bob(put(b[1], b[2], b[3], b[4], y + b[5], 0, if b[2] > 2.5 then CLOUD else CLOUD2), 1, phase)
	end
end
local function serverRack(put: Put, rng: Random)
	put(10, 1.2, 9, 0, 0, 0, STEEL)
	put(8, 16, 7, 0, 1.2, 0, rgb(120, 140, 180))
	put(8.4, 1, 7.4, 0, 17.2, 0, SKY, "neon")
	for i = 0, 4 do
		put(7, 2.2, 0.4, 0, 2 + i * 3, -3.6, rgb(48, 60, 92))
		blink(put(0.9, 0.9, 0.4, -2.5, 2.7 + i * 3, -3.8, rgb(90, 255, 140), "neon"), rng:NextNumber(0, 6))
		blink(put(0.9, 0.9, 0.4, -1, 2.7 + i * 3, -3.8, SKY, "neon"), rng:NextNumber(0, 6))
	end
end
local function rainbow(put: Put)
	picture(put, { "...rrrrrr...", ".rryyyyyyrr.", "ryygggggggyr", "rygbbbbbbbyr", "rygb.....byr", "rygb.....byr" }, {
		r = rgb(255, 105, 120), y = rgb(255, 215, 100), g = rgb(110, 225, 140), b = rgb(110, 170, 255),
	}, 1.35, 1.5)
	put(6, 3, 5, -7, 0, 0, CLOUD)
	put(6, 3, 5, 7, 0, 0, CLOUD)
end
local function pillars(put: Put)
	for side = -1, 1, 2 do
		put(4.4, 1.4, 4.4, side * 5, 0, 0, GOLD)
		put(3, 11, 3, side * 5, 1.4, 0, CLOUD)
		put(4.4, 1.4, 4.4, side * 5, 12.4, 0, GOLD)
	end
	put(15, 1.8, 4, 0, 13.8, 0, CLOUD)
	put(5, 1.8, 4, 0, 15.6, 0, SKY, "neon")
end
local SHADE, BLUSH = rgb(158, 186, 232), rgb(255, 226, 238)
-- A heaped cloud: wide and blue underneath, small and warm on top, with bulges on every side.
local function puff(put: Put, rng: Random, x: number, y: number, z: number, size: number)
	local lean = rng:NextNumber(-1, 1) * size
	put(9 * size, 2 * size, 8 * size, x, y, z, SHADE)
	put(11 * size, 3 * size, 9 * size, x, y + 1.6 * size, z, CLOUD2)
	put(9 * size, 3 * size, 12 * size, x, y + 2.2 * size, z + lean, CLOUD)
	put(7 * size, 3 * size, 7 * size, x - size, y + 5 * size, z + lean, WHITE)
	put(4 * size, 2 * size, 4 * size, x - size, y + 7.8 * size, z + lean * 1.6, BLUSH)
	put(3 * size, 2 * size, 3 * size, x + 4 * size, y + 4.4 * size, z - 2.6 * size, WHITE)
end
local function cloudBank(put: Put, rng: Random, k: number)
	put(14, 5, 10, 0, -4.4, 0, CLOUD2)
	put(28, 9, 10, -20, -4, 0, SHADE)
	-- Big clouds on every other slice, staggered, so they read as separate heaps.
	if k % 2 == 0 then
		puff(put, rng, -1, 0.4, 0, rng:NextNumber(0.75, 1.05))
		puff(put, rng, -27, 5, 1, rng:NextNumber(1.5, 2))
	else
		puff(put, rng, -13, 3, 0, rng:NextNumber(1.1, 1.5))
		-- Golden lamp on the edge, with a little cloud at its foot
		put(1, 7, 1, 3, 0.6, 0, GOLD)
		put(2.4, 2.4, 2.4, 3, 7.6, 0, rgb(255, 240, 170), "neon")
		put(3, 0.7, 3, 3, 10, 0, GOLD)
		put(4, 1.6, 5, 3, 0.4, 0, WHITE)
	end
	if k == 1 or k == 6 then -- server temple
		put(12, 1.4, 10, -13, 12, 0, CLOUD)
		for side = -1, 1, 2 do
			put(1.6, 9, 1.6, -9, 13.4, side * 3.6, WHITE)
			put(2.2, 0.8, 2.2, -9, 13.4, side * 3.6, GOLD)
			put(2.2, 0.8, 2.2, -9, 21.6, side * 3.6, GOLD)
		end
		put(5, 9, 6, -15, 13.4, 0, rgb(120, 140, 180))
		for i = 0, 3 do
			blink(put(0.4, 0.8, 3.6, -12.4, 14.6 + i * 2, 0, if i % 2 == 0 then SKY else rgb(90, 255, 140), "neon"), i + k)
		end
		put(12, 1.6, 10, -13, 22.4, 0, WHITE)
		put(9, 1.4, 7, -13, 24, 0, GOLD)
	elseif k == 3 then -- hot-air balloon
		local red = rgb(255, 110, 120)
		for i, b in { { 5, 2 }, { 9, 2.4 }, { 11, 4 }, { 9, 2.4 }, { 5, 1.6 } } do
			bob(put(b[1], b[2], b[1], -8, ({ 24, 26, 28.4, 32.4, 34.8 })[i], 0, if i % 2 == 0 then WHITE else red), 1.8, 2)
		end
		bob(put(3, 2.4, 3, -8, 18, 0, rgb(160, 112, 70)), 1.8, 2)
		for side = -1, 1, 2 do
			bob(put(0.3, 3.8, 0.3, -8, 20.3, side * 1.3, rgb(110, 80, 60)), 1.8, 2)
		end
	elseif k == 8 then -- dish
		put(1.6, 9, 1.6, -13, 9, 0, STEEL)
		put(1.4, 9, 9, -12, 17, 0, WHITE)
		put(1, 6.4, 6.4, -11, 18.3, 0, CLOUD2)
		put(4, 0.6, 0.6, -9, 21.2, 0, STEEL)
		blink(put(1.2, 1.2, 1.2, -6.8, 20.9, 0, rgb(255, 90, 110), "neon"), 1)
	elseif k % 2 == 0 then -- server tower
		local tall = 18 + k * 2
		put(6, tall, 6, -26, 8, 0, STEEL)
		put(7, 1, 7, -26, 8 + tall, 0, SKY, "neon")
		for i = 0, tall // 4 - 1 do
			put(0.4, 2.4, 5, -22.9, 10 + i * 4, 0, rgb(60, 76, 116))
			blink(put(0.4, 0.8, 0.8, -22.6, 10.8 + i * 4, -1.4, rgb(90, 255, 140), "neon"), i * 1.1)
			put(0.4, 0.6, 2, -22.6, 10.9 + i * 4, 0.9, SKY, "neon")
		end
	else -- light raining from a small high cloud
		for i = 0, 4 do
			put(0.4, rng:NextNumber(3, 6), 0.4, -13 + i % 2 * 3, 20, i * 1.8 - 3.6, SKY, "neon")
		end
		puff(put, rng, -13, 25.6, 0, 0.8)
	end
end

---------------------------------------------------------------- 8. Void Buffer
local VOID, VOID2, VIOLET, STAR = rgb(30, 24, 52), rgb(44, 34, 78), rgb(160, 90, 255), rgb(200, 220, 255)
local function crystals(put: Put, rng: Random)
	put(11, 1.4, 9, 0, 0, 0, VOID2)
	for i = 1, 5 do
		local h = rng:NextNumber(5, 14)
		local w = 1.4 + h * 0.13
		local p = put(w, h, w, rng:NextNumber(-4, 4), 0, rng:NextNumber(-3, 3), if i % 2 == 0 then VIOLET else rgb(90, 110, 255), "neon")
		p.CFrame *= CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 1), rng:NextNumber(-0.3, 0.3))
	end
end
local function monolith(put: Put, rng: Random)
	put(10, 1.2, 8, 0, 0, 0, VOID2)
	put(7, 19, 3.4, 0, 1.2, 0, rgb(14, 11, 24))
	for i = 0, 5 do -- unreadable writing
		put(rng:NextInteger(1, 4), 0.8, 0.4, rng:NextNumber(-1, 1), 4 + i * 2.4, -1.8, if i % 3 == 0 then CYAN else VIOLET, "neon")
	end
end
local function island(put: Put, rng: Random)
	local phase = rng:NextNumber(0, 6)
	for i, w in { 5, 9, 13 } do
		bob(put(w, 2.4, w * 0.8, 0, 5 + i * 2.4, 0, if i == 3 then rgb(84, 62, 140) else VOID2), 1.6, phase)
	end
	bob(put(2, 5, 2, -2, 14.6, 0, VIOLET, "neon"), 1.6, phase)
	bob(put(1.4, 3, 1.4, 1, 14.6, 1, CYAN, "neon"), 1.6, phase)
	put(3, 0.4, 3, 0, 0, 0, VIOLET, "neon")
end
local function gateRing(put: Put, rng: Random)
	local phase = rng:NextNumber(0, 6)
	for _, p in picture(put, { "..vvvv..", ".v....v.", "v......v", "v......v", "v......v", "v......v", ".v....v.", "..vvvv.." }, { v = VIOLET }, 1.7, 3, "neon") do
		bob(p, 0.8, phase)
	end
	for _, p in picture(put, { ".kkkk.", "kkkkkk", "kkkkkk", "kkkkkk", "kkkkkk", ".kkkk." }, { k = rgb(10, 6, 20) }, 1.7, 4.7) do
		bob(p, 0.8, phase)
	end
end
local INDIGO = rgb(90, 110, 255)
local function shard(put: Put, rng: Random, k: number)
	local h = terraces(put, rng, k, { body = { VOID, VOID2, rgb(22, 18, 42) }, top = { VOID2, rgb(74, 54, 128) }, rise = { 2, 7, 13 }, rough = 4.5, cap = 0.8, seed = 41.2 })
	local glow = if k % 2 == 0 then VIOLET else INDIGO
	for row = 1, 3 do -- lit edges and circuit lines
		put(0.4, 0.4, 10, ROW_X[row] + 7.5, h[row] - 0.9, 0, glow, "neon")
		if row > 1 then
			put(0.4, h[row] - h[row - 1] - 1, 0.5, ROW_X[row] + 7.3, h[row - 1], rng:NextNumber(-4, 4), glow, "neon")
		end
	end
	if k == 2 or k == 7 then -- stairs to nowhere
		for i = 0, 6 do
			bob(put(3.4, 1, 4.6, 3 - i * 3, h[1] + 2 + i * 3, 0, rgb(84, 62, 140)), 0.5, i * 0.5)
			bob(put(0.4, 0.4, 4.6, 4.8 - i * 3, h[1] + 2.6 + i * 3, 0, CYAN, "neon"), 0.5, i * 0.5)
		end
	elseif k == 4 then -- broken arch with a portal
		put(3, 14, 2.4, 0, h[1], -4, rgb(66, 50, 116))
		put(3, 11, 2.4, 0, h[1], 4, rgb(66, 50, 116))
		put(3, 2.4, 7, 0, h[1] + 14, -2, rgb(66, 50, 116))
		bob(put(2.4, 2, 2.4, 0, h[1] + 15.5, 4, rgb(66, 50, 116)), 0.8, 1)
		put(0.6, 10, 5.4, 0, h[1], 0, VIOLET, "neon")
		put(0.8, 7, 3, 0, h[1] + 1.5, 0, rgb(230, 200, 255), "neon")
	elseif k == 9 then
		cave(put, -6, h[1], rgb(84, 62, 140), CYAN)
	else -- crystals
		for i = 0, 3 do
			local p = put(1.3, rng:NextNumber(3, 8), 1.3, 2 - i % 2 * 3, h[1], i * 2.4 - 3.6, if i % 2 == 0 then VIOLET else INDIGO, "neon")
			p.CFrame *= CFrame.Angles(rng:NextNumber(-0.3, 0.3), 0.5, rng:NextNumber(-0.3, 0.3))
		end
	end
	if k % 3 == 0 then -- giant eye
		local y = h[3] + 14
		for i, w in { 12, 9, 5 } do
			bob(put(1 + i * 0.4, w * 0.62, w, -22, y - w * 0.31, 0, ({ rgb(18, 13, 34), rgb(236, 226, 255), VIOLET })[i], if i == 3 then "neon" else nil), 1.4, k)
		end
		bob(put(2.8, 3.4, 1.2, -22, y - 1.7, 0, BLACK), 1.4, k)
	elseif k % 3 == 1 then -- monolith
		local tall = 16 + k * 2
		put(5, tall, 6, -24, h[3], 0, rgb(14, 11, 24))
		for i = 0, 4 do
			put(0.4, 0.8, rng:NextNumber(1.4, 4), -21.4, h[3] + 3 + i * 2.8, rng:NextNumber(-0.8, 0.8), if i % 2 == 0 then CYAN else VIOLET, "neon")
		end
	else -- drifting rubble
		for i = 0, 4 do
			local size = rng:NextNumber(1.6, 4.4)
			bob(put(size, size, size, -13 - i * 3, h[2] + 10 + i * 4, rng:NextNumber(-4, 4), if i % 2 == 0 then VOID2 else rgb(84, 62, 140)), 1.8, i * 1.3)
		end
	end
end
-- The end of the world: a giant portal hanging among pixel stars.
local function endOfWorld(put: Put, rng: Random)
	local width = Layout.PLOTS * Layout.PLOT_WIDTH + 160
	local back = Config.ZONE_LENGTH / 2 + 12
	for _ = 1, 100 do
		local s = pick(rng, { 1.2, 1.8, 2.6 })
		put(s, s, 0.6, rng:NextNumber(-width / 2, width / 2), rng:NextNumber(8, 170), back + 0.6, pick(rng, { STAR, VIOLET, CYAN }), "neon")
	end
	for i, ring in { VIOLET, rgb(110, 60, 220), rgb(60, 34, 140), rgb(8, 5, 16) } do
		local s = 112 - i * 16
		put(s, s * 0.62, 0.6, 0, 66 - s * 0.31, back + 0.4 - i * 0.5, ring, if i < 4 then "neon" else nil)
		put(s * 0.62, s, 0.6, 0, 66 - s * 0.5, back + 0.3 - i * 0.5, ring, if i < 4 then "neon" else nil)
	end
end

---------------------------------------------------------------- Themes, in the same order as Config.Zones
local THEMES: { Theme } = {
	{ props = { oak, flowers, pine, pond, oak }, edge = hill, tiles = { rgb(98, 174, 66), rgb(76, 150, 60), rgb(116, 188, 78) }, tileChance = 0.35 },
	{ props = { cactus, pyramid, palm, ruins, ribs }, edge = mesa, tiles = { rgb(226, 184, 124), rgb(206, 160, 100), rgb(236, 200, 146) }, tileChance = 0.3 },
	{ props = { snowPine, iceSpikes, snowman, igloo, iceSpikes }, edge = icePeak, tiles = { rgb(150, 200, 242), rgb(178, 214, 246), rgb(124, 180, 236) }, tileChance = 0.3, tileLook = "glass" },
	{ props = { volcano, basalt, lavaPool, burntTree }, edge = lavaPeak, tiles = { rgb(72, 38, 44), rgb(108, 50, 48), LAVA }, tileChance = 0.28 },
	{ props = { cabinet, joystick, heart, coins }, edge = skyscraper, tiles = { rgb(58, 44, 118), rgb(74, 46, 134) }, tileChance = 0.3, extra = arcadeGrid },
	{ props = { toadstool, swampTree, ooze, glitch }, edge = mangrove, tiles = { rgb(62, 92, 48), rgb(44, 62, 42), rgb(84, 150, 58) }, tileChance = 0.35 },
	{ props = { cloud, serverRack, rainbow, pillars, cloud }, edge = cloudBank, tiles = { rgb(176, 206, 242), rgb(198, 220, 246), rgb(154, 196, 244) }, tileChance = 0.3 },
	{ props = { crystals, monolith, island, gateRing }, edge = shard, tiles = { rgb(36, 28, 64), rgb(54, 38, 96), VIOLET }, tileChance = 0.25, extra = endOfWorld },
}

-- Gives back a Put that builds around one spot.
-- scale enlarges the whole prop.
local function builder(parent: Instance, spot: CFrame, scale: number?): Put
	local k = scale or 1
	return function(sx, sy, sz, x, y, z, color, look)
		sx, sy, sz, x, y, z = sx * k, sy * k, sz * k, x * k, y * k, z * k
		local p = Instance.new("Part")
		local big = math.min(sx, sz) >= 3 and sy >= 1.5
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = big
		p.CanQuery = big
		p.CastShadow = look == nil and big
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = Vector3.new(sx, sy, sz)
		p.CFrame = spot * CFrame.new(x, y + sy / 2, z)
		p.Color = color
		p.Material = if look == "neon" then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if look == "glass" then
			p.Reflectance = 0.15
			p.Transparency = 0.1
		end
		p.Parent = parent
		return p
	end
end

-- Moves small and medium parts into folders, one of each per 50-stud slice.
-- Each client hides the far ones (see Detail.luau).
local SLICE = 50
local function splitDetails(folder: Folder)
	local slices: { [string]: Folder } = {}
	for _, p in folder:GetChildren() do
		local size = (p :: Part).Size
		local longest = math.max(size.X, size.Y, size.Z)
		local shortest = math.min(size.X, size.Y, size.Z)
		local face = longest * (size.X + size.Y + size.Z - longest - shortest) -- area of the largest side
		local kind: string? = nil
		if p:GetAttribute("Small") ~= nil then
			kind = if p:GetAttribute("Small") then "Small" else nil
		elseif longest < 8 then
			kind = if face < 7 then "Small" elseif face < 50 then "Medium" else nil
		end
		if kind then
			local n = (p :: Part).Position.Z // SLICE
			local slice = slices[kind .. n]
			if not slice then
				slice = Instance.new("Folder")
				slice.Name = kind
				slice:SetAttribute("Z", (n + 0.5) * SLICE)
				CollectionService:AddTag(slice, "SceneryDetail")
				slices[kind .. n] = slice
			end
			p.Parent = slice
		end
	end
	for _, slice in slices do
		slice.Parent = folder
	end
end

---------------------------------------------------------------- Height: canyons and ridges between the lanes, far mountains
-- The lanes stay flat, because Bits land and creatures stand there.
type Relief = {
	body: { Color3 }, top: { Color3 }, -- rock and what covers it
	liquid: Color3, foam: Color3, look: string?, -- what runs through the canyons
	bridge: Color3, haze: Color3, -- the far mountains fade into haze
}
local RELIEF: { Relief } = {
	{ body = { DIRT, DIRT2 }, top = { LEAF, LEAF2 }, liquid = rgb(70, 160, 225), foam = WHITE, bridge = rgb(160, 112, 66), haze = rgb(150, 195, 210) },
	{ body = { ORANGE, RED }, top = { CREAM, SAND }, liquid = rgb(60, 175, 185), foam = CREAM, bridge = BARK, haze = rgb(236, 205, 165) },
	{ body = { CLIFF, CLIFF2 }, top = { SNOW, WHITE }, liquid = rgb(70, 140, 225), foam = WHITE, look = "glass", bridge = rgb(170, 215, 250), haze = rgb(200, 222, 248) },
	{ body = { ROCK, ROCK2 }, top = { rgb(88, 58, 58), ROCK2 }, liquid = LAVA, foam = EMBER, look = "neon", bridge = rgb(100, 72, 74), haze = rgb(96, 52, 50) },
	{ body = { NAVY, rgb(52, 40, 104) }, top = { rgb(74, 46, 134), rgb(58, 44, 118) }, liquid = rgb(30, 120, 170), foam = MAGENTA, look = "neon", bridge = MAGENTA, haze = rgb(60, 40, 120) },
	{ body = { MUD, rgb(56, 66, 44) }, top = { MOSS, rgb(58, 90, 48) }, liquid = rgb(74, 170, 60), foam = SLIME, look = "neon", bridge = rgb(98, 70, 48), haze = rgb(62, 84, 66) },
	{ body = { SHADE, CLOUD2 }, top = { WHITE, CLOUD }, liquid = rgb(84, 150, 230), foam = BLUSH, bridge = GOLD, haze = rgb(205, 222, 248) },
	{ body = { VOID, VOID2 }, top = { rgb(74, 54, 128), VOID2 }, liquid = rgb(78, 40, 160), foam = VIOLET, look = "neon", bridge = INDIGO, haze = rgb(40, 28, 74) },
}
local STRIP = 20 -- studs; width of the strip between two lanes
local DEEP = 14 -- studs from the ground down to the canyon floor
local MARGIN = 10 -- level ground at both ends of a zone

-- Where along a strip its canyon and its ridge are. Neighbours are swapped, so every view has both.
local function spans(zone: number, lane: number): (number, number, number, number)
	local middle = Config.ZONE_LENGTH / 2
	if (zone + lane) % 2 == 0 then
		return MARGIN, middle - 4, middle + 4, Config.ZONE_LENGTH - MARGIN
	end
	return middle + 4, Config.ZONE_LENGTH - MARGIN, MARGIN, middle - 4
end

type Spot = { y: number, z: number }

-- Sunken river with ledges on both sides, a bridge and a fall. Gives back spots for props.
local function canyon(put: Put, rng: Random, from: number, to: number, r: Relief): { Spot }
	local long = to - from
	put(STRIP, 1, long, 0, -DEEP - 1, (from + to) / 2, r.liquid, r.look)
	local cells = 5
	local step = long / cells
	local fall = rng:NextInteger(0, 1) * 4 -- the first or the last cell
	for i = 0, cells - 1 do
		local z = from + (i + 0.5) * step
		for side = -1, 1, 2 do
			local tall, wide = rng:NextInteger(4, 10), rng:NextNumber(2, 4)
			put(wide, tall, step, side * (STRIP - wide) / 2, -DEEP, z, r.body[(i + side) % 2 + 1])
			put(wide + 0.4, 0.7, step, side * (STRIP - wide - 0.4) / 2, tall - DEEP, z, r.top[i % 2 + 1])
			if i == fall and side == 1 then
				put(0.8, DEEP - tall, 6, side * (STRIP / 2 - 0.6), tall - DEEP, z, r.liquid, r.look)
				put(wide + 1.2, 0.5, 6, side * (STRIP - wide - 1.2) / 2, tall - DEEP + 0.7, z, r.liquid, r.look)
				put(0.8, tall, 6, side * (STRIP / 2 - wide - 0.8), -DEEP, z, r.liquid, r.look)
				put(2, 1, 7.4, side * (STRIP / 2 - wide - 1.4), -DEEP, z, r.foam, r.look)
			end
		end
	end
	local middle = (from + to) / 2
	put(STRIP + 4, 0.8, 5, 0, -0.5, middle, r.bridge)
	for side = -1, 1, 2 do
		put(STRIP + 4, 0.5, 0.5, 0, 2.2, middle + side * 2.3, r.bridge:Lerp(WHITE, 0.2))
		for x = -1, 1 do
			put(0.7, 2.6, 0.7, x * 10, 0, middle + side * 2.3, r.bridge:Lerp(BLACK, 0.25))
		end
	end
	local spots = {}
	for side = -1, 1, 2 do -- islands to stand something on
		local z = middle + side * long * 0.27
		put(12, 4, 12, 0, -DEEP, z, r.body[1])
		put(12.6, 0.8, 12.6, 0, 4 - DEEP, z, r.top[1])
		table.insert(spots, { y = 4.8 - DEEP, z = z })
	end
	return spots
end

-- A long hill in steps, highest in the middle. Gives back spots for props.
local function ridge(put: Put, rng: Random, from: number, to: number, r: Relief): { Spot }
	local cells = 5
	local step = (to - from) / cells
	local spots = {}
	for i = 0, cells - 1 do
		local z = from + (i + 0.5) * step
		local swell = math.sin(math.pi * (i + 0.5) / cells)
		local low = 1.4 + math.floor(swell * 2 + rng:NextNumber())
		local high = low + 1.6 + math.floor(swell * 3)
		local shift = rng:NextInteger(-1, 1)
		put(STRIP, low, step, 0, 0, z, r.body[i % 2 + 1])
		put(STRIP + 0.8, 0.7, step, 0, low, z, r.top[i % 2 + 1])
		put(14, high - low, step - 2, shift, low, z, r.body[(i + 1) % 2 + 1])
		put(14.8, 0.7, step - 1.2, shift, high, z, r.top[(i + 1) % 2 + 1])
		if i % 2 == 1 then
			table.insert(spots, { y = high + 0.7, z = z })
		else
			put(8, 2.4, 9, -shift, high + 0.7, z, r.body[i % 2 + 1])
			put(8.8, 0.7, 9.8, -shift, high + 3.1, z, r.top[i % 2 + 1])
		end
	end
	return spots
end

-- Stepped mountains far behind the side walls. Paler than the walls, so they look further away.
local function farRange(put: Put, rng: Random, r: Relief)
	for layer = 0, 1 do
		for i = 0, 2 do
			local x, z = -(70 + layer * 55 + rng:NextNumber(0, 14)), (i + 0.5 + layer * 0.4) * Config.ZONE_LENGTH / 3
			local tall, wide = rng:NextNumber(46, 62) + layer * 26, rng:NextNumber(62, 78)
			local y = -20
			for part = 0, 3 do
				local h = tall * ({ 0.45, 0.25, 0.18, 0.12 })[part + 1] + (if part == 0 then 20 else 0)
				local w = wide * (1 - part * 0.24)
				local color = if part == 3 then r.top[1] else r.body[(part + i) % 2 + 1]
				local p = put(w * 0.7, h, w, x, y, z, color:Lerp(r.haze, 0.5 + layer * 0.22))
				p.CastShadow = false
				y += h
			end
		end
	end
end

-- The ground itself: thick lanes with a gap wherever a canyon runs.
local function ground(put: Put, zone: number, r: Relief)
	local color = PixelModel.rgb(Config.Zones[zone].ground)
	local half, long = Layout.PLOTS * Layout.PLOT_WIDTH / 2, Config.ZONE_LENGTH
	local function slab(left: number, right: number, from: number, to: number)
		put(right - left, 4, to - from, (left + right) / 2, -4, (from + to) / 2, color)
		put(right - left, DEEP - 3, to - from, (left + right) / 2, -DEEP - 1, (from + to) / 2, r.body[1])
	end
	for lane = 1, Layout.PLOTS do
		local x = Layout.laneX(lane)
		local side = (Layout.PLOT_WIDTH - STRIP) / 2
		slab(if lane == 1 then -half else x - side, if lane == Layout.PLOTS then half else x + side, 0, long)
		if lane < Layout.PLOTS then
			local from, to = spans(zone, lane)
			slab(x + side, x + side + STRIP, 0, from)
			slab(x + side, x + side + STRIP, to, long)
		end
	end
end

local TILE = 18 -- studs
local SIDE_SLICE = 14 -- studs, roughly; the side walls are drawn 10 wide and enlarged to this

function Scenery.build(zone: number, parent: Instance)
	local theme = THEMES[zone]
	local rng = Random.new(100 + zone) -- fixed seed: same map every time
	local start = (zone - 1) * Config.ZONE_LENGTH
	local half = Layout.PLOTS * Layout.PLOT_WIDTH / 2
	local folder = Instance.new("Folder")
	folder.Name = Config.Zones[zone].name

	-- Floor tiles sit on a grid, so two never overlap and flicker. Noise groups the colours into patches.
	local floor = builder(folder, CFrame.identity)
	for i = 0, half * 2 / TILE - 1 do
		for j = 0, (Config.ZONE_LENGTH - 2) // TILE - 1 do
			if rng:NextNumber() < theme.tileChance then
				local n = math.noise(i * 0.35, j * 0.35, zone * 7.3) + 0.5
				local color = theme.tiles[math.clamp(math.floor(n * #theme.tiles) + 1, 1, #theme.tiles)]
				local glows = color == LAVA or color == VIOLET
				local size = if glows then 8 else TILE
				-- Cut off where a strip between two lanes begins, so no tile hangs over a canyon.
				local x = (i + 0.5) * TILE - half
				local left, right = x - size / 2, x + size / 2
				local strip = math.round(x / Layout.PLOT_WIDTH) * Layout.PLOT_WIDTH
				if math.abs(strip) < half then
					if x < strip then
						right = math.min(right, strip - STRIP / 2)
					else
						left = math.max(left, strip + STRIP / 2)
					end
				end
				if right - left < 3 then
					continue
				end
				floor(right - left, 0.2, size, (left + right) / 2, 0, start + 2 + (j + 0.5) * TILE, color, if glows then "neon" else theme.tileLook)
			end
		end
	end

	-- Every strip between two lanes has a canyon and a ridge, with props down in one and up on the other.
	local relief = RELIEF[zone]
	ground(builder(folder, CFrame.new(0, 0, start)), zone, relief)
	local step = 0
	for lane = 1, Layout.PLOTS - 1 do
		local x = (Layout.laneX(lane) + Layout.laneX(lane + 1)) / 2
		local put = builder(folder, CFrame.new(x, 0, start))
		local low, high, from, to = spans(zone, lane)
		for _, spots in { canyon(put, rng, low, high, relief), ridge(put, rng, from, to, relief) } do
			for _, spot in spots do
				step += 1
				theme.props[(step + lane) % #theme.props + 1](builder(folder, CFrame.new(x, spot.y, start + spot.z)), rng)
			end
		end
	end

	local slices = Config.ZONE_LENGTH // SIDE_SLICE
	local scale = Config.ZONE_LENGTH / slices / 10
	for side = -1, 1, 2 do
		for i = 0, slices - 1 do
			local k = (i + (if side > 0 then 5 else 0)) % 10 -- so the two sides do not mirror each other
			-- Turned so that +X always points at the field.
			local spot = CFrame.new(side * (half + 7 * scale), 0, start + (i + 0.5) * 10 * scale) * CFrame.Angles(0, if side > 0 then math.pi else 0, 0)
			theme.edge(builder(folder, spot, scale), rng, k)
		end
	end
	for side = -1, 1, 2 do
		local spot = CFrame.new(side * half, 0, start + if side > 0 then Config.ZONE_LENGTH else 0) * CFrame.Angles(0, if side > 0 then math.pi else 0, 0)
		farRange(builder(folder, spot), rng, relief)
	end
	if theme.extra then
		theme.extra(builder(folder, CFrame.new(0, 0, start + Config.ZONE_LENGTH / 2)), rng)
	end
	splitDetails(folder)
	folder.Parent = parent
end

return Scenery
