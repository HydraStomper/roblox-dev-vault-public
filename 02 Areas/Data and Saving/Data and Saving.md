---
type: area
tags: [area, data]
status: active
---

# Data and Saving

Players lose trust the moment progress is lost. Saving must be boring and bulletproof. The AI uses [[Data Service Module]] (plain ModuleScript, no dependencies) for every game.

## Rules
- **One data module.** All DataStore access goes through `DataService`. No scattered `SetAsync`/`GetAsync`.
- **`UpdateAsync` only** for live data (safe read-modify-write). Never `SetAsync` on player data.
- **Session lock.** One server owns a profile at a time. The lock is stored in the record, stale locks expire after 30 minutes, and every save refreshes it.
- **Retry with backoff** on every store call, and respect request budgets (avoid saving more often than every 30 to 60 s per player).
- **Never play on blank data after a failed load.** If `Load` returns nil, kick the player with a clear message ("Could not load your data, please rejoin"). Playing and then saving over the real data is the worst outcome.
- **Save on three triggers:** autosave (60 s), `PlayerRemoving` (release), `game:BindToClose` (`SaveAllAndRelease`, parallel).
- **Version the schema.** `migrations[n]` upgrades data to version n. New fields are filled automatically from the template (`reconcile`), so adding a field needs no migration.
- **Never delete player data.** Retire a field by ignoring it, not by wiping. Keep a recovery path (a second key with periodic backups for high-value data).
- **Store plain data only:** numbers, strings, booleans, arrays/dictionaries with string keys. No Instances, Vector3, Color3, functions or mixed array/dictionary tables. Store IDs (`"sword_01"`), not objects. Convert Color3/Vector3 to tables.
- **Keep it small.** 4 MB per key limit; aim far below. Save counters, not histories.
- **Server is the only writer.** Clients never touch the data table; they receive copies via remotes ([[Networking and Security]]).
- **Studio testing needs "Enable Studio Access to API Services"** in Game Settings. Test against a separate test place or key prefix, never on live keys.

## Data layout
```lua
local TEMPLATE = {
	coins = 0, gems = 0,
	level = 1, xp = 0,
	inventory = {},      -- [itemId] = count
	equipped = {},
	settings = { music = true, sfx = true, shake = true },
	stats = { playTime = 0, kills = 0 },
	firstJoin = 0,       -- unix time, set on first load
}
```
Key format: `"Player_" .. player.UserId`.

## Player lifecycle (pattern, wire-up not run in a place)
```lua
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local DataService = require(ServerScriptService.Lib.DataService)

local data = DataService.new(DataStoreService:GetDataStore("PlayerData_v1"), {
	jobId = game.JobId, template = TEMPLATE, migrations = {},
})
local profiles = {}

local function onJoin(player: Player)
	local profile, why = data:Load("Player_" .. player.UserId)
	if not profile then player:Kick("Could not load your data (" .. tostring(why) .. "). Please rejoin.") return end
	if not player:IsDescendantOf(Players) then data:Release(profile) return end -- left while loading
	profiles[player] = profile
	-- create leaderstats from profile.Data here
end
local function onLeave(player: Player)
	local profile = profiles[player]
	if profile then profiles[player] = nil; data:Release(profile) end
end
Players.PlayerAdded:Connect(onJoin)
for _, p in Players:GetPlayers() do task.spawn(onJoin, p) end   -- players who joined before this ran
Players.PlayerRemoving:Connect(onLeave)
game:BindToClose(function() data:SaveAllAndRelease() end)
data:StartAutosave(60)
```

## Changing data
Other services read and write `profile.Data` through small functions (`Currency.Add(player, "coins", 10)`) that clamp values and fire a Signal ([[Events and Cleanup]]) so HUD and leaderstats update. Show gains with feedback ([[Game Feel]]).

## Other stores
- **Leaderboards:** `OrderedDataStore`, update at most every 30 to 60 s, read the top N and cache it. Not covered by the session lock; store only a score there.
- **Global events/announcements:** `MessagingService` (best effort, never rely on delivery).
- **Server-wide data:** a separate key with `UpdateAsync`.

## Alternative for very high-stakes games
A battle-tested library (ProfileStore) is an option if the owner asks for one. The default is `DataService`, which has no dependencies.

## Known limits of DataService
- Lock safety relies on `UpdateAsync` and the stale timeout (default 30 min). A server that hangs longer than that can lose its lock; its next save is rejected instead of overwriting.
- It saves the whole profile each time; keep profiles small.
- It was tested against an in-memory fake store, not the live DataStore ([[Data Service Module]]).

Related: [[Scripting]], [[Networking and Security]], [[Script Architecture]]
