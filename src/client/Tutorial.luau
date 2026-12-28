--!strict
-- The first minutes: one instruction at a time, with an arrow on the thing to use next.
-- The server decides when a step is done (Logic.tutorial); this only shows it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Logic = require(Shared:WaitForChild("Logic"))

local Tutorial = {}

export type View = { st: Logic.State?, plot: number, revealing: boolean, aiming: boolean, shopOpen: boolean }
export type Targets = { throw: GuiObject, meter: GuiObject, shop: GuiObject, home: GuiObject, buy: GuiObject }

local YELLOW = Color3.fromRGB(255, 210, 60)
local DARK = Color3.fromRGB(28, 28, 46)
-- Pixels per row of the arrow, which points down.
local ARROW = { 3, 3, 3, 7, 5, 3, 1 }
local ON_PAD = 8 -- studs; the same as the server's training check
local TRAIL = 9

local function part(size: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = YELLOW
	p.Size = size
	p.Parent = parent
	return p
end

local function flatArrow(): Frame
	local holder = Instance.new("Frame")
	holder.Name = "TutorialArrow"
	holder.Size = UDim2.fromOffset(49, 49)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 20
	for layer = 0, 1 do -- a dark edge first, so it shows on any background
		for i, width in ARROW do
			local edge = if layer == 0 then 3 else 0
			local f = Instance.new("Frame")
			f.BorderSizePixel = 0
			f.BackgroundColor3 = if layer == 0 then Color3.new(0, 0, 0) else YELLOW
			f.Size = UDim2.fromOffset(width * 7 + edge * 2, 7 + edge * 2)
			f.Position = UDim2.fromOffset((7 - width) / 2 * 7 - edge, (i - 1) * 7 - edge)
			f.ZIndex = 20 + layer
			f.Parent = holder
		end
	end
	return holder
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function Tutorial.start(gui: ScreenGui, targets: Targets, look: () -> View)
	local box = Instance.new("Frame")
	box.Name = "Tutorial"
	box.Size = UDim2.fromOffset(600, 66)
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 76)
	box.BackgroundColor3 = DARK
	box.BorderSizePixel = 0
	box.Visible = false
	box.Parent = gui
	-- The interface shrinks on small screens; this text has to stay readable there.
	local bigger = Instance.new("UIScale")
	bigger.Parent = box
	local screenScale = gui:FindFirstChildOfClass("UIScale")
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = YELLOW
	stroke.Parent = box
	local function text(size: UDim2, at: UDim2, textSize: number, color: Color3): TextLabel
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.Arcade
		t.Size = size
		t.Position = at
		t.TextSize = textSize
		t.TextColor3 = color
		t.TextWrapped = true
		t.TextStrokeTransparency = 0.3
		t.Parent = box
		return t
	end
	local count = text(UDim2.new(0, 76, 1, 0), UDim2.new(), 24, YELLOW)
	local words = text(UDim2.new(1, -92, 1, 0), UDim2.fromOffset(80, 0), 21, Color3.new(1, 1, 1))

	local arrow = flatArrow()
	-- side: where the arrow sits, seen from the thing it points at
	local function point(at: GuiObject?, side: string?)
		arrow.Parent = at
		if at then
			local bob = 8 + math.abs(math.sin(os.clock() * 5)) * 12
			if side == "right" then
				arrow.Rotation = 90
				arrow.AnchorPoint = Vector2.new(0, 0.5)
				arrow.Position = UDim2.new(1, bob, 0.5, 0)
			elseif side == "left" then
				arrow.Rotation = -90
				arrow.AnchorPoint = Vector2.new(1, 0.5)
				arrow.Position = UDim2.new(0, -bob, 0.5, 0)
			else
				arrow.Rotation = 0
				arrow.AnchorPoint = Vector2.new(0.5, 1)
				arrow.Position = UDim2.new(0.5, 0, 0, -bob)
			end
		end
	end

	-- In the world: a big arrow over the pad, and pixels running from the player to it.
	local guide = Instance.new("Folder")
	guide.Name = "TutorialGuide"
	local sign = Instance.new("Model")
	for i, width in ARROW do
		part(Vector3.new(width, 1, 1), sign).CFrame = CFrame.new(0, 4 - i, 0)
	end
	sign.WorldPivot = CFrame.new()
	sign.Parent = guide
	local trail: { Part } = {}
	for i = 1, TRAIL do
		trail[i] = part(Vector3.new(0.9, 0.2, 0.9), guide)
	end
	local function lead(from: Vector3?, pad: Vector3?)
		guide.Parent = if from and pad then workspace else nil
		if from and pad then
			local now = os.clock()
			sign:PivotTo(CFrame.new(pad + Vector3.new(0, 16 + math.sin(now * 4), 0)) * CFrame.Angles(0, now * 2, 0))
			local a, b = Vector3.new(from.X, pad.Y, from.Z), pad
			for i, p in trail do
				p.CFrame = CFrame.lookAlong(a:Lerp(b, (i - 1 + now * 2 % 1) / TRAIL), b - a)
			end
		end
	end

	local shown = -1
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local view = look()
		local st = view.st
		if not st then
			return
		end
		if st.tutorial >= #Config.Tutorial then
			connection:Disconnect()
			box:Destroy()
			arrow:Destroy()
			guide:Destroy()
			return
		end
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local at = if root and root:IsA("BasePart") then root.Position else nil
		box.Visible = not view.revealing
		bigger.Scale = if screenScale then math.clamp(0.75 / screenScale.Scale, 1, 1.45) else 1
		if view.revealing or not at then
			point(nil)
			lead(nil)
			return
		end
		local step = st.tutorial + 1
		if step ~= shown then
			shown = step
			count.Text = step .. "/" .. #Config.Tutorial
		end
		local say = ""
		if step == 1 or step == 5 then
			lead(nil)
			if flatDistance(at, Layout.throwOrigin(view.plot)) > 45 then
				say = "Press HOME to go back to your rack"
				point(targets.home, "right")
			elseif view.aiming then
				say = "Press again when the marker is in the GREEN middle!"
				point(targets.meter)
			else
				say = if step == 1 then "Press THROW to throw your first Bit" else "Throw again! Your Bit flies much further now"
				point(targets.throw)
			end
		elseif step == 3 then
			lead(nil)
			local cost = Config.Trainers[2].cost
			if st.cash < cost then
				say = "Your pixels earn cash! Desk Fan: $" .. Logic.short(math.floor(st.cash)) .. " / $" .. cost
				point(nil)
			elseif view.shopOpen then
				say = "Buy the Desk Fan to gain Power 4 times as fast"
				point(targets.buy, "left")
			else
				say = "Your pixels earned cash! Open the SHOP"
				point(targets.shop, "right")
			end
		else
			point(nil)
			local pad = Layout.trainPad(view.plot) + Vector3.new(0, Tutorial.FLOOR, 0)
			local need = if step == 2 then Config.TUTORIAL_POWER[1] else Config.TUTORIAL_POWER[2]
			if flatDistance(at, pad) < ON_PAD then
				say = "Stay on the pad! POWER " .. math.floor(st.power) .. " / " .. need
				lead(nil)
			else
				say = if step == 2
					then "Your pixel now earns cash. Follow the yellow pixels to the OVERCLOCK pad!"
					else "Back to the OVERCLOCK pad: Power makes you throw further"
				lead(at, pad)
			end
		end
		words.Text = say
	end)
end

Tutorial.FLOOR = 0.7 -- height of the trail above the ground

return Tutorial
