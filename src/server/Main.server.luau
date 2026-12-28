--!strict
-- The server decides everything: distance, rolls, money, purchases.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Logic = require(Shared.Logic)
local PixelModel = require(Shared.PixelModel)
local Sprites = require(Shared.Sprites)
local Analytics = require(script.Parent.Analytics)
local Saves = require(script.Parent.Saves)
local World = require(script.Parent.World)
local Remotes = ReplicatedStorage.Remotes

type Session = {
	state: Logic.State,
	plot: number,
	canSave: boolean,
	visit: string, -- names this visit in the save lock
	busyUntil: number,
	lastAction: number,
	penKeys: { string },
	passes: { [string]: boolean },
	friends: number, -- how many are in this server
	restricted: boolean, -- Roblox does not allow paid random items for this player
	auto: boolean, -- auto throw is switched on
	aim: number, -- the zone auto throw aims at; 0 = as far as possible
}
local sessions: { [Player]: Session } = {}
local plotUsed: { [number]: boolean } = {}
local rng = Random.new()

World.build()

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("BitsForPixels_v1")
	end)
	if ok then
		store = result
	else
		warn("Saving is off (publish the game and enable Studio API access):", result)
	end
end

local leave: (Player) -> ()

-- close = true when the player is done here, so another server may open the save.
local function save(player: Player, s: Session, close: boolean): Saves.Result
	local ds = store
	if not ds or not s.canSave then
		return "failed"
	end
	s.state.lastSeen = os.time()
	if close then
		s.canSave = false
	end
	local result = Saves.write(ds, "p" .. player.UserId, player.UserId, s.visit, s.state, close)
	if result == "lost" and s.canSave then
		-- Playing on would only lose the progress made from here.
		s.canSave = false
		player:Kick("Your save was opened in another server. Please rejoin!")
	end
	return result
end

local function cashBoost(s: Session): number
	return (if s.passes.cash2 then 2 else 1) * (if s.passes.vip then 1.5 else 1) * (1 + s.friends * Config.FRIEND_BONUS)
end

local function income(s: Session): number
	return Logic.income(s.state) * cashBoost(s)
end

local function serverLuckLeft(): number
	return math.max(0, ((workspace:GetAttribute("ServerLuck") :: number?) or 0) - os.time())
end

-- Luck before the throw itself is counted. Boosts add up instead of multiplying, so they can not explode.
local function baseLuck(s: Session): number
	return 1 + (if s.passes.luck15 then 0.5 else 0) + (if s.passes.luck3 then 2 else 0) + (if s.passes.vip then 0.5 else 0)
		+ (if serverLuckLeft() > 0 then 1 else 0) + (if (Logic.event(os.time())) then 1 else 0)
end

-- Asks Roblox which passes the player owns. If it can not answer, what was known stays.
local function checkPasses(player: Player, s: Session)
	local hadVip = s.passes.vip
	for _, pass in Config.Passes do
		if pass.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			if ok then
				s.passes[pass.key] = owns or nil
			end
		end
	end
	s.auto = s.auto and s.passes.auto == true
	player:SetAttribute("VIP", s.passes.vip)
	if s.passes.vip ~= hadVip and player.Character then
		World.crown(player.Character, s.passes.vip == true)
	end
end

local function checkPolicy(player: Player, s: Session)
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	s.restricted = not ok or policy.ArePaidRandomItemsRestricted ~= false -- unsure counts as restricted
end

-- Everyone's cash bonus for friends in this server.
local function checkFriends()
	for player, s in table.clone(sessions) do
		local count = 0
		for other in table.clone(sessions) do
			if other ~= player then
				local ok, friends = pcall(function()
					return player:IsFriendsWithAsync(other.UserId)
				end)
				count += if ok and friends then 1 else 0
			end
		end
		s.friends = math.min(count, Config.FRIEND_MAX)
	end
end

local function send(player: Player, s: Session)
	local view = table.clone(s.state)
	view.receipts = {}
	Remotes.State:FireClient(player, view, income(s), s.plot, {
		passes = s.passes, auto = s.auto, friends = s.friends, restricted = s.restricted, luck = baseLuck(s),
	})
end

-- Moves the tutorial on and counts the steps that were just finished.
local function checkTutorial(player: Player, s: Session, threw: boolean)
	local before = s.state.tutorial
	Logic.tutorial(s.state, threw)
	for step = before + 1, s.state.tutorial do
		Analytics.tutorial(player, step)
	end
end

-- Rebuilds only the pen slots whose pixel changed.
local function drawPen(s: Session)
	local folder = World.pen(s.plot)
	local pen = Logic.pen(s.state)
	for slot = 1, Config.MAX_SLOTS do
		local entry = pen[slot]
		-- The price tag is part of the model, so a new bonus means a new model.
		local key = if entry then entry.key .. " " .. entry.income else ""
		if s.penKeys[slot] ~= key then
			s.penKeys[slot] = key
			local old = folder:FindFirstChild("Slot" .. slot)
			if old then
				old:Destroy()
			end
			if entry then
				local _, columns, rows = Sprites.cells(entry.species, entry.tier)
				local big = if entry.size > 0 then Config.Sizes[entry.size].scale else 1
				local size = Layout.rackPixel(columns, Sprites.PIXEL[entry.tier]) * big
				-- Big ones stand a little further back, so they do not cut through their neighbours.
				local base = Layout.slotCFrame(s.plot, slot) * CFrame.new(0, 0, (big - 1) * 2 + slot % 2 * 0.1)
				local model = PixelModel.build(entry.species, entry.tier, base, size, entry.finish)
				local mutation = Logic.mutationName(entry.size, entry.finish)
				local special = Config.Finishes[entry.finish] or Config.Sizes[entry.size]
				local anchor = model:FindFirstChildWhichIsA("BasePart") :: BasePart
				local tier = Config.Tiers[entry.tier]
				PixelModel.label(
					model, anchor,
					tier.name .. " " .. Sprites.List[entry.species].name,
					"$" .. Logic.short(entry.income) .. "/s", PixelModel.rgb(tier.color),
					base.Position + Vector3.new(0, rows * size + (if special then 1.9 else 1.3), 0),
					if special then mutation else nil, if special then PixelModel.rgb(special.color) else nil
				)
				model.Name = "Slot" .. slot
				model.Parent = folder
			end
		end
	end
end

local function distanceTo(player: Player, at: Vector3): number
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if rootPart and rootPart:IsA("BasePart") then
		local offset = rootPart.Position - at
		return Vector3.new(offset.X, 0, offset.Z).Magnitude
	end
	return math.huge
end

-- Puts the player's current Bit in their right hand, where everyone can see it.
local function holdBit(player: Player)
	local s, character = sessions[player], player.Character
	if not s or not character then
		return
	end
	local old = character:FindFirstChild("HeldBit")
	if old then
		old:Destroy()
	end
	local hand = character:FindFirstChild("RightHand")
	local reach = -0.9
	if not hand then -- R6 has one long arm part instead of a hand
		hand = character:FindFirstChild("Right Arm")
		reach = -1.8
	end
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local model = PixelModel.buildBit(s.state.bit, hand.CFrame * CFrame.new(0, reach, -0.2), 0.24)
	model.Name = "HeldBit"
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.Massless = true
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = hand, part
			weld.C0 = hand.CFrame:ToObjectSpace(part.CFrame)
			weld.Parent = part
			part.Anchored = false
		end
	end
	model.Parent = character
end

local function toPlot(player: Player, character: Model)
	local s = sessions[player]
	if s then
		task.wait() -- let Roblox finish its own spawn placement first
		if character.Parent then
			character:PivotTo(Layout.spawnCFrame(s.plot))
			local _ = character:WaitForChild("RightHand", 3) or character:FindFirstChild("Right Arm")
			if player.Character == character then
				holdBit(player)
				World.crown(character, s.passes.vip == true)
			end
		end
	end
end

local function join(player: Player)
	if sessions[player] then
		return
	end
	local plot: number? = nil
	for i = 1, Layout.PLOTS do
		if not plotUsed[i] then
			plot = i
			break
		end
	end
	if not plot then
		player:Kick("This server is full, please rejoin!")
		return
	end
	plotUsed[plot] = true
	local ds, visit = store, HttpService:GenerateGUID(false)
	local raw, loaded = nil, false
	if ds then
		raw, loaded = Saves.open(ds, "p" .. player.UserId, player.UserId, visit, function()
			Remotes.Notice:FireClient(player, "Finishing the save from your last server...")
		end, function()
			return player.Parent ~= nil
		end)
	end
	if not player.Parent then -- left while loading
		plotUsed[plot] = nil
		if ds and loaded then
			Saves.write(ds, "p" .. player.UserId, player.UserId, visit, nil, true)
		end
		return
	end
	local s: Session = {
		state = Logic.sanitize(raw), plot = plot, canSave = loaded, visit = visit, busyUntil = 0,
		lastAction = 0, penKeys = {}, passes = {}, auto = false, aim = 0,
		friends = 0, restricted = true,
	}
	sessions[player] = s
	World.setOwner(plot, player)

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Cash", "Power", "Reboots" } do
		local v = Instance.new("StringValue")
		v.Name = name
		v.Parent = stats
	end
	stats.Parent = player

	drawPen(s)
	player.CharacterAdded:Connect(function(character)
		toPlot(player, character)
	end)
	-- Loading the avatar can replace the hand, so put the Bit back afterwards.
	player.CharacterAppearanceLoaded:Connect(function()
		holdBit(player)
		if player.Character then
			World.crown(player.Character, s.passes.vip == true)
		end
	end)
	if player.Character then
		task.spawn(toPlot, player, player.Character)
	end
	task.spawn(checkFriends)
	checkPasses(player, s)
	checkPolicy(player, s)
	local offline = Logic.offlineCash(s.state, os.time()) * cashBoost(s)
	s.state.lastSeen = os.time()
	if offline > 0 then
		s.state.cash += offline
		Remotes.Notice:FireClient(player, "Your pixels earned $" .. Logic.short(offline) .. " while you were away!")
	end
	if store and not loaded then
		s.state.tutorial = #Config.Tutorial -- probably not a new player
		Remotes.Notice:FireClient(player, "Could not load your save. Progress this session will not be saved.")
	end
	if s.state.tutorial == 0 then
		Analytics.tutorial(player, 0)
	end
	send(player, s)
end

function leave(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	sessions[player] = nil
	World.pen(s.plot):ClearAllChildren()
	World.setOwner(s.plot, nil)
	plotUsed[s.plot] = nil
	task.spawn(checkFriends)
	save(player, s, true)
end

local function inReach(player: Player, s: Session): boolean
	return distanceTo(player, Layout.throwOrigin(s.plot)) <= 45
end

local function throwBit(player: Player, s: Session, accuracy: number, aim: unknown)
	local st = s.state
	local acc = math.clamp(accuracy, 0, 1)
	local power = st.power
	if type(aim) == "number" and Config.Zones[aim] then -- throwing shorter on purpose
		power = Logic.aimPower(power, aim)
	end
	local studs = Logic.distance(power, acc)
	local zone = Logic.zoneAt(studs)
	local flight = Logic.flightTime(studs) / (if s.passes.fast then Config.FAST_THROW else 1)
	local storm = (Logic.event(os.time()))
	local boost = baseLuck(s) * Logic.flightLuck(acc, zone)
	local function rand()
		return rng:NextNumber()
	end
	if Logic.zonesFound(st)[zone] == 0 then
		Analytics.zone(player, zone)
	end
	local function catch(minTier: number): Logic.Catch
		local species, tier, chance = Logic.roll(rand, zone, Config.Bits[st.bit].luck, minTier, boost)
		local size, finish, mutationChance = Logic.mutate(rand, boost, storm)
		local isNew = Logic.add(st, species, tier, size, finish)
		return { species = species, tier = tier, size = size, finish = finish, chance = chance * mutationChance, isNew = isNew }
	end
	local function worth(c: Logic.Catch): number
		return Logic.incomeOf(c.species, c.tier, c.size, c.finish)
	end
	local best = catch(math.max(1, table.remove(st.lucky) or 1, if st.throws == 0 then Config.FIRST_THROW_TIER else 1))
	local second: Logic.Catch? = if s.passes.double then catch(1) else nil
	if second and worth(second) > worth(best) then
		best, second = second, best
	end
	st.last = Logic.key(best.species, best.tier, best.size, best.finish)
	local tier = if second then math.max(best.tier, second.tier) else best.tier
	local mutated = best.size + best.finish > 0
	local reveal = Logic.revealTime(best.tier, mutated)
	s.busyUntil = os.clock() + Config.WINDUP_SECONDS + flight + reveal - 0.3 -- small allowance for lag
	st.throws += 1
	checkTutorial(player, s, true)
	Logic.newDay(st, Logic.dayOf(os.time()))
	Logic.questThrow(st, acc >= Config.PERFECT, tier)
	Remotes.ThrowFx:FireAllClients(player, {
		plot = s.plot, bit = st.bit, studs = studs, sideways = rng:NextNumber(-10, 10), flight = flight,
		catch = best, second = second, luck = boost, perfect = acc >= Config.PERFECT, zone = zone,
	})
	task.delay(Config.WINDUP_SECONDS + flight + reveal - 0.4, function() -- update the pen once the reveal has happened
		if sessions[player] ~= s then
			return
		end
		drawPen(s)
		send(player, s)
		for _, c in { best, second } :: { any } do
			if c.chance <= Config.LUCKY_CATCH then
				Remotes.Notice:FireAllClients(player.DisplayName, "lucky", c)
			end
		end
	end)
end

Remotes.Throw.OnServerEvent:Connect(function(player: Player, accuracy: unknown, aim: unknown)
	local s = sessions[player]
	if not s or s.auto or type(accuracy) ~= "number" or accuracy ~= accuracy or os.clock() < s.busyUntil then
		return
	end
	if not inReach(player, s) then
		Remotes.Notice:FireClient(player, "Go back to your own rack to throw!", "error")
		return
	end
	throwBit(player, s, accuracy, aim)
end)

-- Auto throw runs here, so only the pass can switch it on.
task.spawn(function()
	while true do
		task.wait(0.25)
		for player, s in sessions do
			-- The pause lets the thrower see the field, and reach the menus, between throws.
			if s.auto and s.passes.auto and os.clock() > s.busyUntil + 1 and inReach(player, s) then
				throwBit(player, s, Config.AUTO_ACCURACY, s.aim)
			end
		end
	end
end)

Remotes.Action.OnServerEvent:Connect(function(player: Player, kind: unknown, value: unknown)
	local s = sessions[player]
	if s and kind == "aim" then
		s.aim = if type(value) == "number" and Config.Zones[value] then value else 0
		return
	end
	if not s or type(kind) ~= "string" or os.clock() - s.lastAction < 0.1 then
		return
	end
	s.lastAction = os.clock()
	if kind == "autoOn" then
		if s.passes.auto then
			s.auto = true
			if not inReach(player, s) then
				Remotes.Notice:FireClient(player, "Auto throw starts when you are back at your rack")
			end
		end
	elseif kind == "autoOff" then
		s.auto = false
	elseif kind == "sell" then
		local value, count = Logic.sellExtras(s.state)
		Remotes.Notice:FireClient(player, if count > 0 then "Sold " .. count .. " pixels for $" .. Logic.short(value) else "No spare pixels to sell", if count > 0 then "sell" else "error")
	elseif kind == "home" then
		if player.Character then
			player.Character:PivotTo(Layout.spawnCFrame(s.plot))
		end
	elseif kind == "best" then
		Logic.equipBest(s.state)
		drawPen(s)
	elseif kind == "pickup" or kind == "place" then
		local ok = false
		if type(value) == "string" then
			ok = if kind == "place" then Logic.place(s.state, value) else Logic.pickUp(s.state, value)
		end
		if ok then
			drawPen(s)
		elseif kind == "place" then
			Remotes.Notice:FireClient(player, "Your rack is full of pixels you placed. Pick one up first!", "error")
		end
	elseif kind == "sellOne" then
		local price = if type(value) == "string" then Logic.sellOne(s.state, value) else nil
		if price then
			drawPen(s)
			Remotes.Notice:FireClient(player, "Sold for $" .. Logic.short(price), "sell")
		end
	elseif kind == "claim" then
		local cash, count = 0, 0
		if type(value) == "string" then
			cash, count = Logic.claimIndex(s.state, value)
		end
		if count > 0 then
			Analytics.event(player, "Reward", count, "Index")
			Remotes.Notice:FireClient(player, "INDEX REWARD  +$" .. Logic.short(cash), "buy")
		end
	elseif kind == "fuse" then
		local caught = if type(value) == "string" then Logic.fuse(s.state, value) else nil
		if caught then
			drawPen(s)
			Analytics.event(player, "Fuse", 1, Config.Tiers[caught.tier].name)
			Remotes.Notice:FireClient(player, "FUSED!", "catch", { caught })
		else
			Remotes.Notice:FireClient(player, "You need " .. Config.FUSE_COUNT .. " of the same pixel", "error")
		end
	elseif kind == "chest" then
		if distanceTo(player, Layout.chest(s.plot)) > 16 then
			Remotes.Notice:FireClient(player, "Walk to your chest to open it", "error")
		else
			local cash, power = Logic.claimChest(s.state, os.time())
			if cash and power then
				Analytics.event(player, "Reward", 1, "Chest")
				Remotes.Notice:FireClient(player, "+$" .. Logic.short(cash) .. "  +" .. Logic.short(power) .. " POWER", "buy")
			else
				Remotes.Notice:FireClient(player, "The chest is still filling up", "error")
			end
		end
	elseif kind == "daily" or string.match(kind, "^quest[123]$") then
		local day = Logic.dayOf(os.time())
		Logic.newDay(s.state, day)
		local cash, power
		if kind == "daily" then
			cash, power = Logic.claimDaily(s.state, day)
		else
			cash, power = Logic.claimQuest(s.state, tonumber(string.sub(kind, 6)) :: number)
		end
		if cash and power then
			Analytics.event(player, "Reward", 1, if kind == "daily" then "Day " .. Logic.dailyStep(s.state, day) else "Quest")
			Remotes.Notice:FireClient(player, "+$" .. Logic.short(cash) .. "  +" .. Logic.short(power) .. " POWER", "buy")
		end
	elseif kind == "reboot" then
		if os.clock() < s.busyUntil then
			Remotes.Notice:FireClient(player, "Wait for your throw to finish!", "error")
		elseif not Logic.reboot(s.state) then
			Remotes.Notice:FireClient(player, "You need " .. Logic.short(Logic.rebootPower(s.state)) .. " Power to reboot!", "error")
		else
			Analytics.event(player, "Reboot", s.state.reboots, "Reboot " .. s.state.reboots)
			drawPen(s)
			holdBit(player)
			if player.Character then
				player.Character:PivotTo(Layout.spawnCFrame(s.plot))
			end
			for _, other in Players:GetPlayers() do
				if other == player then
					Remotes.Notice:FireClient(player, "", "reboot")
				else
					Remotes.Notice:FireClient(other, player.DisplayName .. " did Reboot " .. s.state.reboots .. "!", "rare")
				end
			end
			task.spawn(save, player, s, false)
		end
	elseif kind == "bit" or kind == "trainer" or kind == "slots" then
		if not Logic.buy(s.state, kind) then
			Remotes.Notice:FireClient(player, "Not enough cash!", "error")
		else
			local bought = if kind == "bit"
				then Config.Bits[s.state.bit].name
				elseif kind == "trainer" then Config.Trainers[s.state.trainer].name
				else "Rack " .. s.state.slots
			Analytics.event(player, "Upgrade", 1, bought)
			Remotes.Notice:FireClient(player, "UPGRADED!", "buy")
			if kind == "slots" then
				drawPen(s)
			elseif kind == "bit" then
				holdBit(player)
			end
		end
	end
	checkTutorial(player, s, false)
	send(player, s)
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, _, bought)
	local s = sessions[player]
	if bought and s then
		checkPasses(player, s) -- the event alone is not proof of a purchase
		send(player, s)
	end
end)

-- Hands out a bought product. Only call this once per receipt.
local function grant(player: Player, s: Session, product: Config.Product)
	local st = s.state
	local function rand()
		return rng:NextNumber()
	end
	if product.minutes then
		workspace:SetAttribute("ServerLuck", os.time() + serverLuckLeft() + product.minutes * 60)
		Remotes.Notice:FireAllClients(player.DisplayName .. " gave everyone +1 LUCK for " .. product.minutes .. " minutes!", "rare")
	elseif product.reward then
		local cash, power = Logic.give(st, product.reward)
		Remotes.Notice:FireClient(player, if power > 0 then "+" .. Logic.short(power) .. " POWER" else "+$" .. Logic.short(cash), "buy")
	elseif product.egg then
		local caught = {}
		for i = 1, product.count or 1 do
			caught[i] = Logic.hatch(st, product.egg, rand)
		end
		Remotes.Notice:FireClient(player, product.name, "catch", caught)
	elseif product.key == "reroll" then
		if not st.inv[st.last] then -- fused or sold in the meantime: use the best pixel instead
			local pen = Logic.pen(st)
			st.last = if pen[1] then pen[1].key else ""
		end
		Remotes.Notice:FireClient(player, "RE-ROLLED! You keep the better one", "catch", { Logic.reroll(st, rand) })
	end
	drawPen(s)
end

-- Roblox calls this for every purchase until it hears that it was granted, also after rejoining.
-- The receipt is saved together with what was bought, so nothing is lost and nothing is given twice.
MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local s = player and sessions[player]
	if not player or not s or not s.canSave then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local receipts = s.state.receipts
	if not table.find(receipts, info.PurchaseId) then
		local product: Config.Product? = nil
		for _, p in Config.Products do
			if p.id ~= 0 and p.id == info.ProductId then
				product = p
			end
		end
		if not product then
			warn("Unknown product:", info.ProductId)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		table.insert(receipts, info.PurchaseId)
		if #receipts > 100 then
			table.remove(receipts, 1)
		end
		grant(player, s, product)
		send(player, s)
	end
	return if save(player, s, false) == "ok"
		then Enum.ProductPurchaseDecision.PurchaseGranted
		else Enum.ProductPurchaseDecision.NotProcessedYet
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

task.spawn(function() -- income and training, once a second
	while true do
		local dt = task.wait(1)
		for player, s in sessions do
			s.state.cash += income(s) * dt
			Logic.newDay(s.state, Logic.dayOf(os.time()))
			-- The fence stops everyone; this catches whoever gets past it anyway.
			local character = player.Character
			if character and character:GetPivot().Position.Z > Layout.FENCE_Z + 3 then
				character:PivotTo(Layout.spawnCFrame(s.plot))
				Remotes.Notice:FireClient(player, "Stay behind the throwing line!", "error")
			end
			if distanceTo(player, Layout.trainPad(s.plot)) < 8 then
				Logic.questTrain(s.state, dt)
				Logic.train(s.state, dt, if s.passes.power2 then 2 else 1)
			end
			checkTutorial(player, s, false)
			World.setIncome(s.plot, player, "$" .. Logic.short(income(s)) .. "/s")
			local stats = player:FindFirstChild("leaderstats")
			if stats then
				(stats:FindFirstChild("Cash") :: StringValue).Value = Logic.short(math.floor(s.state.cash));
				(stats:FindFirstChild("Power") :: StringValue).Value = Logic.short(math.floor(s.state.power));
				(stats:FindFirstChild("Reboots") :: StringValue).Value = tostring(s.state.reboots)
			end
			send(player, s)
		end
	end
end)

task.spawn(function() -- refunds and free trials can end a pass while playing
	while true do
		task.wait(300)
		for player, s in table.clone(sessions) do
			task.spawn(checkPasses, player, s)
		end
	end
end)

task.spawn(function() -- autosave
	while true do
		task.wait(90)
		for player, s in table.clone(sessions) do
			task.spawn(save, player, s, false)
		end
	end
end)

game:BindToClose(function()
	for player in table.clone(sessions) do
		task.spawn(leave, player)
	end
	-- Also waits for players who left just before the server closed.
	local deadline = os.clock() + 28
	while Saves.busy() and os.clock() < deadline do
		task.wait(0.1)
	end
end)
