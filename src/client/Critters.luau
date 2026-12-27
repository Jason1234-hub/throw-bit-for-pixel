--!strict
-- Wild creatures that roam near the camera. Each zone has its own, taken from the creatures you can catch there.
-- They are only for show, so every client runs its own few and the server does nothing.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local PixelModel = require(Shared:WaitForChild("PixelModel"))
local Sprites = require(Shared:WaitForChild("Sprites"))
local Detail = require(script.Parent:WaitForChild("Detail"))

local Critters = {}

local PC_COUNT, PHONE_COUNT = 26, 12
local AHEAD, BEHIND, ASIDE = 190, 20, 130 -- studs around the camera that are kept populated
local PIXEL = 0.75 -- studs
local LANE = 15 -- walkers stay this close to the middle of a lane, clear of the scenery

local FLYERS: { [string]: boolean } = {}
for _, name in {
	"Buzzbit", "Emberbug", "Infernox", "Invadot", "Ghostick", "Oculag", "Toxibat", "Cumulo", "Wingling",
	"Skydrake", "Twinklet", "Balloony", "Voidling", "Reaperror", "Astrobit", "Singulo", "Sunbyte",
} do
	FLYERS[name] = true
end

-- Everything but the rarest creature of each zone, which stays a surprise.
local natives: { { number } } = {}
for zone in Config.Zones do
	natives[zone] = {}
end
for id, sp in Sprites.List do
	table.insert(natives[sp.zone], id)
end
for _, ids in natives do
	table.remove(ids)
end

type Critter = {
	model: Model, root: BasePart, zone: number, flies: boolean,
	x: number, y: number, z: number, goalX: number, goalZ: number,
	lane: number, height: number, speed: number, phase: number, yaw: number,
	born: number, restUntil: number, scared: boolean,
}
type Scare = { x: number, z: number, radius: number, ends: number }

local rng = Random.new()
local scares: { Scare } = {}

-- Clears the ground around a spot, so nothing stands in front of a landing or a reveal.
function Critters.scare(at: Vector3, seconds: number)
	table.insert(scares, { x = at.X, z = at.Z, radius = 36, ends = os.clock() + seconds })
end

local templates: { [number]: Model } = {}
local function template(id: number): Model
	local ready = templates[id]
	if ready then
		return ready
	end
	local sp = Sprites.List[id]
	local cells = Sprites.scan(sp.rows, true, function(ch, down)
		local c = Sprites.color(sp, 5, ch, down)
		if ch == "#" then -- softer outline than in the reveal, or small ones look black from afar
			c = { c[1] + (sp.a[1] - c[1]) * 0.45, c[2] + (sp.a[2] - c[2]) * 0.45, c[3] + (sp.a[3] - c[3]) * 0.45 }
		end
		return c, false
	end)
	local model, parts = PixelModel.buildCells(cells, CFrame.identity, PIXEL, #sp.rows[1])
	model.Name = "Wild " .. sp.name
	-- Welded to one anchored part, so moving that part moves the whole creature.
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.2
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.CFrame = CFrame.identity
	for _, p in parts do
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = root, p
		weld.C0 = p.CFrame
		weld.Parent = p
		p.Massless = true
		p.Anchored = false
	end
	root.Parent = model
	model.PrimaryPart = root
	templates[id] = model
	return model
end

local function scaredAt(x: number, z: number): Scare?
	for _, s in scares do
		if (x - s.x) ^ 2 + (z - s.z) ^ 2 < s.radius ^ 2 then
			return s
		end
	end
	return nil
end

local function zoneSpan(zone: number): (number, number)
	return (zone - 1) * Config.ZONE_LENGTH + 8, zone * Config.ZONE_LENGTH - 6
end

local function wander(c: Critter)
	local low, high = zoneSpan(c.zone)
	c.goalZ = math.clamp(c.z + rng:NextNumber(-32, 32), low, high)
	if c.flies then
		local edge = Layout.PLOTS * Layout.PLOT_WIDTH / 2 - 10
		c.goalX = math.clamp(c.x + rng:NextNumber(-55, 55), -edge, edge)
	else
		c.goalX = Layout.laneX(c.lane) + rng:NextNumber(-LANE, LANE)
	end
	c.scared = false
	c.speed = if c.flies then rng:NextNumber(8, 14) else rng:NextNumber(5, 9)
end

local function spawn(folder: Folder, eye: Vector3, now: number): Critter?
	local z = eye.Z + 25 + (AHEAD - 25) * rng:NextNumber() ^ 1.6 -- more of them close by
	if z < 10 or z > #Config.Zones * Config.ZONE_LENGTH - 8 then
		return nil
	end
	local zone = z // Config.ZONE_LENGTH + 1
	local low, high = zoneSpan(zone)
	z = math.clamp(z, low, high)
	local lane = rng:NextInteger(1, Layout.PLOTS)
	local x = Layout.laneX(lane) + rng:NextNumber(-LANE, LANE)
	if math.abs(x - eye.X) > ASIDE or scaredAt(x, z) then
		return nil
	end
	local id = natives[zone][rng:NextInteger(1, #natives[zone])]
	local model = template(id):Clone()
	local root = model.PrimaryPart :: BasePart
	local flies = FLYERS[Sprites.List[id].name] == true
	root.CFrame = CFrame.new(x, -20, z)
	model.Parent = folder
	local c: Critter = {
		model = model, root = root, zone = zone, flies = flies,
		x = x, y = 0, z = z, goalX = x, goalZ = z,
		lane = lane, height = if flies then rng:NextNumber(5, 13) else 0.3, speed = 6, phase = rng:NextNumber(0, 6), yaw = 0,
		born = now, restUntil = 0, scared = false,
	}
	wander(c)
	return c
end

local function move(c: Critter, now: number, dt: number, still: boolean)
	local danger = scaredAt(c.x, c.z)
	if danger and not c.scared then
		-- Run along the lane, away from the danger.
		local low, high = zoneSpan(c.zone)
		local way = if c.z >= danger.z then 1 else -1
		if danger.z + way * danger.radius > high or danger.z + way * danger.radius < low then
			way = -way
		end
		c.goalX, c.goalZ = c.x, math.clamp(danger.z + way * (danger.radius + 8), low, high)
		c.scared, c.speed, c.restUntil = true, 60, 0
	end
	local dx, dz = c.goalX - c.x, c.goalZ - c.z
	local left = math.sqrt(dx * dx + dz * dz)
	local moving = now >= c.restUntil
	if moving then
		if left < 1 then
			c.restUntil = now + (if c.flies then rng:NextNumber(0, 0.6) else rng:NextNumber(0.4, 2.5))
			wander(c)
		else
			local step = math.min(c.speed * dt, left)
			c.x += dx / left * step
			c.z += dz / left * step
		end
	end
	-- The drawings are flat, so they turn towards where they go but never edge-on to the player.
	local turn = if moving and left > 1 then math.clamp(dx / left, -1, 1) * 0.7 else 0
	c.yaw += (turn - c.yaw) * math.min(dt * 8, 1)
	local lift, lean = 0, 0
	if not still then
		if c.flies then
			lift = math.sin(now * 2.2 + c.phase) * 1.2
			lean = math.sin(now * 5 + c.phase) * 0.1
		elseif moving then
			local beat = now * (if c.scared then 16 else 7) + c.phase
			lift = math.abs(math.sin(beat)) * 1.5
			lean = math.sin(beat) * 0.12
		end
	end
	local rise = math.min((now - c.born) / 0.5, 1) -- pops up out of the ground
	c.root.CFrame = CFrame.new(c.x, (c.height + 6) * rise - 6 + lift, c.z) * CFrame.Angles(0, -c.yaw, lean)
end

function Critters.start()
	local camera = workspace.CurrentCamera
	local folder = Instance.new("Folder")
	folder.Name = "Critters"
	folder.Parent = workspace
	local all: { Critter } = {}
	local nextSpawn = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		local eye = camera.CFrame.Position
		for i = #scares, 1, -1 do
			if now > scares[i].ends then
				table.remove(scares, i)
			end
		end
		-- Wild creatures also keep out of the player's way.
		local character = Players.LocalPlayer.Character
		local body = character and character.PrimaryPart
		if body and body.Position.Z > 0 then
			table.insert(scares, { x = body.Position.X, z = body.Position.Z, radius = 9, ends = now })
		end

		local limit = if Detail.isPhone(camera) then PHONE_COUNT else PC_COUNT
		for i = #all, 1, -1 do
			local c = all[i]
			local ahead = c.z - eye.Z
			if i > limit or ahead < -BEHIND or ahead > AHEAD + 30 or math.abs(c.x - eye.X) > ASIDE + 20 then
				c.model:Destroy()
				all[i] = all[#all]
				all[#all] = nil
			else
				move(c, now, dt, GuiService.ReducedMotionEnabled)
			end
		end
		if #all < limit and now >= nextSpawn then
			nextSpawn = now + 0.06
			local c = spawn(folder, eye, now)
			if c then
				table.insert(all, c)
			end
		end
	end)
end

return Critters
