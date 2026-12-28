--!strict
-- Builds the whole map from code.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local PixelModel = require(Shared.PixelModel)
local Scenery = require(script.Parent.Scenery)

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

local ownerSigns: { { text: TextLabel, face: ImageLabel } } = {}

-- A place to walk up to. The client opens the menu or sends the action named by Kind.
local function prompt(part: BasePart, plot: number, kind: string, action: string, object: string)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.KeyboardKeyCode = Enum.KeyCode.F -- E throws
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p:SetAttribute("Plot", plot)
	p:SetAttribute("Kind", kind)
	p.Parent = part
end

local WOOD, DARK, WHITE = Color3.fromRGB(176, 112, 62), Color3.fromRGB(44, 44, 70), Color3.fromRGB(240, 240, 245)
local Neon = Enum.Material.Neon

-- Market stall with a striped roof.
local function stall(plot: number, at: Vector3, kind: string, title: string, sub: string, color: Color3)
	local counter = block(Vector3.new(7, 2.6, 2.4), at + Vector3.new(0, 1.3, 0), WOOD, root)
	block(Vector3.new(7.4, 0.4, 2.8), at + Vector3.new(0, 2.7, 0), WOOD:Lerp(WHITE, 0.25), root)
	for side = -1, 1, 2 do
		block(Vector3.new(0.6, 6.4, 0.6), at + Vector3.new(side * 3.3, 3.2, -1), WOOD:Lerp(DARK, 0.3), root)
	end
	for i = 0, 5 do
		local strip = block(Vector3.new(1.35, 0.5, 4), at + Vector3.new((i - 2.5) * 1.35, 6.4, 0.2), if i % 2 == 0 then color else WHITE, root)
		strip.CFrame *= CFrame.Angles(math.rad(14), 0, 0)
	end
	sign(counter, "StandSign", title .. "\n" .. sub, color:Lerp(WHITE, 0.25), UDim2.fromScale(10, 3), 8, 70)
	prompt(counter, plot, kind, if kind == "sell" then "Sell spares" else "Open", title)
end

local function buildStands(plot: number)
	local x = Layout.laneX(plot)
	stall(plot, Vector3.new(x - 22, 0, -25), "sell", "SELL", "spare pixels for cash", Color3.fromRGB(235, 70, 80))
	stall(plot, Vector3.new(x + 11, 0, -26.5), "shop", "SHOP", "Bits, fans and rack", Color3.fromRGB(60, 140, 245))
	-- Fuse machine: three small lights feed one big one.
	local fuse = Vector3.new(x - 22, 0, -14.5)
	local cyan = Color3.fromRGB(70, 220, 255)
	local base = block(Vector3.new(7, 1, 4), fuse + Vector3.new(0, 0.5, 0), DARK, root)
	for side = -1, 1, 2 do
		block(Vector3.new(1.2, 6, 1.6), fuse + Vector3.new(side * 2.9, 4, 0), DARK, root)
		block(Vector3.new(0.4, 5, 1.8), fuse + Vector3.new(side * 2.9, 4, 0), cyan, root, Neon)
	end
	block(Vector3.new(7, 1.2, 1.6), fuse + Vector3.new(0, 7.4, 0), DARK, root)
	for i = -1, 1 do
		block(Vector3.new(0.9, 0.9, 0.9), fuse + Vector3.new(i * 1.7, 8.5, 0), cyan, root, Neon)
	end
	block(Vector3.new(2.4, 2.4, 0.8), fuse + Vector3.new(0, 3.6, 0), Color3.fromRGB(180, 90, 255), root, Neon)
	sign(base, "StandSign", "FUSE\n3 pixels into a better one", cyan, UDim2.fromScale(10, 3), 11, 70)
	prompt(base, plot, "fuse", "Open", "FUSE")
	-- Free chest
	local chest = Layout.chest(plot)
	local gold = Color3.fromRGB(255, 200, 60)
	local box = block(Vector3.new(5, 2.4, 3.4), chest + Vector3.new(0, 1.2, 0), Color3.fromRGB(190, 60, 60), root)
	block(Vector3.new(5.3, 1.3, 3.7), chest + Vector3.new(0, 3, 0), Color3.fromRGB(220, 75, 70), root)
	for side = -1, 1 do
		block(Vector3.new(0.6, 3.8, 3.9), chest + Vector3.new(side * 2.3, 1.95, 0), gold, root)
	end
	block(Vector3.new(1.2, 1.2, 0.5), chest + Vector3.new(0, 2.3, 1.95), WHITE, root, Neon)
	local text = sign(box, "ChestSign", "FREE CHEST", gold, UDim2.fromScale(9, 2.8), 6, 70)
	text.Name = "Chest" .. plot -- the client writes the time left here
	prompt(box, plot, "chest", "Open", "FREE CHEST")
end
local pens: { Folder } = {}

function World.build()
	local width = Layout.PLOTS * Layout.PLOT_WIDTH
	for i, zone in Config.Zones do
		local accent = PixelModel.rgb(zone.accent)
		local z = (i - 0.5) * Config.ZONE_LENGTH
		local base = block(Vector3.one, Vector3.new(0, -2, z), accent, root) -- only holds the sign; Scenery makes the ground
		base.Transparency = 1
		base.CanCollide, base.CanQuery = false, false
		sign(base, "ZoneSign", zone.name, accent, UDim2.fromScale(84, 14.4), 40, 270) -- short range, so far signs do not pile up
		block(Vector3.new(width, 0.3, 2), Vector3.new(0, 0.1, (i - 1) * Config.ZONE_LENGTH + 1), accent, root, Enum.Material.Neon)
		Scenery.build(i, root)
	end
	for plot = 1, Layout.PLOTS do
		local x = Layout.laneX(plot)
		local color = Color3.fromHSV(plot / Layout.PLOTS, 0.55, 0.95)
		local floor = block(Vector3.new(Layout.PLOT_WIDTH - 2, 4, Layout.PLOT_DEPTH), Vector3.new(x, -2, -Layout.PLOT_DEPTH / 2), Color3.fromRGB(70, 74, 95), root)
		block(Vector3.new(Layout.PLOT_WIDTH - 2, 0.4, 2), Vector3.new(x, 0.1, -1), color, root, Enum.Material.Neon)
		-- Low energy fence on the throwing line: Bits fly over it, players stop at it.
		local fence = Layout.FENCE_Z
		for i = 0, 6 do
			block(Vector3.new(0.7, 2.6, 0.7), Vector3.new(x + (i - 3) * 9.4, 1.3, fence), Color3.fromRGB(44, 44, 70), root)
		end
		block(Vector3.new(Layout.PLOT_WIDTH - 2, 0.3, 0.3), Vector3.new(x, 2.5, fence), color, root, Enum.Material.Neon)
		local glow = block(Vector3.new(Layout.PLOT_WIDTH - 2, 2.2, 0.15), Vector3.new(x, 1.2, fence), color, root, Enum.Material.Neon)
		glow.Transparency = 0.85
		glow.CanCollide, glow.CastShadow = false, false
		local owner = sign(floor, "OwnerSign", "Empty Server Rack", color, UDim2.fromScale(26, 11), 24, 250)
		owner.Size = UDim2.fromScale(1, 0.5)
		owner.Position = UDim2.fromScale(0, 0.5)
		local face = Instance.new("ImageLabel")
		face.BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.6)
		face.BorderSizePixel = 0
		face.Size = UDim2.fromScale(0.2, 0.47)
		face.Position = UDim2.fromScale(0.4, 0)
		face.Visible = false
		face.Parent = owner.Parent
		ownerSigns[plot] = { text = owner, face = face }
		buildStands(plot)
		local pad = Layout.trainPad(plot)
		local padPart = block(Vector3.new(12, 0.6, 12), pad + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 90, 60), root, Enum.Material.Neon)
		sign(padPart, "TrainSign", "OVERCLOCK\nstand here = POWER", Color3.fromRGB(255, 220, 90), UDim2.fromScale(12, 4), 8, 120)
		for row = 0, 1 do
			local first = Layout.slotCFrame(plot, row * 6 + 1).Position
			block(Vector3.new(55, 1 + row * 3, 10), Vector3.new(x, (1 + row * 3) / 2, first.Z), color:Lerp(Color3.new(0, 0, 0), 0.55), root)
		end
		for side = -1, 1, 2 do
			PixelModel.lamp(root, Vector3.new(x + side * 15, 12, -18), 45, 0.22)
		end
		local pen = Instance.new("Folder")
		pen.Name = "Pen" .. plot
		pen.Parent = root
		pens[plot] = pen
	end
	block(Vector3.new(width, 40, 2), Vector3.new(0, 16, -Layout.PLOT_DEPTH - 1), Color3.fromRGB(50, 52, 75), root)
	-- Invisible walls: nobody gets past the throwing line, over it, or off the sides.
	local function wall(size: Vector3, at: Vector3)
		local w = block(size, at, Color3.new(), root)
		w.Name = "Barrier"
		w.Transparency = 1
		w.CanQuery, w.CastShadow = false, false
	end
	wall(Vector3.new(width + 8, 120, 2), Vector3.new(0, 58, Layout.FENCE_Z + 0.65))
	for side = -1, 1, 2 do
		wall(Vector3.new(2, 120, Layout.PLOT_DEPTH + 4), Vector3.new(side * (width / 2 + 1), 58, -Layout.PLOT_DEPTH / 2))
	end
	wall(Vector3.new(width + 8, 120, 2), Vector3.new(0, 58, -Layout.PLOT_DEPTH - 1))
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

function World.setOwner(plot: number, owner: Player?)
	local s = ownerSigns[plot]
	s.text.Text = if owner then owner.DisplayName .. "'s Server Rack" else "Empty Server Rack"
	s.face.Visible = owner ~= nil
	s.face.Image = if owner then "rbxthumb://type=AvatarHeadShot&id=" .. owner.UserId .. "&w=150&h=150" else ""
end

function World.setIncome(plot: number, owner: Player, income: string)
	ownerSigns[plot].text.Text = owner.DisplayName .. "\n" .. income
end

-- The VIP crown: a ring of pixels on the head.
function World.crown(character: Model, wear: boolean)
	local old = character:FindFirstChild("VipCrown")
	if old then
		old:Destroy()
	end
	local head = character:FindFirstChild("Head")
	if not wear or not head or not head:IsA("BasePart") then
		return
	end
	local model = Instance.new("Model")
	model.Name = "VipCrown"
	local gems = { Color3.fromRGB(255, 60, 90), Color3.fromRGB(60, 220, 255), Color3.fromRGB(80, 230, 120) }
	for i = 0, 7 do
		local turn = CFrame.Angles(0, i * math.pi / 4, 0)
		for _, piece in { { 0.55, 0.35, 0 }, { 0.28, if i % 2 == 0 then 0.5 else 0.22, 0.35 } } do
			local p = Instance.new("Part")
			p.Size = Vector3.new(piece[1], piece[2], 0.22)
			p.Color = if i % 2 == 0 and piece[3] > 0 then gems[i // 2 % 3 + 1] else Color3.fromRGB(255, 205, 50)
			p.Material = if i % 2 == 0 and piece[3] > 0 then Neon else Enum.Material.SmoothPlastic
			p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = head, p
			weld.C0 = CFrame.new(0, head.Size.Y / 2 + 0.15 + piece[3], 0) * turn * CFrame.new(0, 0, -0.62)
			weld.Parent = p
			p.Parent = model
		end
	end
	model.Parent = character
end

function World.pen(plot: number): Folder
	return pens[plot]
end

return World
