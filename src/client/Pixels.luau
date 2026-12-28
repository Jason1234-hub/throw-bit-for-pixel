--!strict
-- MY PIXELS window: what stands on the rack, what is in the bag, what is spare. And the bag bar on PCs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logic = require(Shared:WaitForChild("Logic"))
local PixelModel = require(Shared:WaitForChild("PixelModel"))
local Sprites = require(Shared:WaitForChild("Sprites"))
local Extras = require(script.Parent:WaitForChild("Extras"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local ActionRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action") :: RemoteEvent

local Pixels = {}
local MAX_SPARES = 40 -- rows; more would only slow phones down
local BAR = 5

local st: Logic.State? = nil
local panel: Frame
local list: ScrollingFrame
local count: TextLabel
local sellSpares: TextButton
local bar: Frame
local shown = ""
local barShown = ""

local function describe(key: string): (string, string, Color3, { species: number, tier: number, finish: number })
	local species, tier, size, finish = Logic.parseKey(key)
	local t = Config.Tiers[tier or 1]
	return Logic.mutationName(size, finish), t.name .. " " .. Sprites.List[species or 1].name, PixelModel.rgb(t.color),
		{ species = species or 1, tier = tier or 1, finish = finish }
end

type Row = { key: string, amount: number }
-- Bag and spares, best first.
local function split(state: Logic.State): ({ Row }, { Row }, { Row })
	local rack, bag, spare = {}, {}, {}
	local used: { [string]: number } = {}
	for _, e in Logic.pen(state) do
		table.insert(rack, { key = e.key, amount = 1 })
		used[e.key] = (used[e.key] or 0) + 1
	end
	for key, owned in state.inv do
		local kept = state.bag[key] or 0
		if kept > 0 then
			table.insert(bag, { key = key, amount = kept })
		end
		local left = owned - kept - (used[key] or 0)
		if left > 0 then
			table.insert(spare, { key = key, amount = left })
		end
	end
	local function better(a: Row, b: Row): boolean
		local x, y = Logic.priceOf(state, a.key), Logic.priceOf(state, b.key)
		return if x ~= y then x > y else a.key < b.key
	end
	table.sort(bag, better)
	table.sort(spare, better)
	return rack, bag, spare
end

local function draw(state: Logic.State)
	local rack, bag, spare = split(state)
	local parts = { tostring(Logic.bonus(state)), tostring(state.slots) }
	for i, group in { rack, bag, spare } do
		table.insert(parts, "|" .. i)
		for _, row in group do
			table.insert(parts, row.key .. "x" .. row.amount)
		end
	end
	local now = table.concat(parts, " ")
	if now == shown then
		return
	end
	shown = now
	list:ClearAllChildren()
	count.Text = "ON YOUR RACK  " .. #rack .. "/" .. state.slots
	local value, spares = Logic.sellValue(state)
	sellSpares.Text = if spares > 0 then "SELL SPARES\n$" .. Logic.short(value) else "NO SPARES"
	sellSpares.BackgroundColor3 = if spares > 0 then Ui.PINK else Ui.GREY
	local y, bonus = 0, Logic.bonus(state)
	local function section(title: string, group: { Row }, kind: string)
		if title ~= "" then
			Ui.label(list, UDim2.fromOffset(620, 30), UDim2.fromOffset(6, y), title, 18, Ui.YELLOW).TextXAlignment = Enum.TextXAlignment.Left
			y += 34
		end
		for i, item in group do
			if i > MAX_SPARES then
				Ui.label(list, UDim2.fromOffset(620, 30), UDim2.fromOffset(6, y), "and " .. #group - MAX_SPARES .. " more kinds", 16, Ui.WHITE)
				y += 34
				break
			end
			local mutation, name, color, look = describe(item.key)
			local row = Ui.frame(list, UDim2.fromOffset(618, 72), UDim2.fromOffset(4, y), Ui.PANEL)
			y += 80
			Extras.drawPixel(Ui.frame(row, UDim2.fromOffset(62, 62), UDim2.fromOffset(5, 5), Ui.DARK), look, Vector2.new(62, 62))
			local title = Ui.label(row, UDim2.fromOffset(280, 44), UDim2.fromOffset(78, 3), (if item.amount > 1 then item.amount .. "x " else "") .. (if mutation ~= "" then mutation .. " " else "") .. name, 17, color)
			title.TextXAlignment = Enum.TextXAlignment.Left
			local income = Ui.label(row, UDim2.fromOffset(280, 22), UDim2.fromOffset(78, 47), "$" .. Logic.short(Logic.priceOf(state, item.key) / Config.SELL_SECONDS) .. "/s", 17, Ui.GREEN)
			income.TextXAlignment = Enum.TextXAlignment.Left
			local function act(x: number, width: number, text: string, tint: Color3, action: string)
				Ui.button(row, UDim2.fromOffset(width, 54), UDim2.fromOffset(x, 9), text, tint, function()
					ActionRemote:FireServer(action, item.key)
				end).TextSize = 16
			end
			if kind == "rack" then
				act(376, 116, "PICK UP", Ui.BLUE, "pickup")
			elseif kind == "bag" then
				act(376, 116, "PLACE", Ui.BLUE, "place")
			else
				act(364, 60, "KEEP", Color3.fromRGB(110, 60, 200), "pickup")
				act(430, 66, "PLACE", Ui.BLUE, "place")
			end
			-- Anything worth keeping asks once more.
			local sure, sell = 0, nil :: TextButton?
			local price = "SELL\n$" .. Logic.short(Logic.priceOf(state, item.key))
			local careful = kind ~= "spare" or mutation ~= "" or look.tier >= 5
			local b = Ui.button(row, UDim2.fromOffset(108, 54), UDim2.fromOffset(502, 9), price, Ui.PINK, function()
				if careful and os.clock() > sure then
					sure = os.clock() + 3;
					(sell :: TextButton).Text = "SURE?"
					task.delay(3, function()
						(sell :: TextButton).Text = price
					end)
				else
					ActionRemote:FireServer("sellOne", item.key)
				end
			end)
			b.TextSize = 16
			sell = b
		end
	end
	section("", rack, "rack")
	if #rack == 0 then
		Ui.label(list, UDim2.fromOffset(600, 60), UDim2.fromOffset(10, 90), "Throw a Bit to catch your first pixel!", 22, Ui.WHITE)
	end
	if #bag > 0 then
		section("IN YOUR BAG  (never sold with the spares)", bag, "bag")
	end
	if #spare > 0 then
		section("SPARES", spare, "spare")
	end
end

local function drawBar(state: Logic.State)
	local _, bag = split(state)
	local now = tostring(Logic.bonus(state))
	for i, row in bag do
		if i <= BAR then
			now ..= " " .. row.key .. "x" .. row.amount
		end
	end
	if now == barShown then
		return
	end
	barShown = now
	bar:ClearAllChildren()
	bar.Visible = #bag > 0
	for i = 1, math.min(BAR, #bag) do
		local key = bag[i].key
		local mutation, _, color, look = describe(key)
		local slot = Ui.button(bar, UDim2.fromOffset(66, 76), UDim2.new(1, -(math.min(BAR, #bag) - i + 1) * 72, 0, 0), "", Ui.DARK, function()
			ActionRemote:FireServer("place", key)
		end)
		Extras.drawPixel(slot, look, Vector2.new(66, 60))
		Ui.label(slot, UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 60), "$" .. Logic.short(Logic.priceOf(state, key) / Config.SELL_SECONDS) .. "/s", 11, Ui.GREEN)
		if mutation ~= "" then
			Ui.label(slot, UDim2.fromOffset(66, 12), UDim2.fromOffset(0, -6), mutation, 10, Ui.YELLOW)
		end
		Ui.label(slot, UDim2.fromOffset(18, 16), UDim2.fromOffset(2, 4), if bag[i].amount > 1 then "x" .. bag[i].amount else "", 12, color)
	end
end

function Pixels.start(shell: Extras.Shell)
	panel = shell.panel("MY PIXELS")
	count = Ui.label(panel, UDim2.fromOffset(620, 24), UDim2.fromOffset(18, 48), "", 19, Ui.GREEN)
	count.TextXAlignment = Enum.TextXAlignment.Left
	list = Ui.scroller(panel, UDim2.fromOffset(640, 324), UDim2.fromOffset(12, 78))
	Ui.button(panel, UDim2.fromOffset(410, 56), UDim2.fromOffset(15, 412), "EQUIP BEST", Color3.fromRGB(245, 160, 40), function()
		ActionRemote:FireServer("best")
	end).TextSize = 30
	sellSpares = Ui.button(panel, UDim2.fromOffset(208, 56), UDim2.fromOffset(437, 412), "", Ui.PINK, function()
		ActionRemote:FireServer("sell")
	end)
	sellSpares.TextSize = 17
	Ui.iconButton(shell.gui, UDim2.new(1, -98, 0.5, -150), "pixels", "PIXELS", Color3.fromRGB(200, 60, 120), function()
		if st then
			draw(st)
		end
		shell.toggle(panel)
	end)
	bar = Ui.frame(shell.gui, UDim2.fromOffset(BAR * 72, 80), UDim2.new(1, -BAR * 72 - 8, 1, -92), Ui.DARK)
	bar.BackgroundTransparency = 1
	bar.Visible = false
end

function Pixels.update(state: Logic.State)
	st = state
	if panel.Visible then
		draw(state)
	end
	if not UserInputService.TouchEnabled then -- phones have the jump button there
		drawBar(state)
	end
end

return Pixels
