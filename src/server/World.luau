--!strict
-- Builds the whole map from code.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local PixelModel = require(Shared.PixelModel)

local World = {}

local root = Instance.new("Folder")
root.Name = "Map"
root.Parent = workspace

local function block(size: Vector3, at: Vector3, color: Color3, parent: Instance, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.Position = at
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function sign(part: BasePart, name: string, text: string, color: Color3, size: UDim2, height: number, distance: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = size
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = distance
	gui.Adornee = part
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Arcade
	t.TextScaled = true
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.Text = text
	t.Parent = gui
	gui.Parent = part
	return t
end

local ownerSigns: { TextLabel } = {}
local pens: { Folder } = {}

function World.build()
	local rng = Random.new(8) -- fixed seed: same map every time
	local width = Layout.PLOTS * Layout.PLOT_WIDTH
	for i, zone in Config.Zones do
		local ground, accent = PixelModel.rgb(zone.ground), PixelModel.rgb(zone.accent)
		local z = (i - 0.5) * Config.ZONE_LENGTH
		local base = block(Vector3.new(width, 4, Config.ZONE_LENGTH), Vector3.new(0, -2, z), ground, root)
		sign(base, "ZoneSign", zone.name, accent, UDim2.fromScale(70, 12), 34, 700)
		block(Vector3.new(width, 0.3, 2), Vector3.new(0, 0.1, (i - 1) * Config.ZONE_LENGTH + 1), accent, root, Enum.Material.Neon)
		for _ = 1, 45 do -- pixel tiles
			local s = rng:NextInteger(1, 3) * 4
			block(
				Vector3.new(s, 0.2, s),
				Vector3.new(rng:NextInteger(-42, 42) * 4, 0.1, z + rng:NextInteger(-10, 10) * 4),
				ground:Lerp(accent, rng:NextNumber(0.1, 0.35)), root
			)
		end
		for side = -1, 1, 2 do -- voxel hills along both edges
			for k = 0, 9 do
				local h = rng:NextInteger(2, 7) * 4
				block(Vector3.new(12, h, 10), Vector3.new(side * (width / 2 + 6), h / 2 - 4, z - 45 + k * 10), ground:Lerp(accent, k % 2 * 0.4), root)
			end
		end
	end
	for plot = 1, Layout.PLOTS do
		local x = Layout.laneX(plot)
		local color = Color3.fromHSV(plot / Layout.PLOTS, 0.55, 0.95)
		local floor = block(Vector3.new(Layout.PLOT_WIDTH - 2, 4, Layout.PLOT_DEPTH), Vector3.new(x, -2, -Layout.PLOT_DEPTH / 2), Color3.fromRGB(70, 74, 95), root)
		block(Vector3.new(Layout.PLOT_WIDTH - 2, 0.4, 2), Vector3.new(x, 0.1, -1), color, root, Enum.Material.Neon)
		ownerSigns[plot] = sign(floor, "OwnerSign", "Empty Server Rack", color, UDim2.fromScale(26, 4), 22, 250)
		local pad = Layout.trainPad(plot)
		local padPart = block(Vector3.new(12, 0.6, 12), pad + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 90, 60), root, Enum.Material.Neon)
		sign(padPart, "TrainSign", "OVERCLOCK\nstand here = POWER", Color3.fromRGB(255, 220, 90), UDim2.fromScale(12, 4), 8, 120)
		for row = 0, 1 do
			local first = Layout.slotCFrame(plot, row * 6 + 1).Position
			block(Vector3.new(55, 1 + row * 3, 10), Vector3.new(x, (1 + row * 3) / 2, first.Z), color:Lerp(Color3.new(0, 0, 0), 0.55), root)
		end
		local pen = Instance.new("Folder")
		pen.Name = "Pen" .. plot
		pen.Parent = root
		pens[plot] = pen
	end
	block(Vector3.new(width, 40, 2), Vector3.new(0, 16, -Layout.PLOT_DEPTH - 1), Color3.fromRGB(50, 52, 75), root)
	local spawnAt = Instance.new("SpawnLocation")
	spawnAt.Anchored = true
	spawnAt.Neutral = true
	spawnAt.Transparency = 1
	spawnAt.CanCollide = false
	spawnAt.Size = Vector3.new(6, 1, 6)
	spawnAt.Position = Vector3.new(0, 0.5, -20)
	spawnAt.Parent = root
	local decal = spawnAt:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
end

function World.setOwner(plot: number, name: string?)
	ownerSigns[plot].Text = if name then name .. "'s Server Rack" else "Empty Server Rack"
end

function World.pen(plot: number): Folder
	return pens[plot]
end

return World
