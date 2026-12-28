--!strict
-- Interface, timing meter, and the throw / reveal animations.
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BitArt = require(Shared:WaitForChild("BitArt"))
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Logic = require(Shared:WaitForChild("Logic"))
local PixelModel = require(Shared:WaitForChild("PixelModel"))
local Sprites = require(Shared:WaitForChild("Sprites"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Juice = require(script.Parent:WaitForChild("Juice"))
local ThrowAnim = require(script.Parent:WaitForChild("ThrowAnim"))
local BitFlight = require(script.Parent:WaitForChild("BitFlight"))
local Ambience = require(script.Parent:WaitForChild("Ambience"))
local Detail = require(script.Parent:WaitForChild("Detail"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Extras = require(script.Parent:WaitForChild("Extras"))
local Index = require(script.Parent:WaitForChild("Index"))
local Pixels = require(script.Parent:WaitForChild("Pixels"))
local Tutorial = require(script.Parent:WaitForChild("Tutorial"))
local Critters = require(script.Parent:WaitForChild("Critters"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ThrowRemote = Remotes:WaitForChild("Throw") :: RemoteEvent
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent
local FxRemote = Remotes:WaitForChild("ThrowFx") :: RemoteEvent
local NoticeRemote = Remotes:WaitForChild("Notice") :: RemoteEvent

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local state: Logic.State? = nil
local myPlot = 0
local revealing = false -- while true, new state waits so nothing spoils the reveal

local DARK, PANEL, WHITE, GREEN = Ui.DARK, Ui.PANEL, Ui.WHITE, Ui.GREEN
local YELLOW, PINK, BLUE = Ui.YELLOW, Ui.PINK, Ui.BLUE
local frame, outline, label, button = Ui.frame, Ui.outline, Ui.label, Ui.button

---------------------------------------------------------------- Screen
local gui = Instance.new("ScreenGui")
gui.Name = "GameUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local uiScale = Instance.new("UIScale")
uiScale.Parent = gui
local function rescale()
	local v = camera.ViewportSize
	uiScale.Scale = math.clamp(math.min(v.X / 1100, v.Y / 700), 0.5, 1.4)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

---------------------------------------------------------------- HUD
local cashLabel = label(gui, UDim2.fromOffset(420, 40), UDim2.new(0.5, -210, 0, 8), "$0", 36, GREEN)
local infoLabel = label(gui, UDim2.fromOffset(520, 24), UDim2.new(0.5, -260, 0, 48), "", 18, WHITE)
local goalLabel = label(gui, UDim2.fromOffset(560, 44), UDim2.new(0.5, -280, 0, 76), "", 20, YELLOW)
local noticeLabel = label(gui, UDim2.fromOffset(700, 60), UDim2.new(0.5, -350, 0.24, 0), "", 26, WHITE)
-- These take the goal's place during a throw, so they never cover the creature.
local revealTop = label(gui, UDim2.fromOffset(800, 60), UDim2.new(0.5, -400, 0, 72), "", 48, WHITE)
local revealSub = label(gui, UDim2.fromOffset(800, 40), UDim2.new(0.5, -400, 0, 128), "", 26, WHITE)

local noticeId = 0
local function notice(text: string)
	noticeId += 1
	local mine = noticeId
	noticeLabel.Text = text
	noticeLabel.TextColor3 = WHITE
	task.delay(3.5, function()
		if noticeId == mine then
			noticeLabel.Text = ""
		end
	end)
end
local playReboot: () -> ()
NoticeRemote.OnClientEvent:Connect(function(text: string, kind: string?, caught: any)
	if kind == "catch" then
		Extras.showCatches(text, caught)
		return
	elseif kind == "lucky" then
		Extras.lucky(text, caught)
		return
	end
	if kind == "reboot" then
		playReboot()
		return
	end
	notice(text)
	Juice.punch(noticeLabel, 1.3)
	if kind == "error" then
		noticeLabel.TextColor3 = PINK
		Sfx.play("error")
	elseif kind == "sell" then
		noticeLabel.TextColor3 = GREEN
		Sfx.play("coin")
		Sfx.jingle({ 0, 5, 12 }, 0.05, 0.6)
		Juice.punch(cashLabel, 1.6)
	elseif kind == "buy" then
		noticeLabel.TextColor3 = YELLOW
		Sfx.play("upgrade")
		Sfx.jingle({ 0, 4, 7, 12 }, 0.07, 0.7)
		local character = player.Character
		if character then
			local at = character:GetPivot().Position
			Juice.burst(at, { YELLOW, PINK, BLUE, GREEN }, 30, 34, 0.8, true)
			Juice.shockwave(at - Vector3.new(0, 2.5, 0), YELLOW, 24)
		end
	elseif kind == "rare" then
		noticeLabel.TextColor3 = YELLOW
		Sfx.jingle({ 12, 9, 12 }, 0.09, 0.6)
	end
end)

---------------------------------------------------------------- Panels
local openPanel: Frame? = nil
local function panel(title: string): Frame
	local f = frame(gui, UDim2.fromOffset(660, 480), UDim2.new(0.5, -330, 0.5, -230), DARK)
	f.Visible = false
	f.ZIndex = 5
	f.Active = true
	outline(f, 4)
	label(f, UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 4), title, 32, YELLOW)
	button(f, UDim2.fromOffset(40, 40), UDim2.new(1, -46, 0, 6), "X", PINK, function()
		f.Visible = false
		openPanel = nil
		Sfx.play("click", -4)
	end)
	return f
end
local function toggle(f: Frame)
	local show = not f.Visible
	if openPanel then
		openPanel.Visible = false
	end
	f.Visible = show
	Sfx.play("click")
	if show then
		Juice.punch(f, 0.8)
	end
	openPanel = if show then f else nil
end

local shop = panel("SHOP")
local rows: { [string]: { title: TextLabel, sub: TextLabel, buy: TextButton } } = {}
for i, kind in { "bit", "trainer", "slots" } do
	local row = frame(shop, UDim2.new(1, -30, 0, 84), UDim2.fromOffset(15, 56 + (i - 1) * 94), PANEL)
	local title = label(row, UDim2.new(1, -210, 0, 40), UDim2.fromOffset(14, 4), "", 22, WHITE)
	local sub = label(row, UDim2.new(1, -210, 0, 34), UDim2.fromOffset(14, 44), "", 17, Color3.fromRGB(190, 190, 220))
	title.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextXAlignment = Enum.TextXAlignment.Left
	local buy = button(row, UDim2.fromOffset(170, 56), UDim2.new(1, -184, 0, 14), "", GREEN, function()
		ActionRemote:FireServer(kind)
	end)
	rows[kind] = { title = title, sub = sub, buy = buy }
end
-- Picture of the next Bit, so players can see what they are saving up for.
rows.bit.title.Position = UDim2.fromOffset(88, 4)
rows.bit.title.Size = UDim2.new(1, -284, 0, 40)
rows.bit.sub.Position = UDim2.fromOffset(88, 44)
rows.bit.sub.Size = UDim2.new(1, -284, 0, 34)
local bitIcon = frame(rows.bit.title.Parent :: Instance, UDim2.fromOffset(64, 64), UDim2.fromOffset(12, 10), DARK)
local iconShown = 0
local function drawBitIcon(bit: number)
	if iconShown == bit then
		return
	end
	iconShown = bit
	bitIcon:ClearAllChildren()
	for _, cell in BitArt.cells(bit) do
		frame(bitIcon, UDim2.fromOffset(cell.width * 8, 8), UDim2.fromOffset((cell.x - 1) * 8, (8 - cell.y) * 8), Color3.fromRGB(cell.r, cell.g, cell.b))
	end
end
local oddsLabel = label(shop, UDim2.new(1, -30, 0, 70), UDim2.fromOffset(15, 340), "", 17, WHITE)
button(shop, UDim2.fromOffset(200, 48), UDim2.fromOffset(230, 420), "ALL ODDS", BLUE, function()
	Extras.showOdds()
end)

local aimZone = 0 -- the zone to throw into; 0 = as far as possible
local setAim: (number) -> ()

---------------------------------------------------------------- Reboot
local rebootPanel = panel("REBOOT")
local rebootNow = label(rebootPanel, UDim2.new(1, -30, 0, 34), UDim2.fromOffset(15, 58), "", 24, WHITE)
local rebootNext = label(rebootPanel, UDim2.new(1, -30, 0, 60), UDim2.fromOffset(15, 92), "", 38, GREEN)
for i, side in {
	{ "STARTS OVER", "Cash\nPower\nBits and fans", PINK },
	{ "YOU KEEP", "Pixels and rack\nIndex\nGame passes", GREEN },
} do
	local box = frame(rebootPanel, UDim2.fromOffset(308, 140), UDim2.fromOffset(15 + (i - 1) * 322, 166), PANEL)
	label(box, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 8), side[1] :: string, 22, side[3] :: Color3)
	label(box, UDim2.new(1, 0, 0, 90), UDim2.fromOffset(0, 42), side[2] :: string, 20, WHITE)
end
local rebootBar = frame(rebootPanel, UDim2.new(1, -30, 0, 34), UDim2.fromOffset(15, 324), PANEL)
outline(rebootBar, 3)
local rebootFill = frame(rebootBar, UDim2.fromScale(0, 1), UDim2.fromScale(0, 0), BLUE)
local rebootNeed = label(rebootBar, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), "", 18, WHITE)
rebootNeed.ZIndex = 2
local rebootSure = 0 -- the first press only asks; a second one within 4 seconds does it
local rebootGo: TextButton
local function drawReboot()
	local st = state
	if not st then
		return
	end
	local need = Logic.rebootPower(st)
	local ready = st.power >= need
	rebootNow.Text = if st.reboots > 0 then "Reboots: " .. st.reboots .. "   Reboot bonus: x" .. Logic.rebootBonus(st.reboots) else "Start over, but stronger:"
	rebootNext.Text = "x" .. Logic.rebootBonus(st.reboots + 1) .. " CASH AND POWER FOREVER"
	rebootFill.Size = UDim2.fromScale(math.min(st.power / need, 1), 1)
	rebootFill.BackgroundColor3 = if ready then GREEN else BLUE
	rebootNeed.Text = Logic.short(math.floor(st.power)) .. " / " .. Logic.short(need) .. " POWER"
	rebootGo.Text = if not ready then "NOT READY YET" elseif os.clock() < rebootSure then "SURE? PRESS AGAIN" else "REBOOT"
	rebootGo.BackgroundColor3 = if ready then PINK else Color3.fromRGB(110, 110, 125)
end
rebootGo = button(rebootPanel, UDim2.fromOffset(340, 70), UDim2.new(0.5, -170, 0, 384), "", PINK, function()
	local st = state
	if not st or revealing then
		return
	elseif st.power < Logic.rebootPower(st) or os.clock() < rebootSure then
		rebootSure = 0
		ActionRemote:FireServer("reboot")
	else
		rebootSure = os.clock() + 4
		Sfx.play("ping", 7)
		task.delay(4.05, drawReboot)
	end
	drawReboot()
end)
rebootGo.TextSize = 28

-- The screen shuts off like an old monitor, then starts up again.
function playReboot()
	if openPanel then
		openPanel.Visible = false
		openPanel = nil
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "Reboot"
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 10
	screen.Parent = gui.Parent
	local info = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local lids = {}
	for i = 0, 1 do -- two black lids meet in the middle
		local lid = frame(screen, UDim2.fromScale(1, 0), UDim2.fromScale(0, i), Color3.new(0, 0, 0))
		lid.AnchorPoint = Vector2.new(0, i)
		TweenService:Create(lid, info, { Size = UDim2.fromScale(1, 0.5) }):Play()
		table.insert(lids, lid)
	end
	Sfx.play("sweep")
	task.wait(0.32)
	local line = frame(screen, UDim2.new(1, 0, 0, 4), UDim2.fromScale(0.5, 0.5), WHITE)
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	TweenService:Create(line, TweenInfo.new(0.25), { Size = UDim2.fromOffset(0, 4) }):Play()
	task.wait(0.35)
	line:Destroy()
	local text = label(screen, UDim2.fromScale(0.8, 0.5), UDim2.fromScale(0.1, 0.25), "", math.floor(30 * uiScale.Scale), GREEN)
	text.TextXAlignment = Enum.TextXAlignment.Left
	local reboots = if state then state.reboots else 1
	for i, row in { "PIXEL OS", "Clearing cash and power... OK", "Loading pixels... OK", "Reboot " .. reboots .. ": x" .. Logic.rebootBonus(reboots) .. " CASH AND POWER" } do
		text.Text ..= (if i > 1 then "\n" else "") .. "> " .. row
		Sfx.play("ping", i * 3 - 5, 0.7)
		task.wait(if i == 4 then 0.9 else 0.35)
	end
	text:Destroy()
	for _, lid in lids do
		TweenService:Create(lid, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 0) }):Play()
	end
	notice("REBOOT " .. reboots .. "!  x" .. Logic.rebootBonus(reboots) .. " CASH AND POWER")
	noticeLabel.TextColor3 = YELLOW
	Juice.punch(noticeLabel, 1.6)
	Sfx.play("victory")
	local character = player.Character
	if character then
		local at = character:GetPivot().Position
		Juice.burst(at, { YELLOW, PINK, BLUE, GREEN }, 50, 40, 0.9, true)
		Juice.shockwave(at - Vector3.new(0, 2.5, 0), YELLOW, 40)
	end
	task.wait(0.4)
	screen:Destroy()
end

local function openShop()
	toggle(shop)
end
local shopButton = Ui.iconButton(gui, UDim2.new(0, 14, 0.5, -150), "shop", "SHOP", BLUE, openShop)
local sellButton = Ui.iconButton(gui, UDim2.new(0, 104, 0.5, -60), "sell", "SELL", GREEN, function()
	ActionRemote:FireServer("sell")
end)
Ui.iconButton(gui, UDim2.new(0, 14, 0.5, -60), "fuse", "FUSE", Color3.fromRGB(110, 60, 200), function()
	Extras.openFuse()
end)
local homeButton = Ui.iconButton(gui, UDim2.new(0, 14, 0.5, 30), "home", "HOME", PANEL, function()
	ActionRemote:FireServer("home")
	Sfx.play("sweep")
end)
---------------------------------------------------------------- Daily reward and quests
local dailyPanel = panel("DAILY")
local GREY = Ui.GREY
local days: { { box: Frame, title: TextLabel, prize: TextLabel } } = {}
for i, reward in Config.Daily do
	local box = frame(dailyPanel, UDim2.fromOffset(84, 92), UDim2.fromOffset(15 + (i - 1) * 91, 54), PANEL)
	days[i] = {
		box = box,
		title = label(box, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 4), "DAY " .. i, 17, WHITE),
		prize = label(box, UDim2.new(1, -4, 0, 60), UDim2.fromOffset(2, 28), "", 14, GREEN),
	}
	if reward.lucky > 0 then
		outline(box, 3)
	end
end
local dailyClaim = button(dailyPanel, UDim2.fromOffset(300, 44), UDim2.new(0.5, -150, 0, 156), "", GREEN, function()
	ActionRemote:FireServer("daily")
end)
local questTitle = label(dailyPanel, UDim2.new(1, -30, 0, 24), UDim2.fromOffset(15, 210), "", 18, YELLOW)
local questRows: { { text: TextLabel, fill: Frame, claim: TextButton } } = {}
for i = 1, 3 do
	local row = frame(dailyPanel, UDim2.new(1, -30, 0, 60), UDim2.fromOffset(15, 238 + (i - 1) * 66), PANEL)
	local text = label(row, UDim2.new(1, -170, 0, 32), UDim2.fromOffset(12, 3), "", 18, WHITE)
	text.TextXAlignment = Enum.TextXAlignment.Left
	local bar = frame(row, UDim2.new(1, -176, 0, 12), UDim2.fromOffset(12, 40), DARK)
	local claim = button(row, UDim2.fromOffset(136, 44), UDim2.new(1, -146, 0, 8), "", GREEN, function()
		ActionRemote:FireServer("quest" .. i)
	end)
	claim.TextSize = 18
	questRows[i] = { text = text, fill = frame(bar, UDim2.fromScale(0, 1), UDim2.fromScale(0, 0), BLUE), claim = claim }
end
local questFoot = label(dailyPanel, UDim2.new(1, -30, 0, 32), UDim2.fromOffset(15, 440), "", 16, WHITE)

local dailyButton = Ui.iconButton(gui, UDim2.new(1, -98, 0.5, -60), "daily", "DAILY", PANEL, function()
	toggle(dailyPanel)
end)

local function prizeText(st: Logic.State, reward: Config.Reward): string
	local cash, power = Logic.rewardWorth(st, reward)
	return "$" .. Logic.short(cash) .. "\n+" .. Logic.short(power) .. " PWR" .. (if reward.lucky > 0 then "\nLUCKY " .. Config.Tiers[reward.lucky].name else "")
end
local waitingBefore = 0
local function drawDaily(st: Logic.State)
	local now = os.time()
	local day = Logic.dayOf(now)
	local ready, step = day > st.dailyDay, Logic.dailyStep(st, day)
	for i, d in days do
		local past = i < step or (i == step and not ready)
		d.box.BackgroundColor3 = if past then Color3.fromRGB(38, 92, 58) elseif i == step then BLUE else PANEL
		d.prize.Text = if past then "CLAIMED" else prizeText(st, Config.Daily[i])
	end
	dailyClaim.Text = if ready then "CLAIM DAY " .. step else "COME BACK TOMORROW"
	dailyClaim.BackgroundColor3 = if ready then GREEN else GREY
	local left = 86400 - now % 86400
	questTitle.Text = "TODAY'S QUESTS     new in " .. left // 3600 .. "h " .. left % 3600 // 60 .. "m"
	local claimed = 0
	for i, quest in Logic.quests(st.questDay) do
		local progress, row = st.quests[i], questRows[i]
		local done = progress < 0
		claimed += if done then 1 else 0
		row.text.Text = quest.text .. (if done then "" else "   " .. math.floor(progress) .. "/" .. quest.goal)
		row.fill.Size = UDim2.fromScale(if done then 1 else progress / quest.goal, 1)
		row.fill.BackgroundColor3 = if done or progress >= quest.goal then GREEN else BLUE
		row.claim.Text = if done then "DONE" elseif progress >= quest.goal then "CLAIM" else prizeText(st, Config.QUEST_REWARD)
		row.claim.TextSize = if not done and progress < quest.goal then 14 else 20
		row.claim.BackgroundColor3 = if not done and progress >= quest.goal then GREEN else GREY
	end
	questFoot.Text = "Claim all three (" .. claimed .. "/3): lucky throw, at least " .. Config.Tiers[Config.QUEST_ALL_LUCKY].name
	local waiting = Logic.claimable(st, day)
	dailyButton.Text = if waiting > 0 then "DAILY\n" .. waiting .. " READY" else "DAILY"
	dailyButton.BackgroundColor3 = if waiting > 0 then PINK else PANEL
	if waiting > waitingBefore then
		Juice.punch(dailyButton, 1.4)
	end
	waitingBefore = waiting
end
-- Tells the player when a throw or training finishes a quest.
local function checkQuests(before: Logic.State, now: Logic.State)
	if before.questDay == now.questDay then
		for i, quest in Logic.quests(now.questDay) do
			if before.quests[i] >= 0 and before.quests[i] < quest.goal and now.quests[i] >= quest.goal then
				notice("QUEST DONE: " .. quest.text)
				noticeLabel.TextColor3 = GREEN
				Juice.punch(noticeLabel, 1.4)
				Sfx.jingle({ 0, 7, 12 }, 0.08, 0.7)
			end
		end
	end
end

local rebootButton = Ui.iconButton(gui, UDim2.new(0, 104, 0.5, 30), "reboot", "REBOOT", PANEL, function()
	rebootSure = 0
	ActionRemote:FireServer("autoOff") -- a Reboot can not start during a throw
	drawReboot()
	toggle(rebootPanel)
end)
local soundButton: TextButton
soundButton = button(gui, UDim2.fromOffset(174, 30), UDim2.new(0, 14, 0.5, 120), "SOUND: ON", PANEL, function()
	soundButton.Text = Sfx.nextMode()
	Sfx.play("click")
end)
soundButton.TextSize = 15

local function goal(st: Logic.State): string
	if st.throws == 0 then
		return "Press THROW, then press again when the marker hits the middle!"
	elseif #st.lucky > 0 then
		return "LUCKY THROW" .. (if #st.lucky > 1 then " x" .. #st.lucky else "") .. " ready: your next pixel is at least " .. Config.Tiers[st.lucky[#st.lucky]].name .. "!"
	elseif st.power < 20 then
		return "Stand on the orange OVERCLOCK pad to gain Power and throw further"
	elseif st.power >= Logic.rebootPower(st) then
		return "REBOOT is ready: x" .. Logic.rebootBonus(st.reboots + 1) .. " cash and Power forever!"
	elseif st.trainer == 1 then
		return "Buy a Desk Fan in the SHOP for $" .. Logic.short(Config.Trainers[2].cost)
	elseif st.bit == 1 then
		return "Buy a Copper Bit for better luck: $" .. Logic.short(Config.Bits[2].cost)
	end
	local zone = Logic.zoneAt(Logic.distance(st.power, 1))
	local nextZone = Config.Zones[zone + 1]
	if nextZone then
		return "Next: " .. nextZone.name .. " at " .. Logic.short(math.ceil(10 ^ (zone + 0.4) / Config.PERFECT_BONUS)) .. " Power"
	end
	return "Hunt for the 64-Bit Null Prince!"
end

local shownIncome = 0
local friends = 0
-- Celebrates a zone the moment its last creature is in the index.
local function checkZones(before: Logic.State, now: Logic.State)
	local old, new = Logic.zonesFound(before), Logic.zonesFound(now)
	for zone, ids in Index.order do
		if old[zone] < #ids and new[zone] >= #ids then
			notice(string.upper(Config.Zones[zone].name) .. " COMPLETE!  +" .. Config.INDEX_BONUS * 100 .. "% CASH AND POWER FOREVER")
			noticeLabel.TextColor3 = GREEN
			Juice.punch(noticeLabel, 1.6)
			Sfx.play("victory")
			local character = player.Character
			if character then
				local at = character:GetPivot().Position
				Juice.burst(at, { PixelModel.rgb(Config.Zones[zone].accent), GREEN, WHITE }, 40, 38, 0.9, true)
				Juice.shockwave(at - Vector3.new(0, 2.5, 0), GREEN, 34)
			end
			if aimZone == zone then
				setAim(0) -- nothing left to look for there
			end
		end
	end
end

local function learning(st: Logic.State): boolean
	return st.tutorial < #Config.Tutorial
end
local function endTutorial()
	notice("YOU ARE READY! Claim your first DAILY reward")
	noticeLabel.TextColor3 = GREEN
	Juice.punch(noticeLabel, 1.6)
	Juice.punch(dailyButton, 1.5)
	Sfx.play("victory")
	local character = player.Character
	if character then
		Juice.burst(character:GetPivot().Position, { YELLOW, PINK, BLUE, GREEN }, 40, 38, 0.9, true)
	end
end

local function applyState(st: Logic.State, income: number, plot: number)
	local previous = state
	local gained = if state then st.power - state.power else 0
	state = st
	myPlot = plot
	if income > shownIncome and shownIncome > 0 then
		Juice.punch(infoLabel, 1.35)
	end
	shownIncome = income
	infoLabel.Text = "$" .. Logic.short(shownIncome) .. "/s    POWER " .. Logic.short(math.floor(st.power)) .. (if Logic.bonus(st) > 1 then "    BONUS " .. Logic.times(Logic.bonus(st)) else "") .. (if friends > 0 then "    FRIENDS +" .. friends * Config.FRIEND_BONUS * 100 .. "%" else "")
	local wasReady = rebootButton.BackgroundColor3 == PINK
	local ready = st.power >= Logic.rebootPower(st)
	rebootButton.BackgroundColor3 = if ready then PINK else PANEL
	if ready and not wasReady then
		Juice.punch(rebootButton, 1.5)
		Sfx.jingle({ 0, 7, 12 }, 0.08, 0.7)
	end
	drawReboot()
	drawDaily(st)
	if previous then
		checkQuests(previous, st)
		checkZones(previous, st)
		if learning(previous) then
			if not learning(st) then
				endTutorial()
			elseif st.tutorial > previous.tutorial then
				Sfx.jingle({ 0, 5, 9 }, 0.07, 0.6)
				if previous.tutorial == 2 and shop.Visible then -- bought; the next step is outside
					toggle(shop)
				end
			end
		end
	end
	if aimZone > Logic.zoneAt(Logic.distance(st.power, 1)) then
		setAim(0) -- out of reach again after a Reboot
	end
	local character = player.Character
	if gained > 0 and character then -- training on the pad
		local at = character:GetPivot().Position
		Juice.floatText(at + Vector3.new(0, 3, 0), "+" .. Logic.short(math.max(1, math.floor(gained))) .. " POWER", YELLOW)
		Juice.burst(at, { YELLOW, Color3.fromRGB(255, 90, 60) }, 5, 20, 0.5, true)
		Sfx.play("ping", -12, 0.35)
	end
	if previous and st.level > previous.level and gained > 0 then
		notice("LEVEL " .. st.level .. "!  BONUS POWER +" .. Logic.short(math.max(1, math.floor(Logic.trainGain(st) * Logic.xpNeed(previous.level) * 0.2))))
		noticeLabel.TextColor3 = YELLOW
		Juice.punch(noticeLabel, 1.5)
		Sfx.jingle({ 0, 4, 7, 12 }, 0.06, 0.7)
	end
	goalLabel.Text = if learning(st) then "" else goal(st) -- the tutorial has its own box there
	local value, count = Logic.sellValue(st)
	sellButton.Text = if count > 0 then "SELL " .. Logic.short(count) .. "\n$" .. Logic.short(value) else "SELL"

	local bit, nextBit = Config.Bits[st.bit], Config.Bits[st.bit + 1]
	drawBitIcon(if nextBit then st.bit + 1 else st.bit)
	rows.bit.title.Text = if nextBit then nextBit.name else bit.name .. " (MAX)"
	rows.bit.sub.Text = if nextBit then "Luck x" .. bit.luck .. " > x" .. nextBit.luck else "Luck x" .. bit.luck
	local trainer, nextTrainer = Config.Trainers[st.trainer], Config.Trainers[st.trainer + 1]
	rows.trainer.title.Text = if nextTrainer then nextTrainer.name else trainer.name .. " (MAX)"
	local bonus = Logic.bonus(st) * Logic.finishBonus(st)
	local gain = "Power +" .. Logic.short(trainer.gain * bonus) .. "/s"
	rows.trainer.sub.Text = if nextTrainer then gain .. " > +" .. Logic.short(nextTrainer.gain * bonus) .. "/s" else gain
	rows.slots.title.Text = "Bigger Rack"
	rows.slots.sub.Text = st.slots .. " / " .. Config.MAX_SLOTS .. " pixels earning cash"
	for kind, row in rows do
		local cost = Logic.nextCost(st, kind)
		row.buy.Text = if cost then "$" .. Logic.short(cost) else "MAX"
		row.buy.BackgroundColor3 = if cost and st.cash >= cost then GREEN else Color3.fromRGB(110, 110, 125)
	end
	local parts = {}
	for i, chance in Logic.odds(bit.luck, Extras.luck()) do
		table.insert(parts, Config.Tiers[i].name .. " " .. string.format("%.3g", chance * 100) .. "%")
	end
	oddsLabel.Text = "Odds of a BAD throw (better throws are luckier):  " .. table.concat(parts, "   ")
end

-- The server counts a new pixel as soon as it is thrown. Cash and the index would give it
-- away mid-air, so the latest state is kept here until the reveal is over.
local waiting: { st: Logic.State, income: number, plot: number, info: Extras.Info }? = nil
local setAuto: (boolean, boolean) -> ()
StateRemote.OnClientEvent:Connect(function(st: Logic.State, income: number, plot: number, info: Extras.Info)
	setAuto(info.passes.auto == true, info.auto)
	friends = info.friends
	if revealing then
		waiting = { st = st, income = income, plot = plot, info = info }
	else
		Extras.update(st, info, plot)
		Index.update(st)
		Pixels.update(st)
		applyState(st, income, plot)
	end
end)
local function setRevealing(on: boolean)
	revealing = on
	goalLabel.Visible = not on
	local latest = waiting
	if not on and latest then
		waiting = nil
		Extras.update(latest.st, latest.info, latest.plot)
		Index.update(latest.st)
		Pixels.update(latest.st)
		applyState(latest.st, latest.income, latest.plot)
	end
end

---------------------------------------------------------------- Timing meter
-- It stands upright: the higher the marker, the better the throw. Its colours are exactly Config.Grades.
local METER = 330
local meter = frame(gui, UDim2.fromOffset(64, METER), UDim2.new(0.5, 110, 0.5, -190), DARK)
outline(meter, 5)
for i, grade in Config.Grades do
	local top = if Config.Grades[i + 1] then Config.Grades[i + 1].from else 1
	local color = PixelModel.rgb(grade.color)
	local part = frame(meter, UDim2.fromScale(1, top - grade.from), UDim2.fromScale(0, 1 - top), color)
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(WHITE, Color3.fromRGB(190, 190, 190))
	shade.Rotation = 90
	shade.Parent = part
	label(meter, UDim2.fromOffset(150, 30), UDim2.new(0, -160, 1 - (top + grade.from) / 2, -15), grade.name, 26, color).TextXAlignment = Enum.TextXAlignment.Right
end
local marker = frame(meter, UDim2.new(1, 24, 0, 10), UDim2.new(0, -12, 1, -5), WHITE)
marker.ZIndex = 3
outline(marker, 3)
local meterLuck = label(marker, UDim2.fromOffset(150, 30), UDim2.new(1, 10, 0.5, -15), "", 22, WHITE)
meterLuck.TextXAlignment = Enum.TextXAlignment.Left
meter.Visible = false

local aiming = false
local aimStart = 0
local lockedUntil = 0

local function markerPosition(): number
	local t = ((os.clock() - aimStart) / 0.85) % 2
	return if t <= 1 then t else 2 - t
end

local autoOwned, autoOn = false, false
local throwButton: TextButton
local function pressThrow()
	if autoOn then -- the big button also stops auto throw
		ActionRemote:FireServer("autoOff")
		Sfx.play("click")
		return
	end
	if os.clock() < lockedUntil or not state then
		return
	end
	if not aiming then
		aiming = true
		aimStart = os.clock()
		meter.Visible = true
		Extras.setAiming(true)
		Juice.punch(meter, 0.7)
		Sfx.play("click")
		throwButton.Text = "STOP!"
		local character = player.Character
		if character then -- face the field and pull the arm back
			local at = character:GetPivot().Position
			character:PivotTo(CFrame.lookAt(at, at + Vector3.zAxis))
			ThrowAnim.windUp(character)
		end
	else
		aiming = false
		meter.Visible = false
		Extras.setAiming(false)
		throwButton.Text = "THROW"
		lockedUntil = os.clock() + 1 -- extended when the server answers
		local sentAt = os.clock()
		task.delay(1, function() -- the server said no (too far from the rack)
			local character = player.Character
			if character and not revealing and not aiming and lockedUntil <= sentAt + 1.01 then
				ThrowAnim.relax(character)
			end
		end)
		ThrowRemote:FireServer(markerPosition(), aimZone)
	end
end
throwButton = button(gui, UDim2.fromOffset(240, 76), UDim2.new(0.5, -120, 1, -96), "THROW", PINK, pressThrow)
throwButton.TextSize = 38
local aimButton = button(gui, UDim2.fromOffset(210, 54), UDim2.new(0.5, 136, 1, -85), "", BLUE, function()
	setAim(0)
	Sfx.play("click")
end)
aimButton.TextSize = 15
aimButton.Visible = false
local autoButton = button(gui, UDim2.fromOffset(210, 54), UDim2.new(0.5, -346, 1, -85), "", BLUE, function()
	Sfx.play("click")
	if autoOwned then
		ActionRemote:FireServer(if autoOn then "autoOff" else "autoOn")
	else
		local id = Extras.forSale("auto")
		if id then
			MarketplaceService:PromptGamePassPurchase(player, id)
		end
	end
end)
autoButton.TextSize = 18
autoButton.Visible = false
function setAuto(owned: boolean, on: boolean)
	if on and aiming then -- drop a throw that was being timed by hand
		aiming = false
		meter.Visible = false
		Extras.setAiming(false)
	end
	if on ~= autoOn or owned ~= autoOwned then
		Juice.punch(autoButton, 1.2)
	end
	autoOwned, autoOn = owned, on
	autoButton.Visible = owned or Extras.forSale("auto") ~= nil
	autoButton.Text = if not owned then "AUTO THROW\nGET THE PASS" elseif on then "AUTO: ON" else "AUTO: OFF"
	autoButton.BackgroundColor3 = if not owned then BLUE elseif on then GREEN else PANEL
	if not aiming then
		throwButton.Text = if on then "STOP AUTO" else "THROW"
	end
	throwButton.TextSize = if on then 28 else 38
end
setAuto(false, false)
function setAim(zone: number)
	ActionRemote:FireServer("aim", zone)
	aimZone = zone
	aimButton.Visible = zone > 0
	if zone > 0 then
		aimButton.Text = "AIM: " .. Config.Zones[zone].name .. "\nPRESS TO STOP"
	end
end
ContextActionService:BindAction("ThrowBit", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		pressThrow()
		Juice.punch(throwButton, 0.85)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonR2)

---------------------------------------------------------------- Throw + reveal
local fxFolder = Instance.new("Folder")
fxFolder.Name = "ThrowEffects"
fxFolder.Parent = workspace

type Fx = {
	plot: number, bit: number, studs: number, sideways: number, flight: number,
	catch: Logic.Catch, second: Logic.Catch?, luck: number, perfect: boolean, zone: number,
}

local BASE_FOV = 70
local shot: CFrame? = nil -- where the camera should be while watching a throw
local streak = 0

local function freeCamera()
	shot = nil
	camera.FieldOfView = BASE_FOV
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

-- Studs per old-style pixel in the reveal; Sprites.PIXEL turns it into the size of a hero's pixels.
local REVEAL_PIXEL = 0.8
-- Camera close enough to fill the view, far enough to fit wings and crowns.
local function revealShot(focus: Vector3, columns: number, rows: number, scale: number?): CFrame
	local distance = 9 + math.max(columns * 0.55, rows) * REVEAL_PIXEL * 1.1 * (scale or 1)
	return CFrame.lookAt(focus + Vector3.new(0, 3, -distance), focus + Vector3.new(0, 1.5, 0))
end

local function zoneColors(zone: number): { Color3 }
	return { PixelModel.rgb(Config.Zones[zone].ground), PixelModel.rgb(Config.Zones[zone].accent) }
end

---------------------------------------------------------------- Luck counter and result card
local luckCard = frame(gui, UDim2.fromOffset(210, 62), UDim2.new(0.5, -105, 0, 72), DARK)
luckCard.Visible = false
outline(luckCard, 3, YELLOW)
local luckText = label(luckCard, UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 2), "", 32, WHITE)
label(luckCard, UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 34), "LUCK", 14, WHITE)
local luckBar = frame(luckCard, UDim2.new(1, -20, 0, 6), UDim2.fromOffset(10, 51), PANEL)
local luckFill = frame(luckBar, UDim2.fromScale(0, 1), UDim2.new(), YELLOW)
local function showLuck(luck: number)
	luckText.Text = string.format("%.2fX", luck)
	luckText.TextColor3 = WHITE:Lerp(YELLOW, math.min((luck - 1) / 1.5, 1))
	luckFill.Size = UDim2.fromScale(math.clamp((luck - 1) / 4, 0.02, 1), 1)
end

local chanceCard = frame(gui, UDim2.fromOffset(440, 84), UDim2.new(0.5, -220, 1, -200), DARK)
chanceCard.Visible = false
outline(chanceCard, 4, YELLOW)
local chanceTitle = label(chanceCard, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 5), "", 20, YELLOW)
local chanceText = label(chanceCard, UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 32), "", 38, WHITE)
local newTag = label(chanceCard, UDim2.fromOffset(96, 36), UDim2.new(1, -60, 0, -22), "NEW!", 26, WHITE)
newTag.BackgroundTransparency = 0
newTag.BackgroundColor3 = Color3.fromRGB(245, 150, 30)
newTag.Rotation = 9
outline(newTag, 3)
local LUCK_WORDS = { { 1e6, "MYTHIC LUCK!!" }, { 1e5, "LEGENDARY LUCK!!" }, { 1e4, "EPIC LUCK!" }, { 1e3, "RARE LUCK!" }, { 0, "NICE CATCH" } }
local function showChance(c: Logic.Catch, color: Color3)
	local one = math.max(1, math.floor(1 / c.chance + 0.5))
	for _, word in LUCK_WORDS do
		if one >= word[1] :: number then
			chanceTitle.Text = word[2] :: string
			break
		end
	end
	chanceText.Text = "1 IN " .. Extras.commas(one)
	chanceText.TextColor3 = color
	newTag.Visible = c.isNew
	chanceCard.Visible = true
	Juice.punch(chanceCard, 0.5)
end

-- Hides the Bit in the thrower's hand while it is in the air.
local function showHeld(character: Model?, visible: boolean)
	local held = character and character:FindFirstChild("HeldBit")
	if held then
		for _, part in held:GetChildren() do
			if part:IsA("BasePart") then
				part.Transparency = if visible then 0 else 1
			end
		end
	end
end

-- The throw starts at the player's hand, or at the rack if they are off to the side.
local function releasePoint(character: Model?, plot: number): Vector3
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	if hand and hand:IsA("BasePart") and hand.Position.Z < 4 and math.abs(hand.Position.X - Layout.laneX(plot)) < Layout.PLOT_WIDTH / 2 then
		return hand.Position
	end
	return Layout.throwOrigin(plot)
end

-- Sparks and a ribbon of light on the hand while it swings.
local function swingFx(character: Model, fx: Fx, mine: boolean)
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not hand or not hand:IsA("BasePart") or not root or not root:IsA("BasePart") then
		return
	end
	local colors = BitFlight.colors(fx.bit)
	local trail = BitFlight.addTrail(hand, colors, 0.55, 0.28)
	trail.Enabled = false
	task.delay(ThrowAnim.STEP_AT, function() -- the front foot lands and the arm starts to whip
		trail.Enabled = true
		local foot = root.Position + root.CFrame.LookVector * 2 - Vector3.yAxis * (root.Size.Y / 2 + 1.9)
		Juice.burst(foot, zoneColors(1), if mine then 8 else 3, 11, 0.45, false)
		if mine then
			Sfx.play("impact", 9, 0.35)
			Juice.shake(0.2)
		end
	end)
	task.delay(Config.WINDUP_SECONDS + 0.25, function()
		trail.Enabled = false
		task.wait(0.3)
		for _, o in { trail, trail.Attachment0, trail.Attachment1 } :: { any } do
			o:Destroy()
		end
	end)
	if mine then -- energy gathers in the hand
		task.spawn(function()
			local ends = os.clock() + ThrowAnim.STEP_AT
			while os.clock() < ends and hand.Parent do
				Juice.burst(hand.Position, colors, if fx.perfect then 3 else 1, 8, 0.35, true)
				task.wait(0.07)
			end
		end)
	end
end

-- Flies the bit to its landing spot.
local function fly(fx: Fx, from: Vector3, to: Vector3, mine: boolean)
	local colors = BitFlight.colors(fx.bit)
	local flight = BitFlight.start(fx.bit, from, fxFolder, mine)
	local height = 14 + fx.studs / Config.ZONE_LENGTH * 20
	local start, last = os.clock(), os.clock()
	local lastZone = 1
	local cameraFrom = shot or camera.CFrame
	while true do
		local now = os.clock()
		local age = now - start
		local t = math.min(age / fx.flight, 1)
		local at = from:Lerp(to, t) + Vector3.yAxis * (4 * height * t * (1 - t))
		flight.update(at, now - last, age)
		last = now
		if mine then
			-- Glide from the normal camera into the chase view instead of cutting.
			local chase = CFrame.lookAt(at + Vector3.new(0, 9, -24), at + Vector3.new(0, 0, 8))
			-- It holds on the thrower for a moment first, so the follow-through is seen.
			local blend = math.clamp((age - 0.2) / 0.55, 0, 1)
			shot = cameraFrom:Lerp(chase, blend * blend * (3 - 2 * blend))
			showLuck(1 + (fx.luck - 1) * t)
			camera.FieldOfView = BASE_FOV + 18 * math.sin(t * math.pi) -- feels faster mid-flight
			local zone = Logic.zoneAt(math.max(at.Z, 0))
			if zone > lastZone then -- each new zone is one note higher
				lastZone = zone
				Sfx.play("ping", (zone - 2) * 2 - 5, 0.8)
				revealSub.TextColor3 = PixelModel.rgb(Config.Zones[zone].accent)
				revealSub.Text = Config.Zones[zone].name
				Juice.punch(revealSub, 1.5)
			end
		end
		if t >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	flight.finish()
	if mine then
		luckCard.Visible = false
	end
	Juice.crater(to, zoneColors(fx.zone)[1], 2.6 + Logic.revealTime(fx.catch.tier))
	Juice.burst(to + Vector3.yAxis, colors, if mine then 14 else 4, 26, 1, true)
	Juice.burst(to + Vector3.yAxis, zoneColors(fx.zone), if mine then 26 else 8, 34, 1.4, false)
	Juice.shockwave(to, colors[1], if fx.perfect then 44 else 28)
	if mine then
		Sfx.play("impact", if fx.perfect then -2 else 3)
		Juice.shake(if fx.perfect then 1.6 else 0.9)
	else
		local speaker = Instance.new("Part") -- so the sound comes from the landing spot
		speaker.Anchored = true
		speaker.CanCollide = false
		speaker.CanQuery = false
		speaker.CanTouch = false
		speaker.Transparency = 1
		speaker.Position = to
		speaker.Parent = fxFolder
		Sfx.play("impact", 5, 0.5, speaker)
		task.delay(5, speaker.Destroy, speaker)
	end
end

-- Swings the camera round to the throwing-arm side, so the whole body can be seen throwing.
local function watchThrow(at: Vector3)
	local from = camera.CFrame
	-- Beside the side wall there is less room, so it moves behind the thrower instead of into the wall.
	local left = math.clamp(at.X + Layout.PLOTS * Layout.PLOT_WIDTH / 2 - 3, 0, 12)
	local side = CFrame.lookAt(at + Vector3.new(-left, 2.2, -2 - math.sqrt(144 - left * left)), at + Vector3.new(0, 0.4, 2))
	camera.CameraType = Enum.CameraType.Scriptable
	local begun = os.clock()
	while true do
		local age = os.clock() - begun
		if age >= Config.WINDUP_SECONDS - 0.02 then
			break
		end
		local t = math.min(age / 0.35, 1)
		-- Then creeps closer until the release.
		shot = from:Lerp(side, t * t * (3 - 2 * t)) * CFrame.new(0, 0, -1.2 * age / Config.WINDUP_SECONDS)
		RunService.RenderStepped:Wait()
	end
end

local function playThrow(who: Player, fx: Fx)
	local mine = who == player
	local character = who.Character
	local to = Layout.landing(fx.plot, fx.studs, fx.sideways)
	local caught = fx.catch
	local mutated = caught.size + caught.finish > 0
	local reveal = Logic.revealTime(caught.tier, mutated)
	if mine then
		Extras.offerReroll(false)
		Extras.hidePopup()
		setRevealing(true)
		lockedUntil = os.clock() + Config.WINDUP_SECONDS + fx.flight + reveal
		streak = if fx.perfect then streak + 1 else 0
		if fx.perfect then
			notice(if streak > 1 then "PERFECT x" .. streak .. "!" else "PERFECT!")
			noticeLabel.TextColor3 = GREEN
			Juice.punch(noticeLabel, 1.8)
			local up = math.min(streak - 1, 7)
			Sfx.jingle({ up, up + 4, up + 7 }, 0.06)
		end
	end
	Critters.scare(to, Config.WINDUP_SECONDS + fx.flight + reveal)
	if character then
		swingFx(character, fx, mine)
		if mine then
			local at = character:GetPivot().Position
			character:PivotTo(CFrame.lookAt(at, at + Vector3.zAxis)) -- they may have turned while aiming
			task.spawn(watchThrow, at)
		end
	end
	ThrowAnim.throw(character)
	local from = releasePoint(character, fx.plot)
	showHeld(character, false)
	Juice.burst(from, BitFlight.colors(fx.bit), if mine then (if fx.perfect then 22 else 12) else 4, 20, 0.6, true)
	if mine then
		camera.CameraType = Enum.CameraType.Scriptable
		Juice.shake(if fx.perfect then 0.8 else 0.4)
		Sfx.play("whoosh", if fx.perfect then 3 else 0)
	end
	if mine then
		showLuck(1)
		luckCard.Visible = true
	end
	fly(fx, from, to, mine)
	local revealStart = os.clock()

	-- Loose pixels fly together into the creature, in 1-Bit graphics.
	local facing = CFrame.lookAt(to, to - Vector3.zAxis)
	local model = PixelModel.build(caught.species, 1, facing, REVEAL_PIXEL * Sprites.PIXEL[1])
	local rng = Random.new()
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local goalCFrame = part.CFrame
			part.CFrame = CFrame.new(to + Vector3.new(rng:NextNumber(-16, 16), rng:NextNumber(1, 20), rng:NextNumber(-8, 8)))
				* CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
			TweenService:Create(
				part, TweenInfo.new(rng:NextNumber(0.4, 0.75), Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = goalCFrame }
			):Play()
		end
	end
	model.Parent = fxFolder
	local lamp = PixelModel.lamp(fxFolder, to + Vector3.new(0, 12, -18), 45, 0.4)
	local focus = to + Vector3.new(0, 5, 0)
	if mine then
		revealSub.Text = ""
		camera.FieldOfView = BASE_FOV
		shot = revealShot(focus, 10, 11)
		for i = 0, 6 do -- pixels clicking into place
			task.delay(0.12 + i * 0.09, function()
				Sfx.play("snap", i * 2)
			end)
		end
	end
	task.wait(0.8)

	-- The creature evolves tier by tier, changing shape, until it reaches its real rarity.
	local step = Logic.climbStep(caught.tier)
	if mine then
		if caught.tier >= 5 then
			Sfx.duck(reveal)
		end
		revealTop.Text = Config.Tiers[1].name
		revealTop.TextColor3 = PixelModel.rgb(Config.Tiers[1].color)
		Juice.punch(revealTop, 1.3)
		Sfx.play("ping", -7)
	end
	for t = 2, caught.tier do
		task.wait(step)
		model:Destroy()
		model = PixelModel.build(caught.species, t, facing, REVEAL_PIXEL * Sprites.PIXEL[t])
		model.Parent = fxFolder
		task.spawn(Juice.popModel, model)
		if mine then
			local color = PixelModel.rgb(Config.Tiers[t].color)
			local _, columns, rows = Sprites.cells(caught.species, t)
			columns, rows = columns * Sprites.PIXEL[t], rows * Sprites.PIXEL[t]
			focus = to + Vector3.new(0, rows * REVEAL_PIXEL / 2 + 1, 0)
			revealTop.Text = Config.Tiers[t].name
			revealTop.TextColor3 = color
			Juice.punch(revealTop, 1.2 + t * 0.1)
			Juice.shockwave(to, color, 12 + t * 5)
			Juice.burst(focus, { color, WHITE }, 5, 22, 0.8, true)
			Juice.shake(t * 0.1)
			Sfx.play("ping", ({ -7, -3, 0, 5, 9, 12, 17 })[t])
			shot = revealShot(focus, columns, rows)
		end
	end

	-- A mutation comes last: the creature flashes and grows or changes colour.
	local scale = if caught.size > 0 then Config.Sizes[caught.size].scale else 1
	local special = Config.Finishes[caught.finish] or Config.Sizes[caught.size]
	local _, wide, tall = Sprites.cells(caught.species, caught.tier)
	wide, tall = wide * Sprites.PIXEL[caught.tier], tall * Sprites.PIXEL[caught.tier]
	if special then
		task.wait(0.4)
		model:Destroy()
		model = PixelModel.build(caught.species, caught.tier, facing, REVEAL_PIXEL * Sprites.PIXEL[caught.tier] * scale, caught.finish)
		model.Parent = fxFolder
		task.spawn(Juice.popModel, model)
		local color = PixelModel.rgb(special.color)
		focus = to + Vector3.new(0, tall * REVEAL_PIXEL * scale / 2 + 1, 0)
		Juice.shockwave(to, color, 50)
		Juice.burst(focus, { color, WHITE }, if mine then 24 else 8, 30, 1, true)
		if mine then
			revealTop.Text = Logic.mutationName(caught.size, caught.finish) .. "!"
			revealTop.TextColor3 = color
			Juice.punch(revealTop, 1.8)
			Juice.shake(1)
			Juice.flash(gui, color, 0.3)
			Sfx.play("bass")
			Sfx.jingle({ 7, 12, 16, 19 }, 0.07)
			shot = revealShot(focus, wide, tall, scale)
		end
		task.wait(0.4)
	end
	-- DOUBLE THROW: the other one appears next to it.
	local other, otherModel = fx.second, nil :: Model?
	if other then
		local big = if other.size > 0 then Config.Sizes[other.size].scale else 1
		local _, columns = Sprites.cells(other.species, other.tier)
		columns *= Sprites.PIXEL[other.tier]
		local apart = (wide * scale + columns * big) * REVEAL_PIXEL / 2 + 1.5
		if facing.RightVector.X * fx.sideways > 0 then -- on the side with more room, away from the canyon
			apart = -apart
		end
		local pair = PixelModel.build(other.species, other.tier, facing * CFrame.new(apart, 0, 0), REVEAL_PIXEL * Sprites.PIXEL[other.tier] * big, other.finish)
		pair.Parent = fxFolder
		task.spawn(Juice.popModel, pair)
		otherModel = pair
		if mine then
			focus += facing.RightVector * apart / 2
			shot = revealShot(focus, wide * scale + columns * big + 4, tall, math.max(scale, 1))
		end
	end

	-- Final result.
	local tierColor = PixelModel.rgb(Config.Tiers[caught.tier].color)
	if mine then
		task.wait(step)
		revealTop.Text = Config.Tiers[caught.tier].name .. " " .. Sprites.List[caught.species].name
		revealSub.TextColor3 = WHITE
		-- The state here is still the one from before the throw.
		local st, progress = state, ""
		if st then
			local found, seen = Logic.zonesFound(st)
			if not seen[caught.species] then
				progress = "   " .. Config.Zones[fx.zone].name .. " " .. found[fx.zone] + 1 .. "/" .. #Index.order[fx.zone]
			end
		end
		local bonus = if st then Logic.bonus(st) else 1
		local mutation = Logic.mutationName(caught.size, caught.finish)
		revealTop.TextColor3 = tierColor
		revealSub.Text = (if mutation ~= "" then mutation .. "   " else "") .. "$" .. Logic.short(Logic.incomeOf(caught.species, caught.tier, caught.size, caught.finish) * bonus) .. "/s" .. progress
		if other then
			local too = Logic.mutationName(other.size, other.finish)
			revealSub.Text ..= "\n+ " .. (if too ~= "" then too .. " " else "") .. Config.Tiers[other.tier].name .. " " .. Sprites.List[other.species].name
				.. " $" .. Logic.short(Logic.incomeOf(other.species, other.tier, other.size, other.finish) * bonus) .. "/s"
		end
		showChance(caught, tierColor)
		Juice.punch(revealTop, 1.4)
		Juice.punch(revealSub, 1.6)
		Sfx.play("pop")
		local confetti = { tierColor, WHITE, PixelModel.rgb(Sprites.List[caught.species].a), PixelModel.rgb(Sprites.List[caught.species].b) }
		Juice.burst(focus, confetti, 6 + caught.tier * 12, 24 + caught.tier * 4, 0.9, caught.tier >= 5)
		if caught.isNew then
			Sfx.jingle({ 5, 9, 12 }, 0.08, 0.8)
		end
		if caught.tier >= 4 then
			Juice.flash(gui, tierColor, 0.15 + caught.tier * 0.07)
		end
		if caught.tier >= 5 then
			Sfx.play("bass")
			Juice.shake(caught.tier * 0.4)
		end
		if caught.tier >= 6 then
			Sfx.play("victory")
			Sfx.jingle({ 5, 5, 9, 12, 9, 12, 17 }, 0.11)
		end
	end
	if caught.tier >= 6 then -- everyone on the server can see the light
		Juice.beam(to, tierColor, 2)
	end
	task.wait(math.max(0.3, reveal - (os.clock() - revealStart)))
	Juice.burst(focus, { tierColor }, if mine then 10 else 3, 18, 0.7, true)
	model:Destroy()
	lamp:Destroy()
	if otherModel then
		otherModel:Destroy()
	end
	showHeld(character, true)
	if mine then
		chanceCard.Visible = false
		Extras.offerReroll(true)
		Sfx.play("sweep")
		revealTop.Text = ""
		revealSub.Text = ""
		freeCamera()
		setRevealing(false)
	end
end
FxRemote.OnClientEvent:Connect(playThrow)

---------------------------------------------------------------- Rack creatures hop as they earn
local homes: { [Model]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local function hop(model: Model)
	local home = homes[model] or model:GetPivot()
	homes[model] = home
	local start = os.clock()
	while model.Parent do
		local t = math.min((os.clock() - start) / 0.4, 1)
		model:PivotTo(home * CFrame.new(0, math.sin(t * math.pi) * 2.2, 0))
		if t >= 1 then
			return
		end
		RunService.RenderStepped:Wait()
	end
end
task.spawn(function()
	while true do
		task.wait(0.5)
		local st = state
		local map = workspace:FindFirstChild("Map")
		local pen = map and map:FindFirstChild("Pen" .. myPlot)
		if st and pen and not revealing then
			local entries = Logic.pen(st)
			local slot = if #entries > 0 then math.random(#entries) else 0
			local model = pen:FindFirstChild("Slot" .. slot)
			if model and model:IsA("Model") then
				task.spawn(hop, model)
				Juice.floatText(Layout.slotCFrame(myPlot, slot).Position + Vector3.new(0, 7, 2), "+$" .. Logic.short(entries[slot].income), GREEN)
			end
		end
	end
end)

---------------------------------------------------------------- Every frame
local shownCash = 0
local lastSide = false
local rainbowAt = 0
RunService.RenderStepped:Connect(function(dt)
	if aiming then
		local position = markerPosition()
		marker.Position = UDim2.new(0, -12, 1 - position, -5)
		meterLuck.Text = string.format("%.2fx LUCK", Extras.luck() * Config.Grades[Logic.grade(position)].luck)
		local side = position > 0.5
		if side ~= lastSide then -- a tick on the way up, so you can time it by ear
			lastSide = side
			if side then
				Sfx.play("ping", 7, 0.5)
			end
		end
	end
	throwButton.BackgroundColor3 = if os.clock() < lockedUntil and not autoOn then Color3.fromRGB(110, 110, 125) else PINK
	if state then -- cash rolls up instead of jumping
		shownCash += (state.cash - shownCash) * math.min(1, dt * 10)
		if math.abs(state.cash - shownCash) < 1 then
			shownCash = state.cash
		end
		cashLabel.Text = "$" .. Logic.short(math.floor(shownCash))
	end
	if os.clock() < rainbowAt then -- 15 times a second is plenty
		return
	end
	rainbowAt = os.clock() + 1 / 15
	for _, part in CollectionService:GetTagged("RainbowPixel") do
		if part:IsA("BasePart") then
			local hue = (part:GetAttribute("Hue") :: number?) or 0
			part.Color = Color3.fromHSV((hue + os.clock() * 0.35) % 1, 0.75, 1)
		end
	end
end)
-- After Roblox's own camera update, so the shake is never overwritten.
RunService:BindToRenderStep("ThrowCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local offset = Juice.shakeOffset(dt)
	local base = shot
	if base then
		camera.CFrame = base * offset
	end
end)

---------------------------------------------------------------- Overclock: level bar and exercise
local levelBar = frame(gui, UDim2.fromOffset(460, 34), UDim2.new(0.5, -230, 1, -144), DARK)
levelBar.Visible = false
outline(levelBar, 4)
local levelFill = frame(levelBar, UDim2.fromScale(0, 1), UDim2.new(), BLUE)
local levelText = label(levelBar, UDim2.new(1, -24, 1, 0), UDim2.fromOffset(12, 0), "", 19, YELLOW)
levelText.ZIndex = 2
levelText.TextXAlignment = Enum.TextXAlignment.Left
local training = false
local trainedAt, trainedXp = 0, -1
RunService.Heartbeat:Connect(function()
	local character, st = player.Character, state
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local on = false
	if character and st and root and root:IsA("BasePart") and myPlot > 0 then
		local offset = root.Position - Layout.trainPad(myPlot)
		on = Vector3.new(offset.X, 0, offset.Z).Magnitude < 8 and not aiming and not revealing and os.clock() >= lockedUntil
	end
	if on ~= training and character then
		training = on
		if on then
			ThrowAnim.train(character)
		elseif not aiming and not revealing then
			ThrowAnim.relax(character)
		end
	end
	levelBar.Visible = on
	if on and st then
		if st.xp ~= trainedXp then
			trainedXp, trainedAt = st.xp, os.clock()
		end
		local need = Logic.xpNeed(st.level)
		local xp = math.min(st.xp + math.min(os.clock() - trainedAt, 1), need) -- fills smoothly between updates
		levelFill.Size = UDim2.fromScale(xp / need, 1)
		levelText.Text = "OVERCLOCK LEVEL " .. st.level .. "     " .. math.floor(xp) .. "/" .. need
	end
end)

local shell: Extras.Shell = {
	gui = gui, panel = panel, toggle = toggle, notice = notice, openShop = openShop,
	busy = function()
		return revealing
	end,
}
Extras.start(shell)
Index.start(shell, {
	get = function()
		return aimZone
	end,
	set = function(zone)
		setAim(zone)
	end,
})
Pixels.start(shell)
Tutorial.start(gui, {
	throw = throwButton, meter = meter, shop = shopButton, home = homeButton, buy = rows.trainer.buy,
}, function(): Tutorial.View
	return { st = state, plot = myPlot, revealing = revealing, aiming = aiming, shopOpen = shop.Visible }
end)
Sfx.start()
Ambience.start()
ActionRemote:FireServer("ready")
Detail.start()
Critters.start()
