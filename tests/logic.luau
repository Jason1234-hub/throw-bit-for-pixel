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
-- mutations: keys, odds, income, old saves
assert(Logic.key(3, 2) == "3:2" and Logic.key(3, 2, 0, 0) == "3:2" and Logic.key(3, 2, 1, 0) == "3:2:1:0")
do local a, b, c, d = Logic.parseKey("3:2:4:1"); assert(a == 3 and b == 2 and c == 4 and d == 1); assert(not Logic.parseKey("3:2:9:1") and not Logic.parseKey("3:2:1")) end
for _, boost in { 1, 2.5, 11 } do
	for _, list in { Config.Sizes, Config.Finishes } do
		local s, odds = 0, Logic.mutationOdds(list, boost); for i = 0, #list do s += odds[i]; assert((odds[i] > 0) == not (list[i] and list[i].storm)) end
		assert(math.abs(s - 1) < 1e-9)
		s, odds = 0, Logic.mutationOdds(list, boost, true); for i = 0, #list do s += odds[i]; assert(odds[i] > 0) end
		assert(math.abs(s - 1) < 1e-9)
	end
	local s = 0; for i, o in Logic.odds(1.5, boost) do s += o; assert(i == 7 or i < 4 or o >= Logic.odds(1.5, 1)[i]) end; assert(math.abs(s - 1) < 1e-9)
end
do -- the odds window tells the truth: rolls match the shown numbers, and "1 in N" is the real chance
	local m, tiers, sizes, combos = 120000, {}, {}, {}
	for _ = 1, m do
		local sp, t, c = Logic.roll(math.random, 2, 1.24, 1, 3); local z, f = Logic.mutate(math.random, 3)
		tiers[t] = (tiers[t] or 0) + 1; sizes[z] = (sizes[z] or 0) + 1
		local k = sp .. ":" .. t; combos[k] = combos[k] or { 0, c }; combos[k][1] += 1; assert(math.abs(combos[k][2] - c) < 1e-12)
	end
	for t, o in Logic.odds(1.24, 3) do assert(math.abs((tiers[t] or 0) / m - o) < 0.007, "tier " .. t) end
	local zo = Logic.mutationOdds(Config.Sizes, 3); for z = 0, 4 do assert(math.abs((sizes[z] or 0) / m - zo[z]) < 0.007, "size " .. z) end
	local total = 0; for _, c in combos do assert(math.abs(c[1] / m - c[2]) < 0.007); total += c[2] end; assert(total < 1 + 1e-9)
	local _, t, c = Logic.roll(function() return 0 end, 1, 1, 4); assert(t == 4 and c > 0.3) -- a guaranteed tier is not shown as rare
end
local mu = Logic.newState(); Logic.add(mu, 1, 2, 2, 1)
assert(mu.index["1:2"] and Logic.owned(mu, 1, 2) == 1 and math.abs(Logic.income(mu) / Logic.incomeOf(1, 2) - 2.5 * 1.5) < 1e-9)
assert(Logic.sanitize(mu).inv["1:2:2:1"] == 1 and Logic.sanitize(mu).index["1:2"] and Logic.mutationName(2, 1) == "MEGA GOLD")
-- fuse: three equal ones, mutation kept, never more than owned
local fu = Logic.newState(); for _ = 1, 4 do Logic.add(fu, 2, 3, 0, 2) end; Logic.add(fu, 5, 7); fu.inv["5:7"] = 9; Logic.add(fu, 1, 1)
assert(#Logic.fusable(fu) == 1)
local got = Logic.fuse(fu, "2:3:0:2"); assert(got and got.tier == 4 and got.finish == 2 and fu.inv["2:4:0:2"] == 1 and fu.inv["2:3:0:2"] == 1)
assert(not Logic.fuse(fu, "2:3:0:2") and not Logic.fuse(fu, "5:7") and not Logic.fuse(fu, "x") and not Logic.fuse(fu, "1:1") and fu.inv["5:7"] == 9)
-- luck of a throw
assert(Logic.grade(0) == 1 and Logic.grade(0.5) == 2 and Logic.grade(0.8) == 3 and Logic.grade(Config.PERFECT) == 4 and Logic.grade(1) == 4)
assert(Logic.flightLuck(0, 1) == 1 and Logic.flightLuck(1, 8) > Logic.flightLuck(1, 1))
-- overclock levels: a fifth extra, however it is split up
local tr = Logic.newState(); for _ = 1, 1000 do Logic.train(tr, 1, 1) end
assert(tr.level > 40 and tr.power - 10 > 1150 and tr.power - 10 <= 1200 + 1e-6, tostring(tr.power))
-- chest
local ch = Logic.newState(); assert(Logic.claimChest(ch, 5000) and not Logic.claimChest(ch, 5001) and Logic.claimChest(ch, 5000 + Config.CHEST_SECONDS))
-- eggs: odds add up to exactly 1, only reached zones, results match
for name, egg in Config.Eggs do local s = 0; for _, o in egg.odds do s += o end; assert(math.abs(s - 1) < 1e-9, name) end
local eg, seenTier = Logic.newState(), {}; Logic.add(eg, 1, 1)
for id, sp in Sprites.List do if sp.zone == 3 then Logic.add(eg, id, 1); break end end
for _, id in Logic.eggSpecies(eg) do assert(Sprites.List[id].zone <= 3) end
for _ = 1, 20000 do local c = Logic.hatch(eg, "prism", math.random); assert(c.finish == 4 and c.tier >= 3 and c.tier <= 6); seenTier[c.tier] = (seenTier[c.tier] or 0) + 1 end
assert(math.abs(seenTier[3] / 20000 - 0.7) < 0.02 and Logic.hatch(eg, "pixel", function() return 1 - 1e-16 end).tier <= 7)
-- re-roll: chances add up to 1, never worse, never makes extra pixels
do local s = 0; for _, o in Logic.rerollOdds() do s += o.chance end; assert(math.abs(s - 1) < 1e-9) end
for _ = 1, 500 do
	local r = Logic.newState(); Logic.add(r, 4, 3, 2, 1); local was = Logic.income(r)
	assert(Logic.reroll(r, math.random)); assert(Logic.income(r) >= was - 1e-9 and Logic.owned(r, 4, 3) == 1 and r.inv[r.last] == 1)
end
assert(not Logic.reroll(Logic.newState(), math.random))
-- event
assert((Logic.event(1800 * 7)) and not (Logic.event(1800 * 7 + 180)) and select(2, Logic.event(1800 * 7 + 180)) == 1620)
-- store: unique keys, nothing on sale by accident, anything luck or cash related is marked random
do local keys = {}; for _, group in { Config.Passes, Config.Products } do for _, item in group do
	local k = (item.reward or item.egg or item.minutes) and "p" .. item.key or item.key; assert(not keys[k], k); keys[k] = true; assert(type(item.id) == "number")
	if string.find(string.lower(item.name .. item.text), "luck") or item.egg or (item.reward and item.reward.cash > 0) then assert(item.random, item.key) end
end end end
local more = Logic.sanitize({ receipts = { "a", 5 }, level = -3, last = "1:9", chestAt = "x" }); assert(#more.receipts == 1 and more.level == 1 and more.last == "" and more.chestAt == 0)
assert(Logic.revealTime(3, true) - Logic.revealTime(3) == 1)
-- rack by hand
do
	local r = Logic.newState(); r.slots = 2 -- incomes rise with tier
	for t = 1, 4 do Logic.add(r, 1, t) end
	local function on() local o = {}; for _, e in Logic.pen(r) do table.insert(o, e.tier) end; return table.concat(o, ",") end
	assert(on() == "4,3"); assert(Logic.pickUp(r, "1:4") and on() == "3,2" and not Logic.pickUp(r, "1:4") and not Logic.pickUp(r, "9:9"))
	assert(Logic.place(r, "1:1") and on() == "3,1"); assert(Logic.place(r, "1:4") and on() == "4,1" and not r.bag["1:4"])
	assert(not Logic.place(r, "1:2") and not Logic.place(r, "1:1") and not Logic.place(r, "x"), "full of chosen ones")
	assert(Logic.pickUp(r, "1:1") and on() == "4,3" and not r.pins["1:1"])
	local copy = Logic.sanitize(r); assert(copy.bag["1:1"] == 1 and copy.pins["1:4"] == 1)
	local _, n = Logic.sellExtras(r); assert(n == 1 and r.inv["1:1"] == 1 and not r.inv["1:2"], "the bag is never sold with the spares")
	local cash, price = r.cash, Logic.priceOf(r, "1:4"); assert(Logic.sellOne(r, "1:4") == price and r.cash == cash + price and not r.pins["1:4"] and not Logic.sellOne(r, "1:4"))
	Logic.equipBest(r); assert(on() == "3,1" and not next(r.bag))
	local bad = Logic.sanitize({ inv = { ["1:1"] = 2 }, bag = { ["1:1"] = 9, ["2:2"] = 1 }, pins = { ["1:1"] = 9 } }); assert(bad.bag["1:1"] == 2 and not bad.bag["2:2"] and not next(bad.pins))
	-- random play never breaks the counts
	for _ = 1, 60 do
		local s = Logic.newState(); for _ = 1, 12 do Logic.add(s, math.random(2), math.random(3), 0, math.random(0, 1)) end
		for _ = 1, 40 do
			local key, what = Logic.key(math.random(2), math.random(3), 0, math.random(0, 1)), math.random(6)
			if what == 1 then Logic.pickUp(s, key) elseif what == 2 then Logic.place(s, key) elseif what == 3 then Logic.sellOne(s, key) elseif what == 4 then Logic.fuse(s, key) elseif what == 5 then Logic.equipBest(s) else Logic.sellExtras(s) end
			local use, pins = {}, 0; for _, e in Logic.pen(s) do use[e.key] = (use[e.key] or 0) + 1 end
			assert(#Logic.pen(s) <= s.slots)
			for k, c in s.pins do pins += c; assert((use[k] or 0) >= c) end; assert(pins <= s.slots)
			for k, c in s.bag do use[k] = (use[k] or 0) + c end; for k, c in use do assert(c <= (s.inv[k] or 0), k) end
		end
	end
end
-- index rewards: once each, finishes counted apart, old saves get none for free
do
	local x = Logic.newState(); assert(Logic.add(x, 1, 2, 0, 1) and x.fresh["1:2"] and x.fresh["1*1"]); assert(not Logic.add(x, 1, 2, 3, 1)); assert(Logic.add(x, 1, 2, 0, 5))
	assert(math.abs(Logic.finishBonus(x) - 1.02) < 1e-9)
	local want = Logic.entryCash(x, "1:2"); local cash, n = Logic.claimIndex(x, "1:2"); assert(want > 0 and cash == want and n == 1 and x.cash == want)
	assert(select(2, Logic.claimIndex(x, "1:2")) == 0 and select(2, Logic.claimIndex(x, "7:7")) == 0)
	local again = Logic.sanitize(x); assert(again.special["1*5"] and not again.fresh["1:2"] and again.fresh["1*1"])
	assert(select(2, Logic.claimIndex(x, "all")) == 2 and not next(x.fresh))
	local old = Logic.sanitize({ inv = { ["1:2:0:1"] = 1 }, index = { ["2:2"] = true }, fresh = { ["3:3"] = true } }); assert(old.special["1*1"] and not next(old.fresh))
	assert(not Logic.parseFinish("1*9") and not Logic.parseFinish("1:1"))
	for zone = 1, 8 do local s, g = 0, 0; for id, sp in Sprites.List do if sp.zone == zone then for t = 1, 7 do s += Logic.entryChance(id .. ":" .. t, 1.3, 2, false) end; for f = 1, 5 do g += Logic.entryChance(id .. "*" .. f, 1, 2, true) end end end
		assert(math.abs(s - 1) < 1e-9 and math.abs(g + Logic.mutationOdds(Config.Finishes, 2, true)[0] - 1) < 1e-9) end
	assert(Logic.entryChance("1*5", 1, 1, false) == 0)
	local storms = 0; for _ = 1, 20000 do local _, f = Logic.mutate(math.random, 1); assert(f ~= 5); _, f = Logic.mutate(math.random, 1, true); if f == 5 then storms += 1 end end; assert(math.abs(storms / 20000 - 0.01) < 0.004)
	for _, o in Logic.rerollOdds() do assert(o.finish ~= 5 and o.chance > 0) end
end
print("logic tests passed")
