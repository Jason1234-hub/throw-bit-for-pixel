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

-- size is studs per pixel. cf is the bottom centre of the sprite; it faces cf.LookVector.
function PixelModel.buildCells(cells: { Sprites.Cell }, cf: CFrame, size: number, columns: number): (Model, { Part })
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
		-- Later layers are a little thicker, so they show on both sides.
		p.Size = Vector3.new(cell.width * size, cell.height * size, size * (1 + cell.layer * 0.06))
		-- Mirrored on X so the sprite reads left to right from the front.
		p.CFrame = cf * CFrame.new(-(cell.x + (cell.width - 1) / 2 - (columns + 1) / 2) * size, (cell.y - 1 + cell.height / 2) * size, 0)
		p.Color = Color3.fromRGB(math.floor(cell.r), math.floor(cell.g), math.floor(cell.b))
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
		parts[i] = p
	end
	return model, parts
end

-- Recolours a pixel for a finish, keeping its light and dark parts.
function PixelModel.finish(color: Color3, finish: number, down: number): Color3
	if finish == 0 then
		return color
	end
	local light = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	local target = if Config.Finishes[finish].name == "PRISM" -- a rainbow from top to bottom
		then Color3.fromHSV(down, 0.75, 1)
		else PixelModel.rgb(Config.Finishes[finish].color)
	if Config.Finishes[finish].storm and math.floor(down * 12) % 4 == 0 then
		light += 0.45 -- bright bands, like lightning on a screen
	end
	local shade = Color3.new(0, 0, 0):Lerp(target, math.clamp(0.12 + light * 1.2, 0, 1))
	return color:Lerp(shade:Lerp(Color3.new(1, 1, 1), math.max(0, light - 0.65)), 0.85)
end

-- PRISM and STORM change colour from bottom to top, so their blocks must not be tall.
function PixelModel.tallest(finish: number): number?
	local f = Config.Finishes[finish]
	return if f and (f.name == "PRISM" or f.storm) then 3 else nil
end

-- Heroes face away from the sun, so they are painted a bit brighter than drawn. The hue stays the same.
function PixelModel.brighten(c: Color3): Color3
	local lift = math.min(1.3, 1 / math.max(c.R, c.G, c.B, 0.01))
	return Color3.new(c.R * lift, c.G * lift, c.B * lift)
end

function PixelModel.build(species: number, tier: number, cf: CFrame, size: number, finish: number?): Model
	local cells, columns, rows = Sprites.cells(species, tier, PixelModel.tallest(finish or 0))
	local model, parts = PixelModel.buildCells(cells, cf, size, columns)
	model.WorldPivot = cf
	model.Name = Config.Tiers[tier].name .. " " .. Sprites.List[species].name
	for i, cell in cells do
		if finish and finish > 0 then
			parts[i].Color = PixelModel.finish(parts[i].Color, finish, (cell.y + (cell.height - 1) / 2) / rows)
			parts[i].Reflectance = 0.04
		end
		if cell.outline and (not finish or finish == 0) then
			parts[i].Material = Enum.Material.Neon
			parts[i].Color = Color3.new(0, 0, 0):Lerp(parts[i].Color, 0.62) -- full colours glow white
		else
			parts[i].Color = PixelModel.brighten(parts[i].Color)
		end
	end
	return model
end

-- A soft lamp in front of heroes. They stand with their backs to the sun, so without it white looks grey.
function PixelModel.lamp(parent: Instance, at: Vector3, range: number, brightness: number): Part
	local p = Instance.new("Part")
	p.Name = "Lamp"
	p.Size = Vector3.one * 0.2
	p.Position = at
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	local light = Instance.new("PointLight")
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = p
	p.Parent = parent
	return p
end

-- A throwable Bit, centred on cf. For Bits, cell.outline marks the glowing pixels.
function PixelModel.buildBit(bit: number, cf: CFrame, size: number): Model
	local cells = BitArt.cells(bit)
	local model, parts = PixelModel.buildCells(cells, cf * CFrame.new(0, -4 * size, 0), size, 8)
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

-- Floats text at a world position; it moves along with part. An attachment is used because
-- billboard offsets turn with the part, which put labels on the wrong side of rack creatures.
function PixelModel.label(parent: Instance, part: BasePart, title: string, sub: string, color: Color3, at: Vector3, over: string?, overColor: Color3?): BillboardGui
	local spot = Instance.new("Attachment")
	spot.Name = "LabelSpot"
	spot.Position = part.CFrame:PointToObjectSpace(at)
	spot.Parent = part
	local gui = Instance.new("BillboardGui")
	-- over is an extra line on top, for mutations
	local lines = if over then { over, title, sub } else { title, sub }
	gui.Size = UDim2.fromScale(7, 1.1 * #lines)
	gui.MaxDistance = 160
	gui.Adornee = spot
	for i, text in lines do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1 / #lines)
		t.Position = UDim2.fromScale(0, (i - 1) / #lines)
		t.Font = Enum.Font.Arcade
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = if i == #lines - 1 then color elseif i == 1 then overColor or color else Color3.fromRGB(130, 255, 130)
		t.TextStrokeTransparency = 0
		t.Parent = gui
	end
	gui.Parent = parent
	return gui
end

return PixelModel
