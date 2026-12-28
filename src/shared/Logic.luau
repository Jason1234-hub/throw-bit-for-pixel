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
	inv: { [string]: number }, -- "species:tier" -> how many you own
	index: { [string]: boolean }, -- everything ever collected
}
export type Entry = { key: string, species: number, tier: number, income: number }

function Logic.newState(): State
	return {
		cash = 0, power = Config.START_POWER, bit = 1, trainer = 1, slots = Config.START_SLOTS,
		throws = 0, lastSeen = 0, reboots = 0, inv = {}, index = {},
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
