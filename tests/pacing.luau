-- Simulated player: trains 60% of the time, throws 40%, buys greedily.
local Config = require("../src/shared/Config")
local Logic = require("../src/shared/Logic")
local runs = 15
local zoneT, marks = {}, {}
for r = 1, runs do
	local st, t, best = Logic.newState(), 0, 0
	local z = {}
	while t < 12 * 3600 and best < 8 do
		local acc = 0.55 + 0.45 * math.random()
		local d = Logic.distance(st.power, acc)
		local zone = Logic.zoneAt(d)
		if zone > best then for k = best + 1, zone do z[k] = t end; best = zone end
		local sp, tier = Logic.roll(math.random, zone, Config.Bits[st.bit].luck, st.throws == 0 and Config.FIRST_THROW_TIER or 1, Logic.flightLuck(acc, zone))
		local size, finish = Logic.mutate(math.random, Logic.flightLuck(acc, zone))
		Logic.add(st, sp, tier, size, finish); st.throws += 1
		local dt = Config.WINDUP_SECONDS + Logic.flightTime(d) + Logic.revealTime(tier, size + finish > 0) + 1.5
		local train = dt * 1.5
		for _ = 1, train do Logic.train(st, 1, 1) end
		st.cash += Logic.income(st) * (dt + train)
		t += dt + train
		Logic.sellExtras(st); Logic.claimIndex(st, "all")
		for _, k in { "trainer", "slots", "bit" } do while Logic.buy(st, k) do end end
	end
	for k = 1, 8 do zoneT[k] = zoneT[k] or {}; table.insert(zoneT[k], z[k] or 1e9) end
end
for k = 1, 8 do table.sort(zoneT[k]); print(string.format("zone %d median %.1f min (fast %.1f, slow %.1f)", k, zoneT[k][8]/60, zoneT[k][2]/60, zoneT[k][14]/60)) end
