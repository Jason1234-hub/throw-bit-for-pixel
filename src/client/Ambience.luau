--!strict
-- Light and sky that change with the zone in view, plus drifting and blinking scenery.
-- Runs on each client, because everyone looks at a different place.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Ambience = {}

-- clock: 14 = afternoon, 18 = sunset, 24 = midnight. haze and density thicken the air.
type Mood = { clock: number, sun: number, ambient: Color3, air: Color3, density: number, haze: number }
local rgb = Color3.fromRGB
-- Keep ambient bright and nearly grey in dark zones, or the creatures lose their colours.
local MOODS: { Mood } = { -- same order as Config.Zones
	{ clock = 14, sun = 1.5, ambient = rgb(118, 122, 128), air = rgb(190, 222, 245), density = 0.22, haze = 0.4 },
	{ clock = 15.5, sun = 1.6, ambient = rgb(118, 106, 94), air = rgb(250, 214, 160), density = 0.3, haze = 1.6 },
	{ clock = 11, sun = 1.0, ambient = rgb(112, 124, 146), air = rgb(205, 226, 250), density = 0.34, haze = 1.6 },
	{ clock = 17.9, sun = 1.6, ambient = rgb(186, 160, 154), air = rgb(180, 80, 50), density = 0.36, haze = 2.4 },
	{ clock = 20, sun = 1, ambient = rgb(190, 182, 214), air = rgb(80, 44, 140), density = 0.26, haze = 1 },
	{ clock = 18.1, sun = 1.4, ambient = rgb(172, 184, 164), air = rgb(98, 136, 80), density = 0.4, haze = 2.4 },
	{ clock = 13, sun = 1.1, ambient = rgb(122, 134, 152), air = rgb(200, 226, 255), density = 0.24, haze = 0.8 },
	{ clock = 24, sun = 1, ambient = rgb(188, 180, 214), air = rgb(46, 26, 92), density = 0.24, haze = 0.6 },
}

local BOB_RANGE = 260 -- studs; scenery further away stands still to save work

function Ambience.start()
	local camera = workspace.CurrentCamera
	local air = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	air.Parent = Lighting
	Lighting.OutdoorAmbient = Color3.new(0, 0, 0) -- Ambient alone sets the shade colour

	local now = table.clone(MOODS[1])
	-- Kept while Detail.luau has a part hidden, or it would come back at a drifted height.
	local homes: { [BasePart]: CFrame } = {}

	local function apply()
		Lighting.ClockTime = now.clock % 24
		Lighting.Brightness = now.sun
		Lighting.Ambient = now.ambient
		air.Color = now.air
		air.Decay = now.air
		air.Density = now.density
		air.Haze = now.haze
	end
	apply()

	local nextLight, nextMove = 0, 0
	local settled: Mood? = MOODS[1] -- nil while the light is changing
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		if t >= nextLight then -- 20 times a second looks smooth
			nextLight = t + 0.05
			local eye = camera.CFrame
			local ahead = eye.Position.Z + eye.LookVector.Z * 36 -- what the player is looking at
			local goal = MOODS[math.clamp(math.floor(ahead / Config.ZONE_LENGTH) + 1, 1, #MOODS)]
			if goal ~= settled then
				settled = nil
				local b = 0.14
				now.clock += (goal.clock - now.clock) * b
				now.sun += (goal.sun - now.sun) * b
				now.ambient = now.ambient:Lerp(goal.ambient, b)
				now.air = now.air:Lerp(goal.air, b)
				now.density += (goal.density - now.density) * b
				now.haze += (goal.haze - now.haze) * b
				if math.abs(goal.clock - now.clock) < 0.01 and math.abs(goal.density - now.density) < 0.002 then
					now, settled = table.clone(goal), goal
				end
				apply()
			end
		end
		if t >= nextMove then
			nextMove = t + 1 / 30
			local at = camera.CFrame.Position
			if not GuiService.ReducedMotionEnabled then
				for _, p in CollectionService:GetTagged("SceneryBob") do
					local part = p :: BasePart
					local home = homes[part]
					if not home then
						home = part.CFrame
						homes[part] = home
					end
					if math.abs(home.Z - at.Z) < BOB_RANGE then
						local height = part:GetAttribute("Bob") :: number
						local phase = part:GetAttribute("Phase") :: number
						part.CFrame = home + Vector3.new(0, math.sin(t * 1.4 + phase) * height, 0)
					end
				end
			end
			for _, p in CollectionService:GetTagged("SceneryBlink") do
				local phase = p:GetAttribute("Phase") :: number
				local off = if (t * 0.8 + phase) % 2 < 0.7 then 0.8 else 0
				local part = p :: BasePart
				if part.Transparency ~= off then
					part.Transparency = off
				end
			end
		end
	end)
end

return Ambience
