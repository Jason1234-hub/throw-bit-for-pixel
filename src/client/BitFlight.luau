--!strict
-- The Bit while it is in the air: spinning art, trail, sparks and special effects.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BitArt = require(Shared:WaitForChild("BitArt"))
local PixelModel = require(Shared:WaitForChild("PixelModel"))
local Juice = require(script.Parent:WaitForChild("Juice"))

local BitFlight = {}
export type Flight = { update: (at: Vector3, dt: number, age: number) -> (), finish: () -> () }

local function point(parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.5
	p.Parent = parent
	return p
end

function BitFlight.addTrail(part: Part, colors: { Color3 }, width: number, seconds: number): Trail
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, width, 0), Vector3.new(0, -width, 0)
	a0.Parent, a1.Parent = part, part
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime = seconds
	t.LightEmission = 0.8
	t.FaceCamera = true
	t.WidthScale = NumberSequence.new(1, 0)
	t.Transparency = NumberSequence.new(0.1, 1)
	if #colors == 1 then
		t.Color = ColorSequence.new(colors[1])
	else
		local keys = {}
		for i, c in colors do
			table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
		end
		t.Color = ColorSequence.new(keys)
	end
	t.Parent = part
	return t
end

function BitFlight.colors(bit: number): { Color3 }
	local out = {}
	for _, c in BitArt.List[bit].trail do
		table.insert(out, PixelModel.rgb(c))
	end
	return out
end

-- sparks=false for other players' throws, to keep busy servers smooth.
function BitFlight.start(bit: number, from: Vector3, parent: Instance, sparks: boolean): Flight
	local art = BitArt.List[bit]
	local colors = BitFlight.colors(bit)
	local folder = Instance.new("Folder")
	folder.Name = "FlyingBit"
	local model = PixelModel.buildBit(bit, CFrame.new(from), 0.5)
	model.Parent = folder
	local core = point(folder)
	core.Position = from
	BitFlight.addTrail(core, colors, art.trailWidth, art.trailTime)
	local electrons: { Part } = {}
	if art.effect == "orbit" then
		for _ = 1, 3 do
			local e = point(folder)
			e.Position = from
			e.Transparency = 0
			e.Material = Enum.Material.Neon
			e.Color = colors[1]
			BitFlight.addTrail(e, { colors[1], colors[2] }, 0.3, 0.45)
			table.insert(electrons, e)
		end
	end
	folder.Parent = parent

	local owed = 0
	local function update(at: Vector3, dt: number, age: number)
		-- Spins like a frisbee facing the thrower, so the pixel art stays readable.
		local facing = CFrame.lookAt(at, at - Vector3.zAxis)
		model:PivotTo(facing * CFrame.Angles(0, math.sin(age * 9) * 0.45, age * 11))
		local trailAt = at + Vector3.new(0, 0, -0.6)
		if art.effect == "zigzag" then -- jagged like lightning
			trailAt += Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * 4
		end
		core.Position = trailAt
		for i, e in electrons do
			local a = age * 13 + i * 2.1
			e.Position = at + Vector3.new(math.cos(a) * 4, math.sin(a) * 4 * math.cos(i), math.sin(a) * 1.5)
		end
		if sparks then
			owed += art.sparks * dt
			while owed >= 1 do
				owed -= 1
				local color = colors[math.random(#colors)]
				if art.effect == "rainbow" then
					color = Color3.fromHSV((age * 0.8 + math.random() * 0.15) % 1, 0.8, 1)
				end
				Juice.burst(at, { color }, 1, 9, 0.6, true)
			end
		end
	end
	local function finish()
		model:Destroy()
		for _, e in electrons do
			e.Transparency = 1
		end
		task.delay(art.trailTime + 0.1, folder.Destroy, folder) -- let the trail fade out
	end
	return { update = update, finish = finish }
end

return BitFlight
