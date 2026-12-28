--!strict
-- Interface pieces every window is made of, and the pixel icons.
local Juice = require(script.Parent:WaitForChild("Juice"))

local Ui = {}

Ui.DARK = Color3.fromRGB(28, 28, 46)
Ui.PANEL = Color3.fromRGB(44, 44, 70)
Ui.WHITE = Color3.new(1, 1, 1)
Ui.GREEN = Color3.fromRGB(80, 220, 110)
Ui.YELLOW = Color3.fromRGB(255, 210, 60)
Ui.PINK = Color3.fromRGB(255, 85, 150)
Ui.BLUE = Color3.fromRGB(80, 150, 255)
Ui.GREY = Color3.fromRGB(110, 110, 125)

function Ui.frame(parent: Instance, size: UDim2, pos: UDim2, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

function Ui.outline(o: GuiObject, thickness: number, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or Color3.new(0, 0, 0)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
end

function Ui.label(parent: Instance, size: UDim2, pos: UDim2, text: string, textSize: number, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = size
	t.Position = pos
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Arcade
	t.TextSize = textSize
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.3
	t.TextWrapped = true
	t.Text = text
	t.Parent = parent
	return t
end

function Ui.button(parent: Instance, size: UDim2, pos: UDim2, text: string, color: Color3, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Font = Enum.Font.Arcade
	b.TextSize = 22
	b.TextColor3 = Ui.WHITE
	b.TextStrokeTransparency = 0.3
	b.TextWrapped = true
	b.Text = text
	b.Parent = parent
	Ui.outline(b, 3)
	b.Activated:Connect(function()
		Juice.punch(b, 0.85)
		onClick()
	end)
	return b
end

function Ui.scroller(parent: Instance, size: UDim2, pos: UDim2): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.Size = size
	s.Position = pos
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 8
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.CanvasSize = UDim2.new()
	s.Parent = parent
	return s
end

local INK: { [string]: Color3 } = {
	w = Color3.fromRGB(250, 250, 255), k = Color3.fromRGB(30, 26, 44), y = Color3.fromRGB(255, 205, 60),
	o = Color3.fromRGB(240, 140, 40), g = Color3.fromRGB(70, 210, 100), d = Color3.fromRGB(30, 130, 70),
	b = Color3.fromRGB(90, 190, 255), r = Color3.fromRGB(240, 70, 80), p = Color3.fromRGB(180, 100, 255),
	s = Color3.fromRGB(250, 195, 150),
}
local ICONS: { [string]: { string } } = {
	shop = { "..kkkk..", ".k....k.", "wwwwwwww", "wrwrwrww", ".wrwrwr.", ".wwwwww.", "..k..k..", "..k..k.." },
	index = { "bbbbbbb.", "bwwwwwbk", "bwkkkwbk", "bwwwwwbk", "bwkkwwbk", "bwwwwwbk", "bbbbbbbk", ".kkkkkkk" },
	sell = { "..yyyy..", ".ykkkky.", "yykyyyyy", "yykkkkyy", "yyyyykyy", ".ykkkky.", "..yyyy..", "........" },
	fuse = { "b......r", ".b....r.", "..b..r..", "...yy...", "..yyyy..", "..yyyy..", "...yy...", "...pp..." },
	home = { "...rr...", "..rrrr..", ".rrrrrr.", "rrrrrrrr", ".wwwwww.", ".wwkkww.", ".wbkkww.", ".wwkkww." },
	reboot = { "..gggg.g", ".g....gg", "g....ggg", "g.......", ".......g", "ggg....g", "gg....g.", "g.gggg.." },
	daily = { "..r..r..", "...rr...", "wwwrrwww", "wwwrrwww", "rrrrrrrr", "wwwrrwww", "wwwrrwww", "wwwrrwww" },
	store = { "..gggg..", ".gwwwwg.", "gwwggwwg", "gwgddgwg", "gwgddgwg", "gwwggwwg", ".gwwwwg.", "..gggg.." },
	friends = { ".ss.....", ".ss..ss.", ".....ss.", "bbb.....", "bbb.rrrr", "bbb.rrrr", "k.k.k..k", "k.k.k..k" },
	pixels = { ".g....g.", "gggggggg", "gkggggkg", "gggggggg", "ggkkkkgg", ".gggggg.", ".gg..gg.", "........" },
	luck = { ".gg.gg..", "ggggggg.", "ggggggg.", ".ggggg..", "ggggggg.", "ggggggg.", ".gg.gg.d", "......d." },
}

function Ui.icon(parent: Instance, name: string, pixel: number, pos: UDim2): Frame
	local holder = Ui.frame(parent, UDim2.fromOffset(pixel * 8, pixel * 8), pos, Ui.DARK)
	holder.BackgroundTransparency = 1
	for y, row in ICONS[name] do
		local x = 1
		while x <= #row do
			local ch, width = string.sub(row, x, x), 1
			while x + width <= #row and string.sub(row, x + width, x + width) == ch do
				width += 1
			end
			if ch ~= "." then
				Ui.frame(holder, UDim2.fromOffset(width * pixel, pixel), UDim2.fromOffset((x - 1) * pixel, (y - 1) * pixel), INK[ch])
			end
			x += width
		end
	end
	return holder
end

-- Square button with a picture and a word under it.
function Ui.iconButton(parent: Instance, pos: UDim2, icon: string, text: string, color: Color3, onClick: () -> ()): TextButton
	local b = Ui.button(parent, UDim2.fromOffset(84, 84), pos, text, color, onClick)
	b.TextSize = 17
	b.TextYAlignment = Enum.TextYAlignment.Bottom
	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = b
	Ui.icon(b, icon, 5, UDim2.new(0.5, -20, 0, 6))
	return b
end

function Ui.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 3600 then
		return s // 3600 .. "h " .. s % 3600 // 60 .. "m"
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

return Ui
