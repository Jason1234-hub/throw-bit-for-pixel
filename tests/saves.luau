-- Two pretend servers sharing one pretend DataStore. Time only moves when somebody waits.
local Saves = require("../src/server/Saves")
local clock, onTick = 1000000, nil
Saves.now = function() return clock end
Saves.wait = function(s) clock += s; if onTick then onTick() end end

local function copy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in v do out[k] = copy(x) end
	return out
end
local function newStore()
	local ds = { data = {}, fail = 0, failAfter = 0, writes = 0 }
	function ds:UpdateAsync(key, change)
		if self.fail > 0 then self.fail -= 1; error("pretend outage") end
		local new = change(copy(self.data[key]))
		if new ~= nil then self.data[key] = copy(new); self.writes += 1 end
		if self.failAfter > 0 then self.failAfter -= 1; error("pretend lost reply") end
		return copy(self.data[key])
	end
	return ds
end
local waits = 0
local function open(ds, visit, here) return Saves.open(ds, "p1", 1, visit, function() waits += 1 end, here or function() return true end) end
local function write(ds, visit, cash, close) return Saves.write(ds, "p1", 1, visit, { cash = cash }, close) end

-- a new player, then a save made before locks existed
local ds = newStore()
local d, ok = open(ds, "A"); assert(ok and d.cash == nil and ds.data.p1.lock.visit == "A")
ds = newStore(); ds.data.p1 = { cash = 7 }
d, ok = open(ds, "A"); assert(ok and d.cash == 7)

-- quick server hop: B waits for A, then gets A's last progress
waits = 0
onTick = function() onTick = nil; assert(write(ds, "A", 50, true) == "ok") end
local t = clock
d, ok = open(ds, "B"); assert(ok and d.cash == 50 and waits == 1 and clock - t <= 8, "hop")
-- A's late saves can not undo B
assert(write(ds, "B", 80, false) == "ok")
assert(write(ds, "A", 50, false) == "lost" and write(ds, "A", 50, true) == "lost" and ds.data.p1.cash == 80)
assert(ds.data.p1.lock.visit == "B")

-- A hangs: C takes over after the wait, and B can no longer write
t = clock
d, ok = open(ds, "C"); assert(ok and d.cash == 80 and clock - t >= 45 and clock - t < 60)
assert(write(ds, "B", 1, true) == "lost" and ds.data.p1.cash == 80)
-- a crashed server's old lock does not make anyone wait
clock += 301; t = clock
d, ok = open(ds, "D"); assert(ok and clock == t)

-- autosave landing after the final save changes nothing
assert(write(ds, "D", 90, true) == "ok" and ds.data.p1.lock == nil)
assert(write(ds, "D", 85, false) == "lost" and ds.data.p1.cash == 90)

-- outages: short ones are retried, long ones never overwrite the save
ds.fail = 2; d, ok = open(ds, "E"); assert(ok and d.cash == 90)
ds.fail = 2; assert(write(ds, "E", 95, true) == "ok" and ds.data.p1.cash == 95)
ds.fail = 99; d, ok = open(ds, "F"); assert(not ok and d == nil); ds.fail = 0
assert(ds.data.p1.cash == 95 and write(ds, "F", 0, true) == "lost" and ds.data.p1.cash == 95)
-- the write worked but the reply was lost
ds.failAfter = 1; d, ok = open(ds, "G"); assert(ok and d.cash == 95)
ds.failAfter = 1; write(ds, "G", 99, true); assert(ds.data.p1.cash == 99 and ds.data.p1.lock == nil)

-- left while waiting: the save stays with its owner. Left just after opening: it is closed unchanged
open(ds, "H"); local here = true
onTick = function() here = false end
d, ok = open(ds, "I", function() return here end); assert(not ok and ds.data.p1.lock.visit == "H"); onTick = nil
assert(Saves.write(ds, "p1", 1, "H", nil, true) == "ok" and ds.data.p1.cash == 99 and ds.data.p1.lock == nil)
assert(not Saves.busy())
print("save tests passed")
