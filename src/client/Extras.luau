--!strict
-- Windows and small helpers around the main game: Robux store, odds, fuse machine, results,
-- "you can buy this now", Luck Storm, friends, the stalls in the world and the VIP chat tag.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logic = require(Shared:WaitForChild("Logic"))
local PixelModel = require(Shared:WaitForChild("PixelModel"))
local Sprites = require(Shared:WaitForChild("Sprites"))
local Juice = require(script.Parent:WaitForChild("Juice"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local ActionRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action") :: RemoteEvent

local player = Players.LocalPlayer
local Extras = {}

-- What the server tells about this player besides the save.
export type Info = { passes: { [string]: boolean }, auto: boolean, friends: number, restricted: boolean, luck: number }
export type Shell = {
	gui: ScreenGui,
	panel: (string) -> Frame,
	toggle: (Frame) -> (),
	notice: (string) -> (),
	openShop: () -> (),
	busy: () -> boolean, -- a throw is being shown
}

local st: Logic.State? = nil
local info: Info = { passes = {}, auto = false, friends = 0, restricted = true, luck = 1 }
local plot = 0
local shell: Shell

-- 1234567 -> "1,234,567"
function Extras.commas(n: number): string
	local text = string.format("%.0f", n)
	while true do
		local new, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
		text = new
		if count == 0 then
			return text
		end
	end
end

-- Fills box with a drawing. Whole pixel sizes look best; when they would leave the drawing much too small,
-- the edges are rounded instead, so blocks still meet exactly.
local function drawCells(parent: Instance, cells: { Sprites.Cell }, columns: number, rows: number, box: Vector2, colorOf: (Sprites.Cell) -> Color3)
	local px = math.min(box.X / columns, box.Y / rows)
	if math.floor(px) >= px * 0.85 then
		px = math.floor(px)
	end
	local left, top = (box.X - columns * px) // 2, (box.Y - rows * px) // 2
	for _, cell in cells do
		local x, y = math.round((cell.x - 1) * px), math.round((rows - cell.y - cell.height + 1) * px)
		local right, bottom = math.round((cell.x - 1 + cell.width) * px), math.round((rows - cell.y + 1) * px)
		Ui.frame(parent, UDim2.fromOffset(right - x, bottom - y), UDim2.fromOffset(left + x, top + y), colorOf(cell))
	end
end

function Extras.drawPixel(parent: Instance, c: { species: number, tier: number, finish: number }, box: Vector2)
	local cells, columns, rows = Sprites.cells(c.species, c.tier, PixelModel.tallest(c.finish))
	drawCells(parent, cells, columns, rows, box, function(cell)
		return PixelModel.finish(Color3.fromRGB(cell.r, cell.g, cell.b), c.finish, (cell.y + (cell.height - 1) / 2) / rows)
	end)
end

-- The dark shape of a hero that was not found yet.
function Extras.drawShadow(parent: Instance, species: number, tier: number, box: Vector2)
	local cells, columns, rows = Sprites.silhouette(species, tier)
	drawCells(parent, cells, columns, rows, box, function()
		return Color3.new(0, 0, 0)
	end)
end

---------------------------------------------------------------- Odds
local oddsPanel: Frame
local oddsText: TextLabel
local function percent(chance: number): string
	return string.format("%.5g", chance * 100) .. "%"
end
local function oddsLines(): string
	local state = st
	if not state then
		return ""
	end
	local out = {}
	local function add(text: string)
		table.insert(out, text)
	end
	local zone = Logic.zoneAt(Logic.distance(state.power, 1))
	local low, high = info.luck * Logic.flightLuck(0, 1), info.luck * Logic.flightLuck(1, zone)
	local bit = Config.Bits[state.bit]
	add("YOUR LUCK NOW: " .. string.format("%.2f", low) .. "x (BAD throw) to " .. string.format("%.2f", high) .. "x (PERFECT, furthest zone)")
	add("Luck multiplies the weight of 8-Bit and better, and of every mutation. +1 luck is added to the 1.00x you start with. Your " .. bit.name .. " also makes each bit depth " .. bit.luck .. "x as likely as the one below.\n")
	add("BIT DEPTH          BAD  /  PERFECT")
	local a, b = Logic.odds(bit.luck, low), Logic.odds(bit.luck, high)
	for i, tier in Config.Tiers do
		add(tier.name .. ":  " .. percent(a[i]) .. "  /  " .. percent(b[i]))
	end
	for _, group in { { "SIZE", Config.Sizes }, { "FINISH", Config.Finishes } } do
		local list = group[2] :: { Config.Mutation }
		local storm = (Logic.event(os.time()))
		add("\n" .. group[1] :: string .. "          BAD  /  PERFECT")
		local x, y = Logic.mutationOdds(list, low, storm), Logic.mutationOdds(list, high, storm)
		add("None:  " .. percent(x[0]) .. "  /  " .. percent(y[0]))
		for i, m in list do
			add(m.name .. " (" .. m.mult .. "x cash):  " .. percent(x[i]) .. "  /  " .. percent(y[i]) .. (if m.storm then "  (only during a Luck Storm)" else ""))
		end
	end
	add("\nHEROES (in the zone you hit)")
	for z, data in Config.Zones do
		local total, names = 0, {}
		for _, sp in Sprites.List do
			if sp.zone == z then
				table.insert(names, sp.name)
				total += Config.SPECIES_CHANCE[#names]
			end
		end
		for i, name in names do
			names[i] = name .. " " .. percent(Config.SPECIES_CHANCE[i] / total)
		end
		add(data.name .. ": " .. table.concat(names, ", "))
	end
	local species = Logic.eggSpecies(state)
	local names = {}
	for _, id in species do
		table.insert(names, Sprites.List[id].name)
	end
	for _, egg in { { "PIXEL EGG", "pixel" }, { "PRISM EGG (always PRISM)", "prism" } } do
		add("\n" .. egg[1])
		for i, chance in Config.Eggs[egg[2]].odds do
			if chance > 0 then
				add(Config.Tiers[i].name .. ":  " .. percent(chance))
			end
		end
	end
	add("\nEGG HEROES. Odds for each one listed: " .. percent(1 / #species))
	add(table.concat(names, ", "))
	add("\nMUTATION RE-ROLL (you keep the better one)")
	for _, option in Logic.rerollOdds() do
		add(Logic.mutationName(option.size, option.finish) .. ":  " .. percent(option.chance))
	end
	add("\nProbabilities are rounded; the total shown may not be exactly 100%.")
	return table.concat(out, "\n")
end
function Extras.showOdds()
	oddsText.Text = oddsLines()
	if not oddsPanel.Visible then
		shell.toggle(oddsPanel)
	end
end

---------------------------------------------------------------- Robux store
type Card = { button: TextButton, holder: Frame, key: string, pass: boolean, random: boolean, price: string }
local storePanel: Frame
local storeButton: TextButton
local cards: { Card } = {}
local worthText: { { label: TextLabel, product: Config.Product } } = {}

local function forSale(id: number, random: boolean?): boolean
	return id ~= 0 and not (random and info.restricted)
end
local function buildStore()
	storePanel = shell.panel("STORE")
	local list = Ui.scroller(storePanel, UDim2.fromOffset(642, 420), UDim2.fromOffset(12, 52))
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(306, 116)
	grid.CellPadding = UDim2.fromOffset(9, 9)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list
	local function card(item: any, pass: boolean)
		if item.id == 0 or item.key == "reroll" then
			return
		end
		local color = PixelModel.rgb(item.color)
		local holder = Ui.frame(list, UDim2.new(), UDim2.new(), color:Lerp(Ui.DARK, 0.35))
		holder.LayoutOrder = #cards
		Ui.outline(holder, 3, color:Lerp(Ui.WHITE, 0.3))
		Ui.label(holder, UDim2.new(1, -12, 0, 28), UDim2.fromOffset(6, 4), item.name, 19, Ui.WHITE)
		local text = Ui.label(holder, UDim2.new(1, -16, 0, 36), UDim2.fromOffset(8, 32), item.text, 14, Color3.fromRGB(235, 235, 250))
		local random = item.random == true
		if item.reward then
			table.insert(worthText, { label = text, product = item })
		end
		if random then
			Ui.button(holder, UDim2.fromOffset(74, 32), UDim2.new(0, 8, 1, -40), "ODDS", Ui.DARK, Extras.showOdds).TextSize = 15
		end
		local buy = Ui.button(holder, UDim2.new(1, if random then -98 else -16, 0, 32), UDim2.new(0, if random then 90 else 8, 1, -40), "BUY", Ui.GREEN, function()
			if pass and info.passes[item.key] then
				return
			elseif pass then
				MarketplaceService:PromptGamePassPurchase(player, item.id)
			else
				MarketplaceService:PromptProductPurchase(player, item.id)
			end
		end)
		buy.TextSize = 19
		local entry: Card = { button = buy, holder = holder, key = item.key, pass = pass, random = random, price = "BUY" }
		table.insert(cards, entry)
		task.spawn(function() -- the real price, which can differ by region
			local ok, details = pcall(function()
				return MarketplaceService:GetProductInfo(item.id, if pass then Enum.InfoType.GamePass else Enum.InfoType.Product)
			end)
			if ok and details and details.PriceInRobux then
				entry.price = "R$ " .. details.PriceInRobux
			end
		end)
	end
	for _, pass in Config.Passes do
		card(pass, true)
	end
	for _, product in Config.Products do
		card(product, false)
	end
end
local function drawStore(state: Logic.State)
	local any = false
	for _, c in cards do
		c.holder.Visible = not (c.random and info.restricted)
		any = any or c.holder.Visible
		local owned = c.pass and info.passes[c.key]
		c.button.Text = if owned then "OWNED" else c.price
		c.button.BackgroundColor3 = if owned then Ui.GREY else Ui.GREEN
	end
	for _, w in worthText do
		local cash, power = Logic.rewardWorth(state, w.product.reward :: Config.Reward)
		w.label.Text = w.product.text .. "\n" .. (if power > 0 then "+" .. Logic.short(power) .. " POWER" else "+$" .. Logic.short(cash))
	end
	storeButton.Visible = any
end

---------------------------------------------------------------- What came out of an egg, a fusion or a re-roll
local resultPanel: Frame
local resultTitle: TextLabel
local resultBox: Frame
function Extras.showCatches(title: string, list: { Logic.Catch })
	resultBox:ClearAllChildren()
	resultTitle.Text = title
	for i, c in list do
		local card = Ui.frame(resultBox, UDim2.fromOffset(196, 300), UDim2.new(0.5, (i - 1 - #list / 2) * 206 + 5, 0, 0), Ui.PANEL)
		local color = PixelModel.rgb(Config.Tiers[c.tier].color)
		Ui.outline(card, 4, color)
		Extras.drawPixel(card, c, Vector2.new(196, 170))
		Ui.label(card, UDim2.new(1, -8, 0, 24), UDim2.fromOffset(4, 176), Logic.mutationName(c.size, c.finish), 19, Ui.YELLOW)
		Ui.label(card, UDim2.new(1, -8, 0, 44), UDim2.fromOffset(4, 200), Config.Tiers[c.tier].name .. "\n" .. Sprites.List[c.species].name, 18, color)
		local bonus = if st then Logic.bonus(st) else 1
		Ui.label(card, UDim2.new(1, -8, 0, 24), UDim2.fromOffset(4, 248), "$" .. Logic.short(Logic.incomeOf(c.species, c.tier, c.size, c.finish) * bonus) .. "/s", 20, Ui.GREEN)
		if c.isNew then
			local tag = Ui.label(card, UDim2.fromOffset(70, 28), UDim2.new(1, -52, 0, -10), "NEW!", 20, Ui.WHITE)
			tag.BackgroundTransparency = 0
			tag.BackgroundColor3 = Color3.fromRGB(245, 150, 30)
			tag.Rotation = 10
			tag.ZIndex = 3
		end
		task.delay((i - 1) * 0.25, function()
			Juice.punch(card, 0.3)
			Sfx.play("pop")
			Sfx.jingle({ c.tier, c.tier + 4, c.tier + 7 }, 0.07, 0.7)
		end)
	end
	if not resultPanel.Visible then
		shell.toggle(resultPanel)
	end
end

---------------------------------------------------------------- Fuse machine
local fusePanel: Frame
local fuseList: ScrollingFrame
local fuseShown = ""
local function drawFuse(state: Logic.State)
	local keys = Logic.fusable(state)
	local shown = ""
	for _, key in keys do
		shown ..= key .. "=" .. state.inv[key] .. " "
	end
	if shown == fuseShown and #fuseList:GetChildren() > 0 then
		return
	end
	fuseShown = shown
	fuseList:ClearAllChildren()
	if #keys == 0 then
		Ui.label(fuseList, UDim2.fromOffset(600, 80), UDim2.fromOffset(10, 120), "Nothing to fuse yet. Catch " .. Config.FUSE_COUNT .. " of the same pixel first!", 22, Ui.WHITE)
	end
	for i = 1, math.min(#keys, 30) do
		local key = keys[i]
		local species, tier, size, finish = Logic.parseKey(key)
		if not species or not tier then
			continue
		end
		local row = Ui.frame(fuseList, UDim2.fromOffset(618, 78), UDim2.fromOffset(2, (i - 1) * 86), Ui.PANEL)
		local bonus = Logic.bonus(state)
		for side = 0, 1 do
			local t = tier + side
			local spot = Ui.frame(row, UDim2.fromOffset(66, 66), UDim2.fromOffset(8 + side * 230, 6), Ui.DARK)
			Extras.drawPixel(spot, { species = species, tier = t, finish = finish }, Vector2.new(66, 66))
			local mutation = Logic.mutationName(size, finish)
			Ui.label(
				row, UDim2.fromOffset(142, 70), UDim2.fromOffset(80 + side * 230, 4),
				(if side == 0 then Config.FUSE_COUNT .. "x " else "") .. (if mutation ~= "" then mutation .. " " else "") .. Config.Tiers[t].name
					.. "\n$" .. Logic.short(Logic.incomeOf(species, t, size, finish) * bonus) .. "/s",
				15, PixelModel.rgb(Config.Tiers[t].color)
			)
		end
		Ui.label(row, UDim2.fromOffset(24, 40), UDim2.fromOffset(216, 18), ">", 30, Ui.YELLOW)
		Ui.button(row, UDim2.fromOffset(136, 56), UDim2.fromOffset(472, 11), "FUSE\nown " .. state.inv[key], Ui.GREEN, function()
			ActionRemote:FireServer("fuse", key)
		end).TextSize = 17
	end
end
function Extras.openFuse()
	Extras.refreshFuse()
	shell.toggle(fusePanel)
end

---------------------------------------------------------------- Small things on the screen
local popup: Frame
local popupTitle: TextLabel
local popupPrice: TextLabel
local popupId = 0
local popupWanted, aiming = false, false
local function checkUnlocks(before: Logic.State, now: Logic.State)
	for _, kind in { "bit", "trainer" } do
		local cost = Logic.nextCost(now, kind)
		if cost and before.bit == now.bit and before.trainer == now.trainer and before.cash < cost and now.cash >= cost then
			popupId += 1
			local mine = popupId
			popupTitle.Text = if kind == "bit" then Config.Bits[now.bit + 1].name else Config.Trainers[now.trainer + 1].name
			popupPrice.Text = "$" .. Logic.short(cost)
			popupWanted = true
			popup.Visible = not aiming
			Juice.punch(popup, 0.6)
			Sfx.jingle({ 0, 7 }, 0.08, 0.6)
			task.delay(7, function()
				if popupId == mine then
					Extras.hidePopup()
				end
			end)
		end
	end
end
function Extras.hidePopup()
	popupWanted = false
	popup.Visible = false
end
-- The popup would cover the top of the throw meter.
function Extras.setAiming(on: boolean)
	aiming = on
	popup.Visible = popupWanted and not on
end

-- Shows very lucky catches of anyone on the server, one after the other.
local banner: Frame
local bannerWho: TextLabel
local bannerWhat: TextLabel
local bannerChance: TextLabel
local lucky: { { who: string, catch: Logic.Catch } } = {}
function Extras.lucky(who: string, catch: Logic.Catch)
	if #lucky < 4 then
		table.insert(lucky, { who = who, catch = catch })
	end
end
local function showLucky()
	while true do
		local item = lucky[1]
		if item and not aiming and not popup.Visible and not shell.busy() then
			table.remove(lucky, 1)
			local c = item.catch
			local mutation = Logic.mutationName(c.size, c.finish)
			bannerWho.Text = item.who .. " CAUGHT"
			bannerWhat.Text = (if mutation ~= "" then mutation .. " " else "") .. Config.Tiers[c.tier].name .. " " .. Sprites.List[c.species].name
			bannerWhat.TextColor3 = PixelModel.rgb((Config.Finishes[c.finish] or Config.Sizes[c.size] or Config.Tiers[c.tier] :: any).color)
			bannerChance.Text = "1 IN " .. Logic.short(math.floor(1 / c.chance + 0.5))
			banner.Visible = true
			Juice.punch(banner, 0.5)
			Sfx.jingle({ 12, 9, 12, 16 }, 0.09, 0.6)
			local ends = os.clock() + 5
			while os.clock() < ends and not aiming and not shell.busy() do
				task.wait(0.1)
			end
			banner.Visible = false
		end
		task.wait(0.3)
	end
end

local reroll: Frame? = nil
local rerollId = 0
-- Offers a new mutation for the pixel that was just caught.
function Extras.offerReroll(on: boolean)
	local offer = reroll
	if not offer then
		return
	end
	rerollId += 1
	local mine = rerollId
	offer.Visible = on and not info.restricted
	if on then
		task.delay(9, function()
			if rerollId == mine then
				offer.Visible = false
			end
		end)
	end
end

local function invite()
	local ok, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if ok and can then
		pcall(function()
			SocialService:PromptGameInvite(player)
		end)
	else
		shell.notice("Invites do not work on this device right now")
	end
end

local stormOn = false
local chips: { storm: TextLabel, server: TextLabel }
local function everySecond()
	local now = os.time()
	local on, left = Logic.event(now)
	chips.storm.Text = if on then "LUCK STORM! +1 LUCK " .. Ui.clock(left) else "LUCK STORM IN " .. Ui.clock(left)
	chips.storm.BackgroundColor3 = if on then Color3.fromRGB(40, 150, 80) else Ui.DARK
	if on and not stormOn then
		shell.notice("LUCK STORM! +1 LUCK FOR EVERYONE")
		Juice.punch(chips.storm, 1.5)
		Sfx.jingle({ 0, 4, 7, 12 }, 0.08, 0.7)
	end
	stormOn = on
	local serverLeft = ((workspace:GetAttribute("ServerLuck") :: number?) or 0) - now
	chips.server.Visible = serverLeft > 0
	chips.server.Text = "SERVER LUCK +1  " .. Ui.clock(serverLeft)
	local state = st
	local map = workspace:FindFirstChild("Map")
	local sign = if map then map:FindFirstChild("Chest" .. plot, true) else nil
	if state and sign and sign:IsA("TextLabel") then
		sign.Text = if now >= state.chestAt then "FREE CHEST\nReady to open!" else "FREE CHEST\n" .. Ui.clock(state.chestAt - now)
	end
end
-- Green bits rain down around the camera during the storm.
local function rain()
	local camera = workspace.CurrentCamera
	if stormOn and camera then
		local at = camera.CFrame * Vector3.new(math.random(-22, 22), 0, -math.random(14, 40))
		Juice.burst(Vector3.new(at.X, math.max(at.Y, 4) + 12, at.Z), { Ui.GREEN, Color3.fromRGB(190, 255, 120) }, 1, 3, 0.5, true)
	end
end

local function setPlot(new: number)
	plot = new
	local map = workspace:WaitForChild("Map")
	for _, d in map:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			d.Enabled = d:GetAttribute("Plot") == new -- only the stalls on your own plot
		end
	end
end

---------------------------------------------------------------- Start
function Extras.start(with: Shell)
	shell = with
	local gui = with.gui
	oddsPanel = with.panel("ODDS")
	local scroll = Ui.scroller(oddsPanel, UDim2.fromOffset(640, 416), UDim2.fromOffset(12, 54))
	oddsText = Ui.label(scroll, UDim2.fromOffset(616, 0), UDim2.fromOffset(4, 0), "", 16, Ui.WHITE)
	oddsText.AutomaticSize = Enum.AutomaticSize.Y
	oddsText.TextXAlignment = Enum.TextXAlignment.Left
	oddsText.TextYAlignment = Enum.TextYAlignment.Top
	buildStore()

	resultPanel = with.panel("")
	resultTitle = Ui.label(resultPanel, UDim2.new(1, -110, 0, 40), UDim2.fromOffset(55, 6), "", 22, Ui.YELLOW)
	resultBox = Ui.frame(resultPanel, UDim2.new(1, -20, 0, 310), UDim2.fromOffset(10, 66), Ui.DARK)
	Ui.button(resultPanel, UDim2.fromOffset(200, 54), UDim2.new(0.5, -100, 1, -70), "NICE!", Ui.GREEN, function()
		shell.toggle(resultPanel)
	end)

	fusePanel = with.panel("FUSE")
	Ui.label(fusePanel, UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 48), Config.FUSE_COUNT .. " of the same pixel become 1 of the next bit depth", 16, Ui.WHITE)
	fuseList = Ui.scroller(fusePanel, UDim2.fromOffset(640, 390), UDim2.fromOffset(12, 80))

	storeButton = Ui.iconButton(gui, UDim2.new(1, -188, 0.5, -150), "store", "STORE", Color3.fromRGB(30, 110, 70), function()
		shell.toggle(storePanel)
	end)
	storeButton.Visible = false
	Ui.iconButton(gui, UDim2.new(1, -98, 0.5, 30), "friends", "INVITE\n+" .. Config.FRIEND_BONUS * 100 .. "% CASH", Ui.PANEL, invite).TextSize = 14

	popup = Ui.frame(gui, UDim2.fromOffset(400, 86), UDim2.new(0.5, -200, 0, 130), Ui.DARK)
	popup.Visible = false
	popup.ZIndex = 4
	Ui.outline(popup, 3, Ui.PINK)
	Ui.label(popup, UDim2.fromOffset(250, 22), UDim2.fromOffset(8, 6), "YOU CAN NOW BUY", 15, Ui.WHITE)
	popupTitle = Ui.label(popup, UDim2.fromOffset(250, 28), UDim2.fromOffset(8, 28), "", 22, Ui.YELLOW)
	popupPrice = Ui.label(popup, UDim2.fromOffset(250, 24), UDim2.fromOffset(8, 56), "", 19, Ui.GREEN)
	Ui.button(popup, UDim2.fromOffset(118, 52), UDim2.fromOffset(268, 17), "SHOP", Ui.GREEN, function()
		Extras.hidePopup()
		shell.openShop()
	end)

	banner = Ui.frame(gui, UDim2.fromOffset(520, 108), UDim2.new(0.5, -260, 0, 128), Color3.fromRGB(28, 120, 80))
	banner.Visible = false
	banner.ZIndex = 4
	Ui.outline(banner, 4, Color3.fromRGB(110, 255, 150))
	Ui.icon(banner, "luck", 11, UDim2.fromOffset(8, 10))
	bannerWho = Ui.label(banner, UDim2.fromOffset(400, 24), UDim2.fromOffset(108, 8), "", 18, Ui.WHITE)
	bannerWhat = Ui.label(Ui.frame(banner, UDim2.fromOffset(400, 38), UDim2.fromOffset(108, 34), Ui.DARK), UDim2.fromScale(1, 1), UDim2.new(), "", 21, Ui.WHITE)
	bannerChance = Ui.label(banner, UDim2.fromOffset(400, 28), UDim2.fromOffset(108, 76), "", 24, Ui.YELLOW)
	local tag = Ui.label(banner, UDim2.fromOffset(150, 30), UDim2.new(1, -110, 0, -18), "INSANE LUCK!", 17, Ui.WHITE)
	tag.BackgroundTransparency = 0
	tag.BackgroundColor3 = Color3.fromRGB(30, 170, 200)
	tag.Rotation = 6
	tag.ZIndex = 3
	Ui.outline(tag, 3)
	task.spawn(showLucky)

	for _, product in Config.Products do
		if product.key == "reroll" and product.id ~= 0 then
			local offer = Ui.frame(gui, UDim2.fromOffset(400, 46), UDim2.new(0.5, -200, 1, -160), Ui.DARK)
			offer.BackgroundTransparency = 1
			offer.Visible = false
			local buy = Ui.button(offer, UDim2.fromOffset(300, 46), UDim2.new(), "RE-ROLL MUTATION", PixelModel.rgb(product.color), function()
				MarketplaceService:PromptProductPurchase(player, product.id)
			end)
			buy.TextSize = 18
			task.spawn(function()
				local ok, details = pcall(function()
					return MarketplaceService:GetProductInfo(product.id, Enum.InfoType.Product)
				end)
				if ok and details and details.PriceInRobux then
					buy.Text = "RE-ROLL MUTATION  R$ " .. details.PriceInRobux
				end
			end)
			Ui.button(offer, UDim2.fromOffset(88, 46), UDim2.fromOffset(312, 0), "ODDS", Ui.DARK, Extras.showOdds).TextSize = 18
			reroll = offer
		end
	end

	local function chip(y: number, color: Color3): TextLabel
		local t = Ui.label(gui, UDim2.fromOffset(250, 30), UDim2.new(1, -264, 0, y), "", 15, Ui.WHITE)
		t.BackgroundTransparency = 0.15
		t.BackgroundColor3 = color
		Ui.outline(t, 2)
		return t
	end
	chips = { storm = chip(10, Ui.DARK), server = chip(46, Color3.fromRGB(40, 150, 80)) }
	task.spawn(function()
		while true do
			everySecond()
			for _ = 1, 8 do
				task.wait(0.125)
				rain()
			end
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local kind = prompt:GetAttribute("Kind")
		if prompt:GetAttribute("Plot") ~= plot then
			return
		elseif kind == "fuse" then
			Extras.openFuse()
		elseif kind == "shop" then
			shell.openShop()
		elseif kind == "sell" or kind == "chest" then
			ActionRemote:FireServer(kind)
		end
	end)

	pcall(function()
		TextChatService.OnIncomingMessage = function(message: TextChatMessage)
			local from = if message.TextSource then Players:GetPlayerByUserId(message.TextSource.UserId) else nil
			local look = Instance.new("TextChatMessageProperties")
			if from and from:GetAttribute("VIP") then
				look.PrefixText = "<font color='#FFC83C'>[VIP]</font> " .. message.PrefixText
			end
			return look
		end
	end)
end

function Extras.update(state: Logic.State, with: Info, newPlot: number)
	local before = st
	st, info = state, with
	if newPlot ~= plot then
		task.spawn(setPlot, newPlot)
	end
	drawStore(state)
	if fusePanel.Visible then
		drawFuse(state)
	end
	if oddsPanel.Visible then
		oddsText.Text = oddsLines()
	end
	if before and state.tutorial >= #Config.Tutorial then
		checkUnlocks(before, state)
	end
end
function Extras.refreshFuse()
	if st then
		drawFuse(st)
	end
end
function Extras.luck(): number
	return info.luck
end
function Extras.forSale(key: string): number? -- the pass id, if it is on sale for this player
	for _, pass in Config.Passes do
		if pass.key == key and forSale(pass.id, pass.random) then
			return pass.id
		end
	end
	return nil
end

return Extras
