--!strict
-- Saving that is safe between servers. Each save carries a lock naming the visit that has it open:
-- a server may only write while the lock is its own, so an old server can never undo newer progress.
local Saves = {}

export type Result = "ok" | "lost" | "failed"

Saves.WAIT_SECONDS = 45 -- how long to let another server finish saving before taking over
Saves.STALE_SECONDS = 300 -- a lock this old was left by a server that crashed (autosave renews it every 90)
Saves.RETRY_SECONDS = 4

-- Replaced by tests/saves.luau.
Saves.now = os.time
Saves.wait = function(seconds: number)
	task.wait(seconds)
end

local running = 0 -- requests in progress; the server must not close before they end

local function request(ds: any, key: string, userId: number, change: (any) -> any): (boolean, any)
	running += 1
	local ok, result = pcall(function()
		return ds:UpdateAsync(key, function(old)
			local new = change(old)
			if new == nil then
				return nil -- leaves the save untouched
			end
			return new, { userId }
		end)
	end)
	running -= 1
	return ok, result
end

function Saves.busy(): boolean
	return running > 0
end

-- Opens a save for this visit. Returns the data (nil for a new player) and whether it worked.
-- onWait runs once if another server still has the save; stillHere is asked before each new try.
function Saves.open(ds: any, key: string, userId: number, visit: string, onWait: () -> (), stillHere: () -> boolean): (any, boolean)
	local began = Saves.now()
	local errors, told = 0, false
	while stillHere() do
		local held = false
		local data: any = nil
		local ok, err = request(ds, key, userId, function(old)
			local now = Saves.now()
			local save = if type(old) == "table" then old else {}
			local lock = save.lock
			held = type(lock) == "table" and lock.visit ~= visit
				and now - (tonumber(lock.at) or 0) < Saves.STALE_SECONDS
				and now - began < Saves.WAIT_SECONDS
			if held then
				return nil
			end
			save.lock = { visit = visit, at = now }
			data = save
			return save
		end)
		if ok and not held then
			return data, true
		elseif not ok then
			errors += 1
			warn("Load failed:", err)
			if errors >= 4 then
				return nil, false
			end
		elseif not told then
			told = true
			onWait()
		end
		Saves.wait(Saves.RETRY_SECONDS)
	end
	return nil, false
end

-- Writes the state if this visit still has the save open. close = true also lets other servers have it.
-- With no state it only closes. "lost" means another server took over, and nothing was written.
function Saves.write(ds: any, key: string, userId: number, visit: string, state: any, close: boolean): Result
	for attempt = 1, if close then 4 else 2 do
		local lost = false
		local ok, err = request(ds, key, userId, function(old)
			local lock = if type(old) == "table" then old.lock else nil
			lost = type(lock) ~= "table" or lock.visit ~= visit
			if lost then
				return nil
			end
			local new = table.clone(state or old)
			new.lock = if close then nil else { visit = visit, at = Saves.now() }
			return new
		end)
		if ok then
			return if lost then "lost" else "ok"
		end
		warn("Save failed:", err)
		Saves.wait(attempt * 2)
	end
	return "failed"
end

return Saves
