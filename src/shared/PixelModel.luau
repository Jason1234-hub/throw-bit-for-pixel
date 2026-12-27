--!strict
-- Turns a sprite into Parts.
local CollectionService = game:GetService("CollectionService")
local BitArt = require("./BitArt")
local Config = require("./Config")
local Sprites = require("./Sprites")

local PixelModel = {}

function PixelModel.rgb(c: { number }): Color3
	return Color3.fromRGB(math.floor(c[1]), math.floor(c[2]), math.floor(c[3]))
end

local function animateRainbow(p: BasePart, hue: number)
	p:SetAttribute("Hue", hue)
	CollectionService:AddTag(p, "RainbowPixel")
end

-- cf is the bottom centre of the sprite; it faces cf.LookVector.
local function buildCells(cells: { Sprites.Cell }, cf: CFrame, size: number): (Model, { Part })
	local model = Instance.new("Model")
	local parts = {}
	for i, cell in cells do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = Vector3.new(cell.width * size, size, size)
		-- Mirrored on X so the sprite reads left to right from the front.
		p.CFrame = cf * CFrame.new(-(cell.x + (cell.width - 1) / 2 - 4.5) * size, (cell.y - 0.5) * size, 0)
		p.Color = Color3.fromRGB(math.floor(cell.r), math.floor(cell.g), math.floor(cell.b))
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
		parts[i] = p
	end
	return model, parts
end

function PixelModel.build(species: number, tier: number, cf: CFrame, size: number, merge: boolean): Model
	local cells = Sprites.cells(species, tier, merge)
	local model, parts = buildCells(cells, cf, size)
	model.Name = Config.Tiers[tier].name .. " " .. Sprites.List[species].name
	for i, cell in cells do
		if tier >= 6 and cell.outline then
			parts[i].Material = Enum.Material.Neon
			if tier == 7 then
				animateRainbow(parts[i], cell.y / 8)
			end
		end
	end
	return model
end

-- A throwable Bit, centred on cf. For Bits, cell.outline marks the glowing pixels.
function PixelModel.buildBit(bit: number, cf: CFrame, size: number): Model
	local cells = BitArt.cells(bit)
	local model, parts = buildCells(cells, cf * CFrame.new(0, -4 * size, 0), size)
	model.Name = Config.Bits[bit].name
	model.WorldPivot = cf
	for i, cell in cells do
		if cell.outline then
			parts[i].Material = Enum.Material.Neon
			if BitArt.List[bit].effect == "rainbow" then
				animateRainbow(parts[i], cell.x / 8)
			end
		end
	end
	return model
end

-- Upgrades (or downgrades) the graphics of an unmerged model in place.
function PixelModel.setTier(parts: { BasePart }, species: number, tier: number)
	for i, cell in Sprites.cells(species, tier, false) do
		local p = parts[i]
		p.Color = Color3.fromRGB(math.floor(cell.r), math.floor(cell.g), math.floor(cell.b))
		p.Material = if tier >= 6 and cell.outline then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if tier == 7 and cell.outline then
			animateRainbow(p, cell.y / 8)
		end
	end
end

function PixelModel.label(parent: Instance, adornee: BasePart, title: string, sub: string, color: Color3, offset: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(7, 2.2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, offset, 0)
	gui.MaxDistance = 160
	gui.Adornee = adornee
	for i, text in { title, sub } do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 0.5)
		t.Position = UDim2.fromScale(0, (i - 1) * 0.5)
		t.Font = Enum.Font.Arcade
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = if i == 1 then color else Color3.fromRGB(130, 255, 130)
		t.TextStrokeTransparency = 0
		t.Parent = gui
	end
	gui.Parent = parent
	return gui
end

return PixelModel
