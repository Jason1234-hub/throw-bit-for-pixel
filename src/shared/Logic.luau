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
	bag: { [string]: number }, -- pixels taken off the rack by hand; never sold together with the spares
	pins: { [string]: number }, -- pixels put on the rack by hand
	index: { [string]: boolean }, -- everything ever collected, "species:tier"
	special: { [string]: boolean }, -- every finish ever collected, "species*finish"
	fresh: { [string]: boolean }, -- entries of both kinds whose reward is not claimed yet
	level: number, -- Overclock level
	xp: number, -- seconds of Overclock since the last level
	chestAt: number, -- when the free chest is full again
	last: string, -- the pixel a mutation re-roll works on
	receipts: { string }, -- Robux purchases already handed out
}
export type Entry = { key: string, species: number, tier: number, size: number, finish: number, income: number }
-- What one throw or egg gives. chance = how likely exactly this was.
export type Catch = { species: number, tier: number, size: number, finish: number, chance: number, isNew: boolean }

function Logic.newState(): State
	return {
		cash = 0, power = Config.START_POWER, bit = 1, trainer = 1, slots = Config.START_SLOTS,
		throws = 0, lastSeen = 0, reboots = 0, tutorial = 0,
		dailyDay = 0, streak = 0, questDay = 0, quests = { 0, 0, 0 }, lucky = {}, inv = {}, bag = {}, pins = {}, index = {}, special = {}, fresh = {},
		level = 1, xp = 0, chestAt = 0, last = "", receipts = {},
	}
end

-- "species:tier", or "species:tier:size:finish" for a mutated pixel (0 = none of that kind).
function Logic.key(species: number, tier: number, size: number?, finish: number?): string
	local plain = species .. ":" .. tier
	return if (size or 0) > 0 or (finish or 0) > 0 then plain .. ":" .. (size or 0) .. ":" .. (finish or 0) else plain
end

function Logic.parseKey(key: string): (number?, number?, number, number)
	local a, b, c, d = string.match(key, "^(%d+):(%d+):(%d+):(%d+)$")
	if not a then
		a, b = string.match(key, "^(%d+):(%d+)$")
	end
	local species, tier, size, finish = tonumber(a), tonumber(b), tonumber(c) or 0, tonumber(d) or 0
	if species and tier and Sprites.List[species] and Config.Tiers[tier] and size <= #Config.Sizes and finish <= #Config.Finishes then
		return species, tier, size, finish
	end
	return nil, nil, 0, 0
end

-- Index entry of a finish: any size and bit depth counts.
function Logic.finishKey(species: number, finish: number): string
	return species .. "*" .. finish
end
function Logic.parseFinish(key: string): (number?, number?)
	local a, b = string.match(key, "^(%d+)%*(%d+)$")
	local species, finish = tonumber(a), tonumber(b)
	if species and finish and Sprites.List[species] and Config.Finishes[finish] then
		return species, finish
	end
	return nil, nil
end

-- "MEGA GOLD", or "" without a mutation.
function Logic.mutationName(size: number, finish: number): string
	local words = {}
	if size > 0 then
		table.insert(words, Config.Sizes[size].name)
	end
	if finish > 0 then
		table.insert(words, Config.Finishes[finish].name)
	end
	return table.concat(words, " ")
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
	st.level = num("level", 1, 1e6, true)
	st.xp = num("xp", 0, 1e6, false)
	st.chestAt = num("chestAt", 0, 1e12, true)
	if type(raw.last) == "string" and Logic.parseKey(raw.last) then
		st.last = raw.last
	end
	for _, id in (if type(raw.receipts) == "table" then raw.receipts else {}) :: any do
		if type(id) == "string" then
			table.insert(st.receipts, id)
		end
	end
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
		if type(key) == "string" and type(count) == "number" and (count :: number) >= 1 then
			local species, tier, _, finish = Logic.parseKey(key)
			if species and tier then
				st.inv[key] = math.floor(count)
				st.index[Logic.key(species, tier)] = true
				if finish > 0 then
					st.special[Logic.finishKey(species, finish)] = true
				end
			end
		end
	end
	for key in (if type(raw.index) == "table" then raw.index else {}) :: any do
		if type(key) == "string" and Logic.parseKey(key) then
			st.index[key] = true
		end
	end
	for key in (if type(raw.special) == "table" then raw.special else {}) :: any do
		if type(key) == "string" and Logic.parseFinish(key) then
			st.special[key] = true
		end
	end
	for key in (if type(raw.fresh) == "table" then raw.fresh else {}) :: any do
		if type(key) == "string" and (st.index[key] or st.special[key]) then
			st.fresh[key] = true
		end
	end
	for name, list in { bag = st.bag, pins = st.pins } do
		for key, count in (if type(raw[name]) == "table" then raw[name] else {}) :: any do
			if type(key) == "string" and type(count) == "number" and count >= 1 and st.inv[key] then
				list[key] = math.floor(count)
			end
		end
	end
	Logic.tidy(st)
	return st
end

function Logic.incomeOf(species: number, tier: number, size: number?, finish: number?): number
	local sp = Sprites.List[species]
	local big, special = Config.Sizes[size or 0], Config.Finishes[finish or 0]
	return Config.Zones[sp.zone].base * sp.mult * Config.Tiers[tier].mult
		* (if big then big.mult else 1) * (if special then special.mult else 1)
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
function Logic.revealTime(tier: number, mutated: boolean?): number
	return (if mutated then 1 else 0) + Config.REVEAL_SECONDS + (tier - 1) * Logic.climbStep(tier) + (if tier >= 6 then 1 else 0)
end

function Logic.grade(accuracy: number): number
	local grade = 1
	for i, g in Config.Grades do
		if accuracy >= g.from then
			grade = i
		end
	end
	return grade
end

-- Luck a throw collects on its way: a better throw and a longer flight both help.
function Logic.flightLuck(accuracy: number, zone: number): number
	return Config.Grades[Logic.grade(accuracy)].luck * (1 + Config.ZONE_LUCK * (zone - 1))
end

-- Chance (0..1) of every tier. luck comes from the Bit, boost from the throw, passes and events.
-- The odds window shows exactly these numbers.
function Logic.odds(luck: number, boost: number?): { number }
	local total = 0
	local out: { number } = {}
	for i, tier in Config.Tiers do
		out[i] = tier.weight * luck ^ (i - 1) * (if i >= Config.LUCK_TIER then boost or 1 else 1)
		total += out[i]
	end
	for i in out do
		out[i] /= total
	end
	return out
end

-- Chance of each size or finish; [0] = none. Some only exist while the Luck Storm is on.
function Logic.mutationOdds(list: { Config.Mutation }, boost: number, storm: boolean?): { [number]: number }
	local none, some = 1, 0
	for _, m in list do
		if storm or not m.storm then
			none -= m.chance
			some += m.chance * boost
		end
	end
	local total = none + some
	local out: { [number]: number } = { [0] = none / total }
	for i, m in list do
		out[i] = if storm or not m.storm then m.chance * boost / total else 0
	end
	return out
end

local function choose(rand: () -> number, odds: { [number]: number }, first: number): number
	local pick = rand()
	for i = first, #odds do
		pick -= odds[i]
		if pick < 0 then
			return i
		end
	end
	return first
end

function Logic.mutate(rand: () -> number, boost: number, storm: boolean?): (number, number, number)
	local sizes, finishes = Logic.mutationOdds(Config.Sizes, boost, storm), Logic.mutationOdds(Config.Finishes, boost, storm)
	local size, finish = choose(rand, sizes, 0), choose(rand, finishes, 0)
	return size, finish, sizes[size] * finishes[finish]
end

-- A paid re-roll always gives a mutation: the same chances with "nothing" taken out.
function Logic.rerollOdds(): { { size: number, finish: number, chance: number } }
	local sizes, finishes = Logic.mutationOdds(Config.Sizes, 1), Logic.mutationOdds(Config.Finishes, 1)
	local out, some = {}, 1 - sizes[0] * finishes[0]
	for size = 0, #Config.Sizes do
		for finish = 0, #Config.Finishes do
			if size + finish > 0 and finishes[finish] > 0 then
				table.insert(out, { size = size, finish = finish, chance = sizes[size] * finishes[finish] / some })
			end
		end
	end
	table.sort(out, function(a, b)
		return a.chance > b.chance
	end)
	return out
end

-- rand returns 0..1. Gives back species id, tier, and how likely that result was.
function Logic.roll(rand: () -> number, zone: number, luck: number, minTier: number, boost: number?): (number, number, number)
	local odds = Logic.odds(luck, boost)
	local pick, tier = rand(), 1
	for i, chance in odds do
		tier = i
		pick -= chance
		if pick < 0 then
			break
		end
	end
	tier = math.max(tier, minTier)
	local tierChance = 0
	for i = if tier == minTier then 1 else tier, tier do
		tierChance += odds[i]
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
	local species, speciesChance = choices[1], 0
	local which = rand() * total
	for i, id in choices do
		species, speciesChance = id, Config.SPECIES_CHANCE[i] / total
		which -= Config.SPECIES_CHANCE[i]
		if which < 0 then
			break
		end
	end
	return species, tier, tierChance * speciesChance
end

function Logic.add(st: State, species: number, tier: number, size: number?, finish: number?): boolean
	local key, entry = Logic.key(species, tier, size, finish), Logic.key(species, tier)
	local isNew = not st.index[entry]
	st.inv[key] = (st.inv[key] or 0) + 1
	st.index[entry] = true
	if isNew then
		st.fresh[entry] = true
	end
	if finish and finish > 0 then
		local special = Logic.finishKey(species, finish)
		if not st.special[special] then
			st.special[special], st.fresh[special] = true, true
			isNew = true
		end
	end
	st.last = key
	return isNew
end

---------------------------------------------------------------- Index rewards
-- Cash for claiming an entry.
function Logic.entryCash(st: State, key: string): number
	local species, finish = Logic.parseFinish(key)
	if species then
		return Logic.incomeOf(species, 3, 0, finish) * Logic.bonus(st) * Config.FINISH_CASH_SECONDS
	end
	local plain, tier = Logic.parseKey(key)
	return if plain and tier then Logic.incomeOf(plain, tier) * Logic.bonus(st) * Config.INDEX_CASH_SECONDS else 0
end

-- key = one entry, or "all". Returns the cash and how many entries it was for.
function Logic.claimIndex(st: State, key: string): (number, number)
	local keys = {}
	if key == "all" then
		for entry in st.fresh do
			table.insert(keys, entry)
		end
	elseif st.fresh[key] then
		keys[1] = key
	end
	local cash = 0
	for _, entry in keys do
		cash += Logic.entryCash(st, entry)
		st.fresh[entry] = nil
	end
	st.cash += cash
	return cash, #keys
end

-- How likely an entry is with one throw into its zone.
function Logic.entryChance(key: string, luck: number, boost: number, storm: boolean): number
	local species, finish = Logic.parseFinish(key)
	local tier: number? = nil
	if not species then
		species, tier = Logic.parseKey(key)
	end
	if not species then
		return 0
	end
	local total, own, place = 0, 0, 0
	for id, sp in Sprites.List do
		if sp.zone == Sprites.List[species].zone then
			place += 1
			total += Config.SPECIES_CHANCE[place]
			own = if id == species then Config.SPECIES_CHANCE[place] else own
		end
	end
	return own / total * (if tier then Logic.odds(luck, boost)[tier] else Logic.mutationOdds(Config.Finishes, boost, storm)[finish :: number])
end

-- Power multiplier for the finishes found.
function Logic.finishBonus(st: State): number
	local count = 0
	for _ in st.special do
		count += 1
	end
	return 1 + count * Config.FINISH_POWER
end

---------------------------------------------------------------- Fuse
-- Everything that can be fused, best first.
function Logic.fusable(st: State): { string }
	local out = {}
	local worth: { [string]: number } = {}
	for key, count in st.inv do
		local species, tier, size, finish = Logic.parseKey(key)
		if count >= Config.FUSE_COUNT and species and tier and tier < #Config.Tiers then
			table.insert(out, key)
			worth[key] = Logic.incomeOf(species, tier + 1, size, finish)
		end
	end
	table.sort(out, function(a, b)
		if worth[a] ~= worth[b] then
			return worth[a] > worth[b]
		end
		return a < b
	end)
	return out
end

-- Three equal pixels become the same creature one bit depth higher, mutation included.
function Logic.fuse(st: State, key: string): Catch?
	local species, tier, size, finish = Logic.parseKey(key)
	local count = st.inv[key] or 0
	if not species or not tier or tier >= #Config.Tiers or count < Config.FUSE_COUNT then
		return nil
	end
	st.inv[key] = if count > Config.FUSE_COUNT then count - Config.FUSE_COUNT else nil
	Logic.tidy(st)
	local isNew = Logic.add(st, species, tier + 1, size, finish)
	return { species = species, tier = tier + 1, size = size, finish = finish, chance = 1, isNew = isNew }
end

---------------------------------------------------------------- Robux
-- Creatures an egg can hold: every zone the player has found something in.
function Logic.eggSpecies(st: State): { number }
	local found, best = Logic.zonesFound(st), 1
	for zone, count in found do
		if count > 0 then
			best = zone
		end
	end
	local out = {}
	for id, sp in Sprites.List do
		if sp.zone <= best then
			table.insert(out, id)
		end
	end
	return out
end

function Logic.hatch(st: State, egg: string, rand: () -> number): Catch
	local info, list = Config.Eggs[egg], Logic.eggSpecies(st)
	local tier = choose(rand, info.odds, 1)
	while info.odds[tier] == 0 do -- only when rounding leaves the roll just past the end
		tier += 1
	end
	local species = list[math.min(math.floor(rand() * #list) + 1, #list)]
	local isNew = Logic.add(st, species, tier, 0, info.finish)
	return { species = species, tier = tier, size = 0, finish = info.finish, chance = info.odds[tier] / #list, isNew = isNew }
end

-- Rolls a new mutation for the last pixel and keeps the better one, so it can never get worse.
function Logic.reroll(st: State, rand: () -> number): Catch?
	local species, tier, size, finish = Logic.parseKey(st.last)
	if not species or not tier or not st.inv[st.last] then
		return nil
	end
	local list = Logic.rerollOdds()
	local pick, got = rand(), list[#list]
	for _, option in list do
		pick -= option.chance
		if pick < 0 then
			got = option
			break
		end
	end
	if Logic.incomeOf(species, tier, got.size, got.finish) > Logic.incomeOf(species, tier, size, finish) then
		local left = st.inv[st.last] - 1
		st.inv[st.last] = if left > 0 then left else nil
		Logic.tidy(st)
		size, finish = got.size, got.finish
		Logic.add(st, species, tier, size, finish)
	end
	return { species = species, tier = tier, size = size, finish = finish, chance = got.chance, isNew = false }
end

---------------------------------------------------------------- Luck Storm
-- Whether it is on, and the seconds until that changes.
function Logic.event(now: number): (boolean, number)
	local at = now % Config.EVENT_EVERY
	if at < Config.EVENT_SECONDS then
		return true, Config.EVENT_SECONDS - at
	end
	return false, Config.EVENT_EVERY - at
end

-- How many of a creature at a bit depth the player has, with any mutation.
function Logic.owned(st: State, species: number, tier: number): number
	local total = 0
	for size = 0, #Config.Sizes do
		for finish = 0, #Config.Finishes do
			total += st.inv[Logic.key(species, tier, size, finish)] or 0
		end
	end
	return total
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

-- Hand-picked pixels can not be more than the player owns, or than fit on the rack.
function Logic.tidy(st: State)
	local room = st.slots
	for _, list in { st.bag, st.pins } do
		for key, count in table.clone(list) do
			local most = (st.inv[key] or 0) - (if list == st.pins then st.bag[key] or 0 else 0)
			if list == st.pins then
				most = math.min(most, room)
			end
			count = math.min(count, most)
			list[key] = if count > 0 then count else nil
			if list == st.pins then
				room -= math.max(count, 0)
			end
		end
	end
end

-- Takes one pixel off the rack, or puts a spare aside.
function Logic.pickUp(st: State, key: string): boolean
	if (st.inv[key] or 0) <= (st.bag[key] or 0) then
		return false
	end
	st.bag[key] = (st.bag[key] or 0) + 1
	Logic.tidy(st)
	return true
end

-- Puts one more of this pixel on the rack; the weakest one that was not placed by hand makes room.
function Logic.place(st: State, key: string): boolean
	local pinned, onRack = 0, 0
	for _, count in st.pins do
		pinned += count
	end
	for _, e in Logic.pen(st) do
		onRack += if e.key == key then 1 else 0
	end
	local want = math.max(onRack, st.pins[key] or 0) + 1
	if want > (st.inv[key] or 0) or pinned - (st.pins[key] or 0) + want > st.slots then
		return false
	end
	st.pins[key] = want
	local free = st.inv[key] - (st.bag[key] or 0)
	if want > free then
		local left = (st.bag[key] or 0) - (want - free)
		st.bag[key] = if left > 0 then left else nil
	end
	return true
end

-- Back to the best pixels, whatever was picked by hand.
function Logic.equipBest(st: State)
	st.bag, st.pins = {}, {}
end

function Logic.priceOf(st: State, key: string): number
	local species, tier, size, finish = Logic.parseKey(key)
	return if species and tier then Logic.incomeOf(species, tier, size, finish) * Logic.bonus(st) * Config.SELL_SECONDS else 0
end

function Logic.sellOne(st: State, key: string): number?
	local count = st.inv[key]
	if not count then
		return nil
	end
	local price = Logic.priceOf(st, key)
	st.inv[key] = if count > 1 then count - 1 else nil
	st.cash += price
	Logic.tidy(st)
	return price
end

-- What stands on the rack, one entry per slot: pixels placed by hand, then the best of the rest.
function Logic.pen(st: State): { Entry }
	local all: { Entry } = {}
	local out: { Entry } = {}
	local bonus = Logic.bonus(st)
	for key, count in st.inv do
		local species, tier, size, finish = Logic.parseKey(key)
		if species and tier then
			local pinned = st.pins[key] or 0
			for i = 1, math.min(count - (st.bag[key] or 0), st.slots) do
				table.insert(if i <= pinned then out else all, {
					key = key, species = species, tier = tier, size = size, finish = finish,
					income = Logic.incomeOf(species, tier, size, finish) * bonus,
				})
			end
		end
	end
	local function better(p: Entry, q: Entry): boolean
		if p.income ~= q.income then
			return p.income > q.income
		end
		return p.key < q.key
	end
	table.sort(all, better)
	for i = 1, math.min(st.slots - #out, #all) do
		table.insert(out, all[i])
	end
	table.sort(out, better)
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
	for key, count in st.bag do
		keep[key] = (keep[key] or 0) + count
	end
	local value, sold, bonus = 0, 0, Logic.bonus(st)
	for key, count in st.inv do
		local extra = count - (keep[key] or 0)
		local species, tier, size, finish = Logic.parseKey(key)
		if extra > 0 and species and tier then
			sold += extra
			value += extra * Logic.incomeOf(species, tier, size, finish) * bonus * Config.SELL_SECONDS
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

---------------------------------------------------------------- Overclock
function Logic.trainGain(st: State): number
	return Config.Trainers[st.trainer].gain * Logic.bonus(st) * Logic.finishBonus(st)
end

function Logic.xpNeed(level: number): number
	return math.min(4 + level, 20)
end

-- Overclocks for dt seconds. Every level pays a fifth of its training again; returns that bonus.
function Logic.train(st: State, dt: number, multiplier: number): number?
	local gain = Logic.trainGain(st) * multiplier
	st.power += gain * dt
	st.xp += dt
	local need = Logic.xpNeed(st.level)
	if st.xp < need then
		return nil
	end
	st.xp -= need
	st.level += 1
	st.power += gain * need * 0.2
	return gain * need * 0.2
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
	return cash, math.floor(Logic.trainGain(st) * reward.power * 60)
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

function Logic.claimChest(st: State, now: number): (number?, number?)
	if now < st.chestAt then
		return nil, nil
	end
	st.chestAt = now + Config.CHEST_SECONDS
	return give(st, Config.CHEST_REWARD)
end
Logic.give = give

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
