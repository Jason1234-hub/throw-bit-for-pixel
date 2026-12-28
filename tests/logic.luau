local Config = require("../src/shared/Config")
local Sprites = require("../src/shared/Sprites")
local Logic = require("../src/shared/Logic")
-- sprites
for i, sp in Sprites.List do
	assert(Config.Zones[sp.zone], sp.name) -- drawings are checked in art.luau
end
-- every Bit has complete art
local BitArt = require("../src/shared/BitArt")
assert(#BitArt.List == #Config.Bits)
for i, art in BitArt.List do
	assert(#art.rows == 8, art.shape)
	for _, r in art.rows do
		assert(#r == 8, art.shape .. " " .. r)
		for ch in r:gmatch("[^%.]") do assert(art.palette[ch], art.shape .. " " .. ch) end
	end
	assert(#BitArt.cells(i) > 0)
end
-- odds sum to one, luck helps
for _, b in Config.Bits do
	local s = 0
	for _, o in Logic.odds(b.luck) do s += o end
	assert(math.abs(s - 1) < 1e-9)
end
-- rolls match the displayed odds
local n, seen = 200000, {}
for i = 1, 7 do seen[i] = 0 end
for _ = 1, n do local sp, t = Logic.roll(math.random, 3, 1, 1); assert(Sprites.List[sp].zone == 3); seen[t] += 1 end
for i, o in Logic.odds(1) do assert(math.abs(seen[i] / n - o) < 0.006, "tier " .. i) end
-- species in every zone follow SPECIES_CHANCE, and every one can appear
for zone = 1, #Config.Zones do
	local ids, total, got, m = {}, 0, {}, 60000
	for id, sp in Sprites.List do if sp.zone == zone then table.insert(ids, id); total += Config.SPECIES_CHANCE[#ids] end end
	for _ = 1, m do local sp = Logic.roll(math.random, zone, 1, 1); got[sp] = (got[sp] or 0) + 1 end
	for k, id in ids do
		assert(math.abs(got[id] / m - Config.SPECIES_CHANCE[k] / total) < 0.01, Sprites.List[id].name)
		assert(k == 1 or Sprites.List[id].mult > Sprites.List[ids[k - 1]].mult, "rarer should pay more")
	end
end
-- distance
assert(Logic.zoneAt(Logic.distance(10, 1)) == 1)
assert(Logic.zoneAt(Logic.distance(1e30, 1)) == 8)
assert(Logic.distance(100, 1) > Logic.distance(100, 0.5))
-- pen, selling
local st = Logic.newState()
for _ = 1, 6 do Logic.add(st, 1, 1) end
assert(not Logic.add(st, 1, 1)); assert(Logic.add(st, 2, 3))
assert(#Logic.pen(st) == 4)
local before = Logic.income(st)
local v, c = Logic.sellExtras(st)
assert(c == 4 and v == 4 * 30, c .. " " .. v); assert(Logic.income(st) == before and st.cash == v)
-- buying
assert(not Logic.buy(st, "nonsense")); assert(not Logic.buy(st, "bit"))
st.cash = 150; assert(Logic.buy(st, "bit") and st.bit == 2 and st.cash == 0)
st.bit = #Config.Bits; st.cash = 1e20; assert(not Logic.buy(st, "bit"))
-- reboot
local rb = Logic.newState(); Logic.add(rb, 1, 7); rb.slots = 9; rb.throws = 5; rb.cash = 5; rb.bit = 3; rb.trainer = 4
rb.power = Logic.rebootPower(rb) - 1; assert(not Logic.reboot(rb) and rb.cash == 5 and rb.reboots == 0)
local need, earned = Logic.rebootPower(rb), Logic.income(rb)
rb.power = need; assert(Logic.reboot(rb) and rb.reboots == 1)
assert(rb.cash == 0 and rb.power == 10 and rb.bit == 1 and rb.trainer == 1 and rb.slots == 9 and rb.throws == 5)
assert(rb.inv["1:7"] == 1 and rb.index["1:7"] and Logic.income(rb) == earned * 1.5 and Logic.rebootPower(rb) > need)
assert(Logic.sanitize(rb).reboots == 1 and Logic.sanitize({ cash = 3 }).reboots == 0)
-- tutorial: in order, one save at a time, never again after a Reboot, and not for old saves
local tt = Logic.newState(); Logic.tutorial(tt, false); assert(tt.tutorial == 0)
tt.power = 500; Logic.tutorial(tt, false); assert(tt.tutorial == 0, "steps can not be skipped"); tt.power = 10
tt.throws = 1; Logic.tutorial(tt, true); assert(tt.tutorial == 1)
tt.power = 14; Logic.tutorial(tt, false); assert(tt.tutorial == 1); tt.power = 15; Logic.tutorial(tt, false); assert(tt.tutorial == 2)
tt.throws = 2; Logic.tutorial(tt, true); assert(tt.tutorial == 2)
tt.cash = 60; assert(Logic.buy(tt, "trainer")); Logic.tutorial(tt, false); assert(tt.tutorial == 3)
assert(Logic.sanitize(tt).tutorial == 3)
tt.power = 30; Logic.tutorial(tt, false); assert(tt.tutorial == 4); Logic.tutorial(tt, true); assert(tt.tutorial == 5)
assert(Logic.zoneAt(Logic.distance(30, 0.9)) == 2)
tt.power = Logic.rebootPower(tt); assert(Logic.reboot(tt)); Logic.tutorial(tt, false); assert(tt.tutorial == 5)
assert(Logic.sanitize({ throws = 3 }).tutorial == 5 and Logic.sanitize({ throws = 0 }).tutorial == 0 and Logic.sanitize({ throws = 1, tutorial = 99 }).tutorial == 5)
-- index rewards
local ix = Logic.newState(); Logic.add(ix, 1, 1)
local pay = Logic.income(ix)
for id, sp in Sprites.List do if sp.zone == 1 then assert(Logic.indexBonus(ix) == 1); ix.index[Logic.key(id, id % 7 + 1)] = true end end
assert(Logic.zonesFound(ix)[1] == Logic.zoneSize(1) and Logic.zonesFound(ix)[2] == 0)
assert(math.abs(Logic.income(ix) / pay - 1.05) < 1e-9)
for id in Sprites.List do ix.index[Logic.key(id, 1)] = true end
assert(math.abs(Logic.indexBonus(ix) - 1.4) < 1e-9); ix.reboots = 1; assert(math.abs(Logic.bonus(ix) - 2.1) < 1e-9)
assert(Logic.times(1.5) == "x1.5" and Logic.times(1.05) == "x1.05"); assert(Logic.times(2) == "x2" and Logic.times(10) == "x10")
-- aiming: any accuracy lands in the chosen zone, and never further than the player's own Power
for zone = 1, 8 do
	for a = 0, 100 do
		assert(Logic.zoneAt(Logic.distance(Logic.aimPower(1e12, zone), a / 100)) == zone, "aim " .. zone .. " " .. a)
		assert(Logic.distance(Logic.aimPower(50, zone), a / 100) <= Logic.distance(50, a / 100))
	end
end
-- daily reward: seven steps, a missed day starts again, one claim a day
local dy = Logic.newState(); Logic.add(dy, 1, 3)
for i = 1, 9 do
	assert(Logic.dailyStep(dy, 100 + i) == (i - 1) % 7 + 1)
	local before = dy.cash
	local worth, power = Logic.rewardWorth(dy, Config.Daily[(i - 1) % 7 + 1])
	dy.lucky = {}
	local cash, gained = Logic.claimDaily(dy, 100 + i)
	assert(cash == worth and gained == power and dy.cash == before + cash and (dy.lucky[1] or 0) == Config.Daily[(i - 1) % 7 + 1].lucky)
	assert(not Logic.claimDaily(dy, 100 + i) and not Logic.claimDaily(dy, 99 + i) and Logic.dailyStep(dy, 100 + i) == (i - 1) % 7 + 1)
end
assert(Logic.dailyStep(dy, 111) == 1 and Logic.claimDaily(dy, 111) and dy.streak == 1)
-- quests: every one can be finished, claimed once, and resets the next day
local kinds = {}
for day = 1000, 1007 do
	local q = Logic.newState(); Logic.newDay(q, day)
	local list = Logic.quests(day); assert(#list == 3)
	for i, quest in list do kinds[quest.kind] = true; assert(not Logic.claimQuest(q, i)) end
	Logic.questThrow(q, true, 1); Logic.questThrow(q, false, 1)
	for i, quest in list do if quest.kind == "row" then assert(q.quests[i] == 0, "a miss breaks the row") end end
	for _ = 1, 20 do Logic.questThrow(q, true, 5) end
	Logic.questThrow(q, false, 1); Logic.questTrain(q, 500)
	assert(Logic.claimable(q, day) == 4)
	assert(Logic.claimQuest(q, 1) and Logic.claimQuest(q, 2) and #q.lucky == 0 and Logic.claimQuest(q, 3) and q.lucky[1] == Config.QUEST_ALL_LUCKY)
	assert(not Logic.claimQuest(q, 1) and not Logic.claimQuest(q, 4) and Logic.claimable(q, day) == 1)
	Logic.questThrow(q, true, 7); assert(q.quests[1] == -1)
	local kept = Logic.sanitize(q); assert(kept.quests[3] == -1 and kept.lucky[1] == q.lucky[1] and kept.questDay == day)
	Logic.newDay(q, day - 1); assert(q.quests[1] == -1); Logic.newDay(q, day + 1); assert(q.quests[1] == 0)
end
for _, group in Config.Quests do for _, quest in group do assert(kinds[quest.kind], quest.kind .. " never comes up") end end
assert(Logic.sanitize({ quests = "x", lucky = 99 }).quests[2] == 0)
local two = Logic.sanitize({ lucky = { 5, 99, "x", 4 } }).lucky; assert(#two == 2 and two[2] == 5) -- they stack, best last
-- bad saves
local bad = Logic.sanitize({ cash = 0/0, power = -5, bit = 99, inv = { ["99:1"] = 5, ["1:2"] = 2.7, [3] = 1 }, index = "x" })
assert(bad.cash == 0 and bad.power == 10 and bad.bit == 8 and bad.inv["1:2"] == 2 and bad.inv["99:1"] == nil)
-- offline
bad.lastSeen = 1000; assert(Logic.offlineCash(bad, 1030) == 0)
assert(Logic.offlineCash(bad, 1e9) == Logic.income(bad) * 0.5 * 8 * 3600)
assert(Logic.short(1500) == "1.5K" and Logic.short(12) == "12" and Logic.short(999999) == "1.0M")
for t = 1, 7 do -- the animation must fit inside the time the server allows
	local used = 0.8 + t * Logic.climbStep(t)
	assert(Logic.revealTime(t) - used >= 1, "reveal too short for tier " .. t)
end
print("logic tests passed")
