---
type: note
tags: [data, code, library]
status: active
---

# Data Service Module

Source file: `06 Attachments/scripts/scripting/DataService.luau`. Put it in `ServerScriptService/Lib`. Usage and rules: [[Data and Saving]].

**Test status:** loaded as a ModuleScript in Studio and run against an in-memory fake store (the real DataStore was not touched). Verified: new profile creation and lock; save; a second server is refused while the lock is live ("locked"); release clears the lock; a stale lock (older than the timeout) is taken over; the old server's later save is rejected and does not overwrite; 2 transient errors are retried and succeed; persistent errors return "error"; migration v1 to v2 plus template reconcile; `SaveAllAndRelease` saves and unlocks every profile. Not tested: the real `DataStoreService`, throttling/budget behaviour, `StartAutosave` timing and the Players wiring.

**Used in Make a Burger (2026-10-25):** wired into both places through a `SaveService` (profile -> player attributes, remotes for flags and settings). The Players wiring (load on join, release on leave, kick on a failed load) ran in Studio play tests, against an in-memory store because Studio's API access was off. A Studio check that falls back to memory, and separate Studio store names, keep play tests away from the live keys. The real DataStore is still untested.

```lua
--!strict
-- DataService (SERVER): session-locked, versioned, retrying save system on top of any DataStore-like object.
-- Store must have :UpdateAsync(key, fn). Pass DataStoreService:GetDataStore("PlayerData") in a real game.
-- Record format in the store: { data = {...}, version = n, lock = { id = jobId, t = unixTime } | nil }
-- Never let a player play on blank data after a failed load: kick them instead (see Data and Saving note).

local DataService = {}
DataService.__index = DataService

export type Options = {
	jobId: string,                              -- game.JobId (unique per server)
	template: { [string]: any },                -- default data; missing fields are filled from it
	migrations: { [number]: (data: any) -> any }?, -- migrations[n] upgrades data from version n-1 to n
	lockTimeout: number?,                       -- seconds before another server may steal a lock (default 1800)
	retries: number?,                           -- tries for each store call (default 5)
	retryWait: number?,                         -- base wait between tries, doubles each time (default 1)
	lockRetries: number?,                       -- tries while another live server holds the lock (default 6)
	lockWait: number?,                          -- seconds between lock tries (default 2)
	now: (() -> number)?,                       -- clock, override for tests (default os.time)
}

export type Profile = {
	Key: string,
	Data: { [string]: any },
	Active: boolean,
}

local function deepCopy(t: any): any
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in t do c[k] = deepCopy(v) end
	return c
end

local function reconcile(data: { [string]: any }, template: { [string]: any })
	for k, v in template do
		if data[k] == nil then
			data[k] = deepCopy(v)
		elseif type(v) == "table" and type(data[k]) == "table" then
			reconcile(data[k], v)
		end
	end
end

function DataService.new(store: any, opts: Options)
	local migrations = opts.migrations or {}
	local latest = 1
	for v in migrations do if v > latest then latest = v end end
	return setmetatable({
		_store = store, _o = opts, _latest = latest, _migrations = migrations,
		_profiles = {} :: { [string]: any },
		_now = opts.now or os.time,
	}, DataService)
end

-- Runs fn with retries and exponential backoff. Returns ok, result.
function DataService._retry(self: any, fn: () -> any): (boolean, any)
	local tries = self._o.retries or 5
	local wait = self._o.retryWait or 1
	local result: any
	for i = 1, tries do
		local ok, res = pcall(fn)
		if ok then return true, res end
		result = res
		if i < tries then task.wait(wait * 2 ^ (i - 1)) end
	end
	return false, result
end

-- Load (or create) a profile and take its session lock. Returns profile or nil, reason ("locked" | "error").
function DataService.Load(self: any, key: string): (any, string?)
	local o = self._o
	for attempt = 1, (o.lockRetries or 6) do
		local locked, loaded = false, nil
		local ok, err = self:_retry(function()
			locked, loaded = false, nil
			self._store:UpdateAsync(key, function(old: any)
				local now = self._now()
				old = old or {}
				local lock = old.lock
				if lock and lock.id ~= o.jobId and now - lock.t < (o.lockTimeout or 1800) then
					locked = true
					return nil -- cancel: another live server owns this profile
				end
				old.lock = { id = o.jobId, t = now }
				loaded = deepCopy(old)
				return old
			end)
		end)
		if not ok then return nil, "error" end
		if not locked and loaded then
			local data = loaded.data or {}
			local version = loaded.version or 1
			for v = version + 1, self._latest do
				if self._migrations[v] then data = self._migrations[v](data) end
			end
			reconcile(data, o.template)
			local profile = { Key = key, Data = data, Active = true }
			self._profiles[key] = profile
			return profile, nil
		end
		if attempt < (o.lockRetries or 6) then task.wait(o.lockWait or 2) end
	end
	return nil, "locked"
end

-- Save the profile. If release is true the lock is cleared and the profile is closed.
-- Returns true on success. Returns false (and deactivates the profile) if the lock was lost to another server.
function DataService.Save(self: any, profile: Profile, release: boolean?): boolean
	if not profile.Active then return false end
	local o = self._o
	local lostLock = false
	local ok = self:_retry(function()
		lostLock = false
		self._store:UpdateAsync(profile.Key, function(old: any)
			if old and old.lock and old.lock.id ~= o.jobId then
				lostLock = true
				return nil
			end
			return {
				data = deepCopy(profile.Data),
				version = self._latest,
				lock = if release then nil else { id = o.jobId, t = self._now() },
			}
		end)
	end)
	if lostLock then
		profile.Active = false
		self._profiles[profile.Key] = nil
		return false
	end
	if ok and release then
		profile.Active = false
		self._profiles[profile.Key] = nil
	end
	return ok
end

function DataService.Release(self: any, profile: Profile): boolean
	return self:Save(profile, true)
end

-- Autosave loop. Call once. Saves every `interval` seconds (default 60), each profile in its own thread.
function DataService.StartAutosave(self: any, interval: number?)
	task.spawn(function()
		while true do
			task.wait(interval or 60)
			for _, profile in self._profiles do
				task.spawn(function() self:Save(profile) end)
			end
		end
	end)
end

-- Use in game:BindToClose. Saves and releases every profile in parallel and waits for them.
function DataService.SaveAllAndRelease(self: any)
	local pending = 0
	for _, profile in table.clone(self._profiles) do
		pending += 1
		task.spawn(function()
			self:Release(profile)
			pending -= 1
		end)
	end
	while pending > 0 do task.wait() end
end

return DataService
```

Related: [[Data and Saving]], [[Script Module Library]], [[Scripting]]
