---
tags: [roblox, engine-reference, teleport]
---

# TeleportService

Reference card for moving players between places and servers in your experience. Teleports start on the **server**; a few helpers run on the client.

## What it's for
- Lobby to match: send a group into a fresh private (reserved) server of a game place.
- Hub worlds: walk into a portal to go to another place in the same experience.
- Following a friend into their server, or sending players back to the lobby after a round.

## Key API

| Name | Side | What it does |
|---|---|---|
| `TeleportService:TeleportAsync(placeId, players, teleportOptions?)` | Server | Teleports an array of players. Yields. Returns a `TeleportAsyncResult`. |
| `TeleportOptions` (instance) | Server | Settings for one teleport (see below). |
| `options.ShouldReserveServer = true` | Server | Make a new reserved (private) server and send the group there. |
| `options.ReservedServerAccessCode` | Server | Join an existing reserved server by its code. |
| `options.ServerInstanceId` | Server | Join a specific public server (by `JobId`). |
| `options:SetTeleportData(table)` | Server | Small data that travels with the players. |
| `result.ReservedServerAccessCode` / `result.PrivateServerId` | Server | Code for the reserved server you just made, so you can send more people later. |
| `TeleportService.TeleportInitFailed` | Server | Event `(player, teleportResult, errorMessage, placeId, teleportOptions)` when a teleport fails. |
| `player:GetJoinData().TeleportData` | Server | Read teleport data in the new server. |
| `TeleportService:GetLocalPlayerTeleportData()` | Client | Read teleport data on the client. |
| `TeleportService:SetTeleportGui(screenGui)` | Client | Custom loading screen shown during the teleport. |
| `TeleportService:GetPlayerPlaceInstanceAsync(userId)` | Server | Find which place/server a user is in (for "join friend"). |

## Example: send a party to a new match server
`Script` in `ServerScriptService` of the lobby.

```lua
local TeleportService = game:GetService("TeleportService")

local MATCH_PLACE_ID = 0 -- a place inside THIS experience
local MAX_RETRIES = 3
local retries: { [Player]: number } = {}

local function sendToMatch(players: { Player })
	local options = Instance.new("TeleportOptions")
	options.ShouldReserveServer = true
	options:SetTeleportData({ mode = "Classic" })

	local ok, result = pcall(function()
		return TeleportService:TeleportAsync(MATCH_PLACE_ID, players, options)
	end)
	if not ok then
		warn("Teleport failed to start: " .. tostring(result))
	end
	return ok
end

-- Teleports can fail after they start (server full, network). Retry a few times.
TeleportService.TeleportInitFailed:Connect(function(player, teleportResult, errorMessage, placeId, teleportOptions)
	local count = (retries[player] or 0) + 1
	retries[player] = count
	warn(player.Name .. " teleport failed (" .. teleportResult.Name .. "): " .. errorMessage)
	if count > MAX_RETRIES then
		return
	end
	task.wait(2)
	pcall(function()
		TeleportService:TeleportAsync(placeId, { player }, teleportOptions)
	end)
end)
```

## Gotchas
- **Doesn't work in Studio.** Teleports fail in Studio testing. Publish and test in a live server (a private test server works well).
- **Save before teleporting.** The old server sees the player leave (`PlayerRemoving`) and the new server may load their data quickly. Use session locking or save first so data doesn't roll back. See [[Player Data Saving]].
- **Teleport data passes through the client**, so an exploiter could change it. Use it for harmless info (map choice, party id). Never put coins, items, or "is admin" in it. Keep real data in a DataStore.
- **Always `pcall` and handle `TeleportInitFailed`.** Teleports fail more often than you'd think. Retry with a limit, then tell the player.
- **Only places in the same experience** by default. Teleporting to other experiences needs *Allow Third Party Teleports* turned on in Game Settings > Security.
- **Players on other servers:** `TeleportAsync` can only move players in the current server. To gather players from many servers, use [[MemoryStoreService]] for the queue and [[MessagingService]] to tell each server to send its players to the same `ReservedServerAccessCode`.
- **Reserved servers are invite-only.** Nobody can join them from the game page. When it's empty for a while, it shuts down.
- **Use `TeleportAsync`.** Older methods are deprecated: `Teleport`, `TeleportToPlaceInstance`, `TeleportToPrivateServer`, `TeleportPartyAsync`, `TeleportToSpawnByName`, `ReserveServer`. Use `TeleportOptions.ShouldReserveServer` instead of `ReserveServer`.
- **Clean up** your retry table in `PlayerRemoving` so it doesn't grow forever.

## Limits
- Max players per call and teleport rate limits: check the Creator Docs for current limits.

## Related
- [[MemoryStoreService]]
- [[MessagingService]]
- [[Player Data Saving]]
- [[Round System]]
