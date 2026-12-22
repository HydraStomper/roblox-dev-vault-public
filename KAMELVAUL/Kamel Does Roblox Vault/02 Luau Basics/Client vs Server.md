---
tags: [roblox, luau-basics, client-server, replication]
---

# Client vs Server

What runs on the server, what runs on each player's device, and how they talk to each other.

## The two sides

| | Server | Client |
|---|---|---|
| What it is | Roblox's computer running the game | Each player's own device |
| How many | One per game server | One per player |
| Script type | `Script` | `LocalScript` (or Script with RunContext set to Client) |
| Can see | Everything in the game | What's replicated to it, plus its own UI |
| Owns | Money, data, items, damage, results | Input, camera, UI, local effects |
| Trust it? | Yes | **Never** |

## Replication (what gets copied where)

- **Server changes copy to all clients.** If the server sets `part.Color`, everyone sees it.
- **Client changes stay on that client.** If a LocalScript sets `part.Color`, only that player sees it. The server and other players don't.
- Exceptions to know:
  - A player's own character movement is controlled by their client and copied to the server. This is why speed hacks exist; check positions on the server when it matters.
  - Physics of unanchored parts near a player can be simulated by that player's client (network ownership).
  - Animations played on your own character from the client still show for everyone.
- Things in **ServerScriptService** and **ServerStorage** are never sent to clients. Clients can't see or read them.
- Things in **ReplicatedStorage** are sent to everyone. Don't put secrets there.

## Who does what

| Task | Side |
|---|---|
| Giving coins, items, XP | Server |
| Saving and loading data (DataStoreService) | Server |
| Checking purchases (MarketplaceService receipts) | Server |
| Damage, health, kills | Server |
| Round timer, winners | Server (tell clients to display it) |
| Reading keyboard, mouse, touch, gamepad | Client |
| UI: opening menus, button clicks | Client |
| Camera | Client |
| Cosmetic-only effects (screen shake, local sounds) | Client |

## Talking between them

Use **RemoteEvents** (one-way messages) and **RemoteFunctions** (ask and wait for an answer). Put them in ReplicatedStorage so both sides can find them.

```lua
-- ServerScriptService.ShopServer (Script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyItem")

buyRemote.OnServerEvent:Connect(function(player, itemId)
	-- 'player' is filled in by Roblox and can't be faked.
	-- 'itemId' comes from the client and CAN be faked: check it.
	if typeof(itemId) ~= "string" then return end
	print("[Shop]", player.Name, "wants", itemId)
end)
```

```lua
-- StarterPlayerScripts.ShopClient (LocalScript)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyItem")

buyRemote:FireServer("SpeedBoots")  -- send only WHAT they want, never the price
```

Server to client: `remote:FireClient(player, ...)` or `remote:FireAllClients(...)`, received with `OnClientEvent`.

Full details: [[RemoteEvents and RemoteFunctions]].

## Things that only work on one side

| Only on client | Only on server |
|---|---|
| `Players.LocalPlayer` | DataStoreService |
| `UserInputService` input events | `MarketplaceService.ProcessReceipt` |
| `workspace.CurrentCamera` (for the player's view) | Reading ServerStorage / ServerScriptService |
| PlayerGui changes the player sees | MessagingService, MemoryStoreService |

`Players.LocalPlayer` is `nil` in a server Script. That's one of the most common AI mistakes.

## Server-authoritative in one sentence

The client **asks**, the server **decides**. The client says "I clicked buy"; the server checks the price, the coins, and the cooldown, then changes the values.

## Common mistakes

- Changing leaderstats in a LocalScript. It shows on that screen only and never saves.
- Sending the price or reward amount from the client.
- Putting a `RemoteFunction` call from server to client (`InvokeClient`). A bad client can make the server wait forever. Avoid it.
- Putting server modules with secrets (admin lists, code rewards) in ReplicatedStorage.
- Testing alone in Studio and thinking it works for everyone. Use the multi-client test in Studio to check others see the change.

## Related
- [[Where Scripts Go]]
- [[RemoteEvents and RemoteFunctions]]
- [[Never Trust the Client]]
- [[Validating Remotes]]
- [[Events and Connections]]
