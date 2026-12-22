---
tags: [roblox, engine-reference, memorystore]
---

# MemoryStoreService

Reference card for fast, shared, short-lived data that every server can see. **Server only.**

## What it's for
- Data that changes often and is fine to lose: matchmaking queues, live cross-server leaderboards, "who is in which lobby", auction listings, short caches.
- Every entry has an expiration time. When it expires, it is gone.
- **Not** for anything that must last. Use [[DataStoreService]] for saves.

## Three data structures

| Structure | Get it with | Best for |
|---|---|---|
| Hash map | `MemoryStoreService:GetHashMap(name)` | Simple key/value lookups. Spreads load well. Default choice when you don't need order. |
| Sorted map | `MemoryStoreService:GetSortedMap(name)` | Data kept in order (live leaderboards, ranked lists). |
| Queue | `MemoryStoreService:GetQueue(name, invisibilityTimeout?)` | First-in, first-out lists (matchmaking). |

## Key API

| Name | What it does |
|---|---|
| `hashMap:SetAsync(key, value, expiration)` | Saves a value for `expiration` seconds. |
| `hashMap:GetAsync(key)` | Reads a value (or `nil`). |
| `hashMap:UpdateAsync(key, transform, expiration)` | Read-modify-write, safe when many servers touch the same key. |
| `hashMap:RemoveAsync(key)` | Deletes a key. |
| `hashMap:ListItemsAsync(count)` | Pages through all items. |
| `sortedMap:SetAsync(key, value, expiration, sortKey?)` | Saves a value. Optional sort key controls order. |
| `sortedMap:GetRangeAsync(Enum.SortDirection.Descending, count)` | Returns the first `count` items in order. |
| `sortedMap:UpdateAsync` / `GetAsync` / `RemoveAsync` | Same idea as the hash map. |
| `queue:AddAsync(value, expiration, priority?)` | Adds an item. Higher priority is read first. |
| `queue:ReadAsync(count, allOrNothing?, waitTimeout?)` | Returns `items, readId`. Items become hidden (not removed) for the invisibility timeout. |
| `queue:RemoveAsync(readId)` | Removes the items from that read. You must call this after you handle them. |
| `queue:GetSizeAsync(excludeInvisible?)` | How many items are in the queue. |

## Example: simple matchmaking queue
`Script` in `ServerScriptService` of the lobby place.

```lua
local MemoryStoreService = game:GetService("MemoryStoreService")

-- Items we read stay hidden from other servers for 30 seconds
local queue = MemoryStoreService:GetQueue("Matchmaking", 30)
local MATCH_SIZE = 4

local function joinQueue(player: Player)
	local ok, err = pcall(function()
		queue:AddAsync(player.UserId, 120) -- entry expires after 2 minutes
	end)
	if not ok then
		warn("Could not join queue: " .. tostring(err))
	end
end

local function tryMakeMatch()
	local ok, items, readId = pcall(function()
		-- true = only return items if we get all 4
		return queue:ReadAsync(MATCH_SIZE, true, 5)
	end)
	if not ok or not items or #items < MATCH_SIZE then
		return
	end

	-- items is a list of UserIds. Those players may be in OTHER servers,
	-- so tell their servers to teleport them (see MessagingService).
	print("Match found:", table.concat(items, ", "))

	pcall(function()
		queue:RemoveAsync(readId)
	end)
end

task.spawn(function()
	while true do
		tryMakeMatch()
		task.wait(2)
	end
end)
```

## Gotchas
- **Wrap every call in `pcall`.** Calls can fail or be throttled, just like DataStores.
- **Queue reads don't delete.** `ReadAsync` hides items for the invisibility timeout. If you don't call `RemoveAsync(readId)` in time, the items come back and another server may read them too.
- **Pick an expiration on purpose.** Short for queues and presence (seconds to minutes). The maximum is 45 days.
- **Memory is shared by the whole experience**, not per server. The quota grows with how many players you have.
- **Clean up when players leave.** Remove their queue entry or lobby key in `PlayerRemoving`, or set short expirations so stale entries vanish.
- **UpdateAsync transform** may run more than once and must not yield. Return `nil` to cancel.
- **Hot keys:** thousands of servers writing one key (like a single "global counter") will throttle. Split data across keys or use a hash map.

## Limits
- Max value size: 32 KB per item. Max expiration: 45 days.
- Memory quota and request-unit limits scale with player count: check the Creator Docs for current limits.

## Related
- [[DataStoreService]]
- [[MessagingService]]
- [[TeleportService]]
- [[Round System]]
- [[Leaderboards]]
