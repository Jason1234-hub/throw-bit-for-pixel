--!strict
-- PIXEL INDEX window: one page for normal pixels and one for every finish, with rewards to claim.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logic = require(Shared:WaitForChild("Logic"))
local PixelModel = require(Shared:WaitForChild("PixelModel"))
local Sprites = require(Shared:WaitForChild("Sprites"))
local Extras = require(script.Parent:WaitForChild("Extras"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local ActionRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action") :: RemoteEvent

local Index = {}
local LOOK = 4 -- finishes are shown on the creature at this bit depth
local COLUMNS = 4
local CARD = Vector2.new(116, 118)

Index.order = {} :: { { number } } -- creature ids of each zone
for zone = 1, #Config.Zones do
	Index.order[zone] = {}
end
for id, sp in Sprites.List do
	table.insert(Index.order[sp.zone], id)
end

export type Aim = { get: () -> number, set: (number) -> () }
local st: Logic.State? = nil
local shell: Extras.Shell
local aim: Aim
local panel: Frame
local grid: ScrollingFrame
local info: TextLabel
local claimAll: TextButton
local side: Frame
local buttonBadge: TextLabel
local pageButtons: { [number]: TextButton } = {}
local pageBadges: { [number]: TextLabel } = {}
local tierButtons: { TextButton } = {}
local tierBadges: { TextLabel } = {}
local cards: { [string]: { badge: TextLabel, card: TextButton } } = {}
local page, tier = 0, 1 -- page 0 = normal pixels, otherwise the number of a finish
local chosen = ""
local drawn = 0
local count = -1 -- entries when the page was drawn

local function badge(parent: Instance): TextLabel
	local b = Ui.label(parent, UDim2.fromOffset(24, 24), UDim2.new(1, -15, 0, -9), "!", 18, Ui.WHITE)
	b.BackgroundTransparency = 0
	b.BackgroundColor3 = Color3.fromRGB(235, 40, 50)
	b.ZIndex = 4
	b.Visible = false
	Ui.outline(b, 2)
	return b
end

local function keyOf(species: number): string
	return if page == 0 then Logic.key(species, tier) else Logic.finishKey(species, page)
end
local function has(state: Logic.State, key: string): boolean
	return state.index[key] == true or state.special[key] == true
end
local function oneIn(state: Logic.State, key: string): string
	local chance = Logic.entryChance(key, Config.Bits[state.bit].luck, Extras.luck(), (Logic.event(os.time())))
	return if chance > 0 then "1 IN " .. Logic.short(math.max(1, math.floor(1 / chance + 0.5))) else "IN A STORM"
end
local function size(t: { [string]: boolean }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local function drawSide(state: Logic.State)
	side:ClearAllChildren()
	Ui.outline(side, 3, Ui.BLUE)
	local species, finish = Logic.parseFinish(chosen)
	local look = LOOK
	if not species then
		local a, b = Logic.parseKey(chosen)
		species, look = a, b or 1
	end
	if not species then
		Ui.label(side, UDim2.new(1, -16, 0, 80), UDim2.fromOffset(8, 130), "Tap a pixel to see more", 18, Ui.WHITE)
		return
	end
	local found = has(state, chosen)
	local color = if finish then PixelModel.rgb(Config.Finishes[finish].color) else PixelModel.rgb(Config.Tiers[look].color)
	Ui.label(side, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 6), oneIn(state, chosen), 19, Ui.YELLOW)
	local box = Ui.frame(side, UDim2.fromOffset(176, 150), UDim2.fromOffset(8, 34), color:Lerp(Ui.DARK, 0.5))
	if found then
		Extras.drawPixel(box, { species = species, tier = look, finish = finish or 0 }, Vector2.new(176, 150))
	else
		Extras.drawShadow(box, species, look, Vector2.new(176, 150))
	end
	Ui.label(side, UDim2.new(1, -8, 0, 26), UDim2.fromOffset(4, 188), if found then Sprites.List[species].name else "???", 21, color)
	Ui.label(side, UDim2.new(1, -8, 0, 20), UDim2.fromOffset(4, 214), if finish then Config.Finishes[finish].name .. " (any bits)" else Config.Tiers[look].name, 14, color)
	local income = Logic.incomeOf(species, look, 0, finish) * Logic.bonus(state)
	Ui.label(side, UDim2.new(1, -8, 0, 22), UDim2.fromOffset(4, 234), (if finish then Config.Tiers[LOOK].name .. ": " else "") .. "$" .. Logic.short(income) .. "/s", 17, Ui.GREEN)
	Ui.label(side, UDim2.new(1, -8, 0, 20), UDim2.fromOffset(4, 268), "REWARD", 16, Ui.WHITE)
	Ui.label(side, UDim2.new(1, -8, 0, 44), UDim2.fromOffset(4, 288), "+$" .. Logic.short(Logic.entryCash(state, chosen)) .. (if finish then "\n+" .. Config.FINISH_POWER * 100 .. "% POWER" else ""), 18, Ui.GREEN)
	local ready = state.fresh[chosen] == true
	Ui.button(side, UDim2.new(1, -16, 0, 50), UDim2.new(0, 8, 1, -58), if ready then "CLAIM" elseif found then "CLAIMED" else "NOT FOUND", if ready then Ui.GREEN else Ui.GREY, function()
		if ready then
			ActionRemote:FireServer("claim", chosen)
		end
	end)
end

-- Everything that changes without a new page: badges, totals and the claim buttons.
local function refresh(state: Logic.State)
	local waiting: { [string]: number } = {}
	for key in state.fresh do
		local _, finish = Logic.parseFinish(key)
		local _, depth = Logic.parseKey(key)
		local where = if finish then "p" .. finish else "t" .. (depth or 1)
		waiting[where] = (waiting[where] or 0) + 1
		waiting.p0 = (waiting.p0 or 0) + (if finish then 0 else 1)
	end
	for i, b in pageBadges do
		b.Visible = (waiting["p" .. i] or 0) > 0
		pageButtons[i].Size = UDim2.fromOffset(if page == i then 130 else 118, 54)
	end
	for i, b in tierBadges do
		b.Visible = (waiting["t" .. i] or 0) > 0
		tierButtons[i].BackgroundTransparency = if tier == i then 0 else 0.45
	end
	for key, c in cards do
		c.badge.Visible = state.fresh[key] == true
	end
	local ready = size(state.fresh)
	claimAll.Text = if ready > 0 then "CLAIM ALL " .. ready else "ALL CLAIMED"
	claimAll.BackgroundColor3 = if ready > 0 then Ui.GREEN else Ui.GREY
	if page == 0 then
		info.Text = "Found " .. size(state.index) .. "/" .. #Sprites.List * #Config.Tiers .. "\nZones: +" .. math.floor((Logic.indexBonus(state) - 1) * 100 + 0.5) .. "% cash and Power"
	else
		local found = 0
		for id in Sprites.List do
			found += if state.special[Logic.finishKey(id, page)] then 1 else 0
		end
		info.Text = Config.Finishes[page].name .. " " .. found .. "/" .. #Sprites.List .. "\nAll finishes: +" .. math.floor((Logic.finishBonus(state) - 1) * 100 + 0.5) .. "% Power"
	end
	drawSide(state)
end

local function draw()
	local state = st
	if not state then
		return
	end
	drawn += 1
	local mine = drawn
	count = size(state.index) + size(state.special)
	grid:ClearAllChildren()
	cards = {}
	grid.Position = UDim2.fromOffset(146, if page == 0 then 100 else 56)
	grid.Size = UDim2.fromOffset(500, if page == 0 then 304 else 348)
	for i, b in tierButtons do
		b.Visible = page == 0
	end
	local found, seen = Logic.zonesFound(state)
	local reach = Logic.zoneAt(Logic.distance(state.power, 1))
	local tops, y = {}, 0
	for zone, ids in Index.order do
		tops[zone] = y + 40
		local have = found[zone]
		if page > 0 then
			have = 0
			for _, id in ids do
				have += if state.special[Logic.finishKey(id, page)] then 1 else 0
			end
		end
		local done = have >= #ids
		local strip = Ui.frame(grid, UDim2.fromOffset(484, 34), UDim2.fromOffset(2, y), if done then Color3.fromRGB(38, 92, 58) else Ui.PANEL)
		local title = Ui.label(
			strip, UDim2.new(1, -140, 1, 0), UDim2.fromOffset(8, 0),
			Config.Zones[zone].name .. " " .. have .. "/" .. #ids .. (if page > 0 then "" elseif done then "  +" .. Config.INDEX_BONUS * 100 .. "%" else "  all: +" .. Config.INDEX_BONUS * 100 .. "%"),
			16, if done then Ui.GREEN else Ui.WHITE
		)
		title.TextXAlignment = Enum.TextXAlignment.Left
		if zone <= reach then
			local here = aim.get() == zone
			Ui.button(strip, UDim2.fromOffset(126, 26), UDim2.new(1, -130, 0, 4), if here then "AIMING HERE" else "THROW HERE", if here then Ui.PINK else Ui.BLUE, function()
				aim.set(if here then 0 else zone)
				shell.toggle(panel)
			end).TextSize = 13
		end
		y += 40 + math.ceil(#ids / COLUMNS) * (CARD.Y + 8) + 6
	end
	refresh(state)
	task.spawn(function()
		local made = 0
		for zone, ids in Index.order do
			for i, id in ids do
				local key = keyOf(id)
				local mineToo, color = has(state, key), if page == 0 then PixelModel.rgb(Config.Tiers[tier].color) else PixelModel.rgb(Config.Finishes[page].color)
				local card = Ui.button(grid, UDim2.fromOffset(CARD.X, CARD.Y), UDim2.fromOffset(2 + (i - 1) % COLUMNS * (CARD.X + 7), tops[zone] + (i - 1) // COLUMNS * (CARD.Y + 8)), "", color:Lerp(Ui.DARK, if mineToo then 0.6 else 0.5), function()
					chosen = key
					Sfx.play("ping", 5, 0.4)
					if st then
						drawSide(st)
					end
				end)
				Ui.label(card, UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 4), oneIn(state, key), 13, Ui.YELLOW)
				local box = Ui.frame(card, UDim2.fromOffset(CARD.X, 76), UDim2.fromOffset(0, 20), Ui.DARK)
				box.BackgroundTransparency = 1
				if mineToo then
					Extras.drawPixel(box, { species = id, tier = if page == 0 then tier else LOOK, finish = page }, Vector2.new(CARD.X, 72))
				else
					Extras.drawShadow(box, id, if page == 0 then tier else LOOK, Vector2.new(CARD.X, 72))
				end
				-- Found at any bit depth counts for the zone, so the name shows on every page.
				Ui.label(card, UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 98), if seen[id] then Sprites.List[id].name else "???", 13, if seen[id] then Ui.WHITE else Ui.PINK)
				local mark = badge(card)
				mark.Position = UDim2.new(1, -26, 0, 2)
				mark.Visible = (st or state).fresh[key] == true
				cards[key] = { badge = mark, card = card }
				made += 1
				if made % 4 == 0 then -- spread the work so phones do not stutter
					task.wait()
					if drawn ~= mine then
						return -- another page was opened
					end
				end
			end
		end
	end)
end

function Index.start(with: Extras.Shell, aiming: Aim)
	shell, aim = with, aiming
	panel = shell.panel("PIXEL INDEX")
	panel.Size = UDim2.fromOffset(860, 480)
	panel.Position = UDim2.new(0.5, -430, 0.5, -230)
	for i = 0, #Config.Finishes do
		local name = if i == 0 then "NORMAL" else Config.Finishes[i].name
		local color = if i == 0 then Ui.BLUE else PixelModel.rgb(Config.Finishes[i].color):Lerp(Color3.new(0, 0, 0), 0.25)
		pageButtons[i] = Ui.button(panel, UDim2.fromOffset(118, 54), UDim2.fromOffset(10, 56 + i * 66), name, color, function()
			page, chosen = i, ""
			Sfx.play("ping", i * 2, 0.5)
			draw()
		end)
		pageButtons[i].TextSize = 18
		pageBadges[i] = badge(pageButtons[i])
	end
	for i, t in Config.Tiers do
		tierButtons[i] = Ui.button(panel, UDim2.fromOffset(65, 34), UDim2.fromOffset(148 + (i - 1) * 70.5, 56), t.name, PixelModel.rgb(t.color):Lerp(Color3.new(0, 0, 0), 0.35), function()
			tier, chosen = i, ""
			Sfx.play("ping", i * 2 - 8, 0.5)
			draw()
		end)
		tierButtons[i].TextSize = 15
		tierBadges[i] = badge(tierButtons[i])
	end
	grid = Ui.scroller(panel, UDim2.fromOffset(500, 304), UDim2.fromOffset(146, 100))
	local foot = Ui.frame(panel, UDim2.fromOffset(500, 56), UDim2.fromOffset(146, 412), Ui.PANEL)
	info = Ui.label(foot, UDim2.fromOffset(300, 56), UDim2.fromOffset(8, 0), "", 16, Ui.WHITE)
	info.TextXAlignment = Enum.TextXAlignment.Left
	claimAll = Ui.button(foot, UDim2.fromOffset(176, 44), UDim2.fromOffset(318, 6), "", Ui.GREEN, function()
		ActionRemote:FireServer("claim", "all")
	end)
	claimAll.TextSize = 18
	side = Ui.frame(panel, UDim2.fromOffset(192, 396), UDim2.fromOffset(658, 56), Ui.PANEL)
	Ui.label(panel, UDim2.fromOffset(192, 14), UDim2.fromOffset(658, 456), "Odds: BAD throw in that zone", 10, Ui.WHITE)
	local open = Ui.iconButton(shell.gui, UDim2.new(0, 104, 0.5, -150), "index", "INDEX", Ui.PINK, function()
		if not panel.Visible then
			draw()
		end
		shell.toggle(panel)
	end)
	buttonBadge = badge(open)
end

function Index.update(state: Logic.State)
	local before = st
	st = state
	buttonBadge.Visible = next(state.fresh) ~= nil
	if not panel.Visible then
		return
	elseif size(state.index) + size(state.special) ~= count then
		draw()
	elseif not before or size(before.fresh) ~= size(state.fresh) then
		refresh(state)
	end
end

return Index
