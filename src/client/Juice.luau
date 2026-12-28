--!strict
-- Visual effects: camera shake, voxel bursts, shockwaves, popups, bounces.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Juice = {}

local folder = Instance.new("Folder")
folder.Name = "Juice"
folder.Parent = workspace

---------------------------------------------------------------- Shake
local shake = 0
function Juice.shake(amount: number)
	if not GuiService.ReducedMotionEnabled then
		shake = math.max(shake, amount)
	end
end
-- Call once per frame; returns the offset to add to the camera.
function Juice.shakeOffset(dt: number): CFrame
	shake = math.max(0, shake - shake * 6 * dt - 0.02 * dt)
	if shake < 0.01 then
		return CFrame.identity
	end
	local t = os.clock() * 28
	return CFrame.new(math.noise(t, 0) * shake * 2, math.noise(0, t) * shake * 2, 0) * CFrame.Angles(0, 0, math.noise(t, t) * shake * 0.05)
end

---------------------------------------------------------------- Voxels
local function voxel(size: number, color: Color3, at: Vector3, neon: boolean): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.one * size
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Position = at
	p.Parent = folder
	return p
end

type Particle = { part: Part, velocity: Vector3, spin: Vector3, size: number, age: number, life: number }
local particles: { Particle } = {}
local MAX_PARTICLES = 240 -- keeps phones happy

function Juice.burst(at: Vector3, colors: { Color3 }, count: number, speed: number, size: number, neon: boolean)
	for i = 1, math.min(count, MAX_PARTICLES - #particles) do
		local angle = math.random() * math.pi * 2
		local out = speed * (0.35 + 0.65 * math.random())
		local s = size * (0.5 + math.random())
		table.insert(particles, {
			part = voxel(s, colors[(i - 1) % #colors + 1], at, neon),
			velocity = Vector3.new(math.cos(angle) * out * 0.6, out, math.sin(angle) * out * 0.6),
			spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
			size = s, age = 0, life = 0.7 + math.random() * 0.7,
		})
	end
end

RunService.RenderStepped:Connect(function(dt)
	for i = #particles, 1, -1 do
		local p = particles[i]
		p.age += dt
		if p.age >= p.life then
			p.part:Destroy()
			particles[i] = particles[#particles]
			particles[#particles] = nil
		else
			p.velocity -= Vector3.new(0, 70 * dt, 0)
			local position = p.part.Position + p.velocity * dt
			if position.Y < 0.3 then -- bounce off the ground
				position = Vector3.new(position.X, 0.3, position.Z)
				p.velocity = Vector3.new(p.velocity.X * 0.6, math.abs(p.velocity.Y) * 0.45, p.velocity.Z * 0.6)
			end
			p.part.CFrame = CFrame.new(position) * CFrame.Angles(p.spin.X * p.age, p.spin.Y * p.age, p.spin.Z * p.age)
			p.part.Size = Vector3.one * math.max(0.05, p.size * (1 - (p.age / p.life) ^ 3))
		end
	end
end)

-- Springs a freshly built model from big to normal size.
function Juice.popModel(model: Model)
	local start = os.clock()
	while model.Parent do
		local t = math.min((os.clock() - start) / 0.14, 1)
		model:ScaleTo(1.3 - 0.3 * t)
		if t >= 1 then
			return
		end
		RunService.RenderStepped:Wait()
	end
end

-- Broken ground around a landing spot.
function Juice.crater(at: Vector3, ground: Color3, seconds: number)
	local pieces = {}
	local function piece(size: Vector3, cf: CFrame, color: Color3)
		local p = voxel(1, color, at, false)
		p.Size = size
		p.CFrame = cf * CFrame.new(0, -2, 0)
		TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf }):Play()
		table.insert(pieces, p)
	end
	local dark = ground:Lerp(Color3.new(0, 0, 0), 0.45)
	piece(Vector3.new(11, 0.2, 11), CFrame.new(at + Vector3.new(0, 0.12, 0)), dark)
	for i = 0, 9 do
		local out = CFrame.new(at) * CFrame.Angles(0, (i + math.random() * 0.5) * math.pi / 5, 0)
		-- Slabs tilted away from the middle, and cracks running outwards.
		piece(Vector3.new(3 + math.random() * 1.5, 0.9, 2.2), out * CFrame.new(0, 0.5, -6.3) * CFrame.Angles(math.rad(-28), 0, 0), ground:Lerp(dark, math.random() * 0.6))
		if i % 2 == 0 then
			piece(Vector3.new(0.45, 0.16, 4 + math.random() * 4), out * CFrame.new(1, 0.14, -9.5) * CFrame.Angles(0, 0.3, 0), dark)
		end
	end
	task.delay(seconds, function()
		for _, p in pieces do
			TweenService:Create(p, TweenInfo.new(0.4), { Position = p.Position - Vector3.new(0, 2.5, 0) }):Play()
		end
		task.wait(0.4)
		for _, p in pieces do
			p:Destroy()
		end
	end)
end

-- Flat square ring of light spreading over the ground.
function Juice.shockwave(at: Vector3, color: Color3, width: number)
	local p = voxel(1, color, at + Vector3.new(0, 0.4, 0), true)
	p.Size = Vector3.new(1, 0.2, 1)
	p.Transparency = 0.2
	TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(width, 0.2, width), Transparency = 1,
	}):Play()
	task.delay(0.5, p.Destroy, p)
end

-- Column of light behind 32-Bit and 64-Bit pixels.
function Juice.beam(at: Vector3, color: Color3, seconds: number)
	local p = voxel(1, color, at + Vector3.new(0, 60, 4), true)
	p.Size = Vector3.new(0.5, 120, 0.5)
	p.Transparency = 0.35
	TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(9, 120, 1) }):Play()
	task.delay(seconds - 0.3, function()
		TweenService:Create(p, TweenInfo.new(0.3), { Transparency = 1 }):Play()
		task.wait(0.3)
		p:Destroy()
	end)
end

---------------------------------------------------------------- Text and UI
function Juice.floatText(at: Vector3, text: string, color: Color3)
	local anchor = voxel(0.2, color, at, false)
	anchor.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(6, 1.6)
	gui.AlwaysOnTop = true
	gui.Adornee = anchor
	gui.Parent = anchor
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Arcade
	t.TextScaled = true
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.Text = text
	t.Parent = gui
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(anchor, info, { Position = at + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.9, anchor.Destroy, anchor)
end

-- Pops a UI element to `from` scale and springs it back to normal.
function Juice.punch(o: GuiObject, from: number)
	local scale = o:FindFirstChildOfClass("UIScale")
	if not scale then
		-- UIScale grows from the anchor point, so move the anchor to the centre first.
		local shift, size = Vector2.new(0.5, 0.5) - o.AnchorPoint, o.Size
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		o.Position += UDim2.new(size.X.Scale * shift.X, size.X.Offset * shift.X, size.Y.Scale * shift.Y, size.Y.Offset * shift.Y)
		scale = Instance.new("UIScale")
		scale.Parent = o
	end
	local s = scale :: UIScale
	s.Scale = from
	TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function Juice.flash(gui: ScreenGui, color: Color3, strength: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(3, 3)
	f.Position = UDim2.fromScale(-1, -1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 1 - strength
	f.BorderSizePixel = 0
	f.Parent = gui
	TweenService:Create(f, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	task.delay(0.5, f.Destroy, f)
end

return Juice
