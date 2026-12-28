--!strict
-- Pure game rules: no Roblox services, so tests/ can run them outside Studio.
local Config = require("./Config")
local Sprites = require("./Sprites")

local Logic = {}

export type State = {
	cash: number,
	power: number,
	bit: number,
	trainer: number,
	slots: number,
	throws: number,
	lastSeen: number,
	reboots: number,
	tutorial: number, -- steps done
	dailyDay: number, -- the day (UTC, counted from 1970) of the last daily reward
	streak: number,
	questDay: number,
	quests: { number }, -- progress of today's three; -1 = claimed
	lucky: { number }, -- lucky throws waiting: the lowest tier of each, best one last
	inv: { [string]: number }, -- "species:tier" -> how many you own
	index: { [string]: boolean }, -- everything ever collected
}
export type Entry = { key: string, species: number, tier: number, income: number }

function Logic.newState(): State
	return {
		cash = 0, power = Config.START_POWER, bit = 1, trainer = 1, slots = Config.START_SLOTS,
		throws = 0, lastSeen = 0, reboots = 0, tutorial = 0,
		dailyDay = 0, streak = 0, questDay = 0, quests = { 0, 0, 0 }, lucky = {}, inv = {}, index = {},
	}
end

function Logic.key(species: number, tier: number): string
	return species .. ":" .. tier
end

function Logic.parseKey(key: string): (number?, number?)
	local a, b = string.match(key, "^(%d+):(%d+)$")
	local species, tier = tonumber(a), tonumber(b)
	if species and tier and Sprites.List[species] and Config.Tiers[tier] then
		return species, tier
	end
	return nil, nil
end

-- Repairs saved data: fills in new fields and drops anything invalid.
function Logic.sanitize(raw: any): State
	local st = Logic.newState()
	if type(raw) ~= "table" then
		return st
	end
	local function num(name: string, low: number, high: number, whole: boolean): number
		local v: any = raw[name]
		if type(v) ~= "number" or v ~= v then
			return (st :: any)[name]
		end
		v = math.clamp(v, low, high)
		return if whole then math.floor(v) else v
	end
	st.cash = num("cash", 0, 1e300, false)
	st.power = num("power", Config.START_POWER, 1e300, false)
	st.bit = num("bit", 1, #Config.Bits, true)
	st.trainer = num("trainer", 1, #Config.Trainers, true)
	st.slots = num("slots", Config.START_SLOTS, Config.MAX_SLOTS, true)
	st.throws = num("throws", 0, 1e15, true)
	st.lastSeen = num("lastSeen", 0, 1e12, true)
	st.reboots = num("reboots", 0, 1e4, true)
	st.tutorial = num("tutorial", 0, #Config.Tutorial, true)
	if type(raw.tutorial) ~= "number" and st.throws > 0 then
		st.tutorial = #Config.Tutorial -- played before there was a tutorial
	end
	st.dailyDay = num("dailyDay", 0, 1e6, true)
	st.streak = num("streak", 0, 1e6, true)
	st.questDay = num("questDay", 0, 1e6, true)
	for _, tier in (if type(raw.lucky) == "table" then raw.lucky else {}) :: any do
		if type(tier) == "number" and Config.Tiers[tier] and #st.lucky < 50 then
			table.insert(st.lucky, tier)
		end
	end
	table.sort(st.lucky)
	for i in st.quests do
		local v = if type(raw.quests) == "table" then raw.quests[i] else nil
		if type(v) == "number" and v == v then
			st.quests[i] = math.clamp(v, -1, 1e6)
		end
	end
	for key, count in (if type(raw.inv) == "table" then raw.inv else {}) :: any do
		if type(key) == "string" and Logic.parseKey(key) and type(count) == "number" and (count :: number) >= 1 then
			st.inv[key] = math.floor(count)
			st.index[key] = true
		end
	end
	for key in (if type(raw.index) == "table" then raw.index else {}) :: any do
		if type(key) == "string" and Logic.parseKey(key) then
			st.index[key] = true
		end
	end
	return st
end

function Logic.incomeOf(species: number, tier: number): number
	local sp = Sprites.List[species]
	return Config.Zones[sp.zone].base * sp.mult * Config.Tiers[tier].mult
end

-- Distance is logarithmic: 10x the power = one zone further.
function Logic.distance(power: number, accuracy: number): number
	local mult = 0.25 + 0.75 * math.clamp(accuracy, 0, 1)
	if accuracy >= Config.PERFECT then
		mult = Config.PERFECT_BONUS
	end
	local studs = Config.ZONE_LENGTH * (math.log10(power * mult) - 0.4)
	return math.clamp(studs, 8, Config.ZONE_LENGTH * #Config.Zones - 4)
end

-- Holds Power back so that a throw of any accuracy lands in this zone, if the player can reach it.
function Logic.aimPower(power: number, zone: number): number
	return math.min(power, 10 ^ (zone + 0.37) / Config.PERFECT_BONUS)
end

function Logic.zoneAt(studs: number): number
	return math.clamp(math.floor(studs / Config.ZONE_LENGTH) + 1, 1, #Config.Zones)
end

function Logic.flightTime(studs: number): number
	return 1.1 + studs / Config.ZONE_LENGTH / 4.5 -- the same time per zone however long zones are
end

-- Rarer pixels take longer: the graphics upgrade one tier at a time.
function Logic.climbStep(tier: number): number
	return if tier >= 6 then 0.24 else 0.17
end
function Logic.revealTime(tier: number): number
	return Config.REVEAL_SECONDS + (tier - 1) * Logic.climbStep(tier) + (if tier >= 6 then 1 else 0)
end

-- Chance (0..1) of every tier at a given luck. The shop shows these numbers.
function Logic.odds(luck: number): { number }
	local total = 0
	local out: { number } = {}
	for i, tier in Config.Tiers do
		out[i] = tier.weight * luck ^ (i - 1)
		total += out[i]
	end
	for i in out do
		out[i] /= total
	end
	return out
end

-- rand returns 0..1. Gives back species id and tier.
function Logic.roll(rand: () -> number, zone: number, luck: number, minTier: number): (number, number)
	local pick, tier = rand(), 1
	for i, chance in Logic.odds(luck) do
		tier = i
		pick -= chance
		if pick < 0 then
			break
		end
	end
	local choices: { number } = {}
	for id, sp in Sprites.List do
		if sp.zone == zone then
			table.insert(choices, id)
		end
	end
	-- Creatures are listed from common to uncommon within a zone.
	local total = 0
	for i in choices do
		total += Config.SPECIES_CHANCE[i]
	end
	local species = choices[1]
	local which = rand() * total
	for i, id in choices do
		species = id
		which -= Config.SPECIES_CHANCE[i]
		if which < 0 then
			break
		end
	end
	return species, math.max(tier, minTier)
end

function Logic.add(st: State, species: number, tier: number): boolean
	local key = Logic.key(species, tier)
	local isNew = not st.index[key]
	st.inv[key] = (st.inv[key] or 0) + 1
	st.index[key] = true
	return isNew
end

-- Multiplies all cash and Power earned.
function Logic.rebootBonus(reboots: number): number
	return 1 + reboots * Config.REBOOT_BONUS
end

-- How many different creatures of each zone have been found, at any bit depth.
function Logic.zonesFound(st: State): ({ number }, { [number]: boolean })
	local found: { number } = table.create(#Config.Zones, 0)
	local seen: { [number]: boolean } = {}
	for key in st.index do
		local species = Logic.parseKey(key)
		if species and not seen[species] then
			seen[species] = true
			found[Sprites.List[species].zone] += 1
		end
	end
	return found, seen
end

function Logic.zoneSize(zone: number): number
	local size = 0
	for _, sp in Sprites.List do
		if sp.zone == zone then
			size += 1
		end
	end
	return size
end

function Logic.indexBonus(st: State): number
	local bonus = 1
	for zone, found in Logic.zonesFound(st) do
		if found >= Logic.zoneSize(zone) then
			bonus += Config.INDEX_BONUS
		end
	end
	return bonus
end

-- Everything that multiplies cash and Power, apart from game passes.
function Logic.bonus(st: State): number
	return Logic.rebootBonus(st.reboots) * Logic.indexBonus(st)
end

-- 1.5 -> "x1.5", 1.575 -> "x1.58"
function Logic.times(bonus: number): string
	return "x" .. string.gsub(string.gsub(string.format("%.2f", bonus), "0+$", ""), "%.$", "")
end

function Logic.rebootPower(st: State): number
	return Config.REBOOT_POWER * Config.REBOOT_POWER_GROWTH ^ st.reboots
end

-- Starts over with a bigger bonus. Pixels stay, and so does the rack: if it shrank,
-- the best pixels would count as spares and could be sold by accident.
function Logic.reboot(st: State): boolean
	if st.power < Logic.rebootPower(st) then
		return false
	end
	local fresh = Logic.newState()
	st.cash, st.power, st.bit, st.trainer = fresh.cash, fresh.power, fresh.bit, fresh.trainer
	st.reboots += 1
	return true
end

-- The pen always shows your best pixels, one entry per slot.
function Logic.pen(st: State): { Entry }
	local all: { Entry } = {}
	local bonus = Logic.bonus(st)
	for key, count in st.inv do
		local species, tier = Logic.parseKey(key)
		if species and tier then
			for _ = 1, math.min(count, st.slots) do
				table.insert(all, { key = key, species = species, tier = tier, income = Logic.incomeOf(species, tier) * bonus })
			end
		end
	end
	table.sort(all, function(p: Entry, q: Entry)
		if p.income ~= q.income then
			return p.income > q.income
		end
		return p.key < q.key
	end)
	local out = {}
	for i = 1, math.min(st.slots, #all) do
		out[i] = all[i]
	end
	return out
end

function Logic.income(st: State): number
	local total = 0
	for _, e in Logic.pen(st) do
		total += e.income
	end
	return total
end

local function leftovers(st: State): ({ [string]: number }, number, number)
	local keep: { [string]: number } = {}
	for _, e in Logic.pen(st) do
		keep[e.key] = (keep[e.key] or 0) + 1
	end
	local value, sold, bonus = 0, 0, Logic.bonus(st)
	for key, count in st.inv do
		local extra = count - (keep[key] or 0)
		local species, tier = Logic.parseKey(key)
		if extra > 0 and species and tier then
			sold += extra
			value += extra * Logic.incomeOf(species, tier) * bonus * Config.SELL_SECONDS
		end
	end
	return keep, value, sold
end

function Logic.sellValue(st: State): (number, number)
	local _, value, count = leftovers(st)
	return value, count
end

function Logic.sellExtras(st: State): (number, number)
	local keep, value, count = leftovers(st)
	st.inv = keep
	st.cash += value
	return value, count
end

function Logic.nextCost(st: State, kind: string): number?
	if kind == "bit" then
		local n = Config.Bits[st.bit + 1]
		return if n then n.cost else nil
	elseif kind == "trainer" then
		local n = Config.Trainers[st.trainer + 1]
		return if n then n.cost else nil
	elseif kind == "slots" then
		return if st.slots < Config.MAX_SLOTS then Config.slotCost(st.slots) else nil
	end
	return nil
end

function Logic.buy(st: State, kind: string): boolean
	local cost = Logic.nextCost(st, kind)
	if not cost or st.cash < cost then
		return false
	end
	st.cash -= cost
	if kind == "bit" then
		st.bit += 1
	elseif kind == "trainer" then
		st.trainer += 1
	else
		st.slots += 1
	end
	return true
end

---------------------------------------------------------------- Tutorial
-- Moves past every step that is done. threw = the player has just thrown.
function Logic.tutorial(st: State, threw: boolean)
	local done = {
		st.throws > 0,
		st.power >= Config.TUTORIAL_POWER[1],
		st.trainer > 1,
		st.power >= Config.TUTORIAL_POWER[2],
		threw,
	}
	while done[st.tutorial + 1] do
		st.tutorial += 1
	end
end

---------------------------------------------------------------- Daily reward and quests
function Logic.dayOf(now: number): number
	return now // 86400
end

function Logic.quests(day: number): { Config.Quest }
	local out = {}
	for i, group in Config.Quests do
		out[i] = group[day // 2 ^ (i - 1) % #group + 1]
	end
	return out
end

-- Starts a new set of quests when the day changes.
function Logic.newDay(st: State, day: number)
	if day > st.questDay then
		st.questDay = day
		st.quests = { 0, 0, 0 }
	end
end

local function advance(st: State, kind: string, amount: number)
	for i, quest in Logic.quests(st.questDay) do
		if quest.kind == kind and st.quests[i] >= 0 then
			st.quests[i] = math.min(st.quests[i] + amount, quest.goal)
		end
	end
end

function Logic.questTrain(st: State, seconds: number)
	advance(st, "train", seconds)
end

function Logic.questThrow(st: State, perfect: boolean, tier: number)
	advance(st, "throw", 1)
	if perfect then
		advance(st, "perfect", 1)
		advance(st, "row", 1)
	else
		for i, quest in Logic.quests(st.questDay) do -- a miss breaks an unfinished row
			if quest.kind == "row" and st.quests[i] >= 0 and st.quests[i] < quest.goal then
				st.quests[i] = 0
			end
		end
	end
	for lowest = 3, tier do
		advance(st, "tier" .. lowest, 1)
	end
end

-- What a reward is worth to this player right now.
function Logic.rewardWorth(st: State, reward: Config.Reward): (number, number)
	local cash = math.max(25 * reward.cash, math.floor(Logic.income(st) * reward.cash * 60))
	return cash, math.floor(Config.Trainers[st.trainer].gain * Logic.bonus(st) * reward.power * 60)
end

local function addLucky(st: State, tier: number)
	if tier > 0 then
		table.insert(st.lucky, tier)
		table.sort(st.lucky)
	end
end

local function give(st: State, reward: Config.Reward): (number, number)
	local cash, power = Logic.rewardWorth(st, reward)
	st.cash += cash
	st.power += power
	addLucky(st, reward.lucky)
	return cash, power
end

-- The place in Config.Daily of the reward for this day (claimed already or not).
function Logic.dailyStep(st: State, day: number): number
	local streak = if day <= st.dailyDay then st.streak elseif day == st.dailyDay + 1 then st.streak + 1 else 1
	return math.max(streak - 1, 0) % #Config.Daily + 1
end

function Logic.claimDaily(st: State, day: number): (number?, number?)
	if day <= st.dailyDay then
		return nil, nil
	end
	local reward = Config.Daily[Logic.dailyStep(st, day)]
	st.streak = if day == st.dailyDay + 1 then st.streak + 1 else 1
	st.dailyDay = day
	return give(st, reward)
end

function Logic.claimQuest(st: State, i: number): (number?, number?)
	local quest = Logic.quests(st.questDay)[i]
	if not quest or st.quests[i] < quest.goal then
		return nil, nil
	end
	st.quests[i] = -1
	if st.quests[1] < 0 and st.quests[2] < 0 and st.quests[3] < 0 then
		addLucky(st, Config.QUEST_ALL_LUCKY)
	end
	return give(st, Config.QUEST_REWARD)
end

-- How many rewards are waiting to be claimed.
function Logic.claimable(st: State, day: number): number
	local count = if day > st.dailyDay then 1 else 0
	for i, quest in Logic.quests(st.questDay) do
		if st.quests[i] >= quest.goal then
			count += 1
		end
	end
	return count
end

function Logic.offlineCash(st: State, now: number): number
	if st.lastSeen <= 0 then
		return 0
	end
	local away = math.clamp(now - st.lastSeen, 0, Config.OFFLINE_MAX_SECONDS)
	return if away < 60 then 0 else away * Logic.income(st) * Config.OFFLINE_RATE
end

local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi" }
function Logic.short(n: number): string
	if n < 1000 then
		return if n == math.floor(n) then tostring(math.floor(n)) else string.format("%.1f", n)
	end
	local i = 1
	while n >= 999.95 and i < #SUFFIX do
		n /= 1000
		i += 1
	end
	return string.format("%.1f", n) .. SUFFIX[i]
end

return Logic
