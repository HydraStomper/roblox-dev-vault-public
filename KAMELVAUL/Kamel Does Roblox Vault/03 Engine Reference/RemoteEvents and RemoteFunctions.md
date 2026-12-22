---
tags: [roblox, engine-reference, remotes]
---

# RemoteEvents and RemoteFunctions

Reference card for talking between the client and the server. Used on **both** sides.

## What they're for
- The client can't change the server's world directly. It asks the server through a remote, and the server decides.
- **RemoteEvent:** one-way message. No answer. Use this for almost everything.
- **RemoteFunction:** a call that waits for a return value. Use only client -> server, for "give me data" requests.
- **UnreliableRemoteEvent:** like a RemoteEvent, but messages can be dropped or arrive out of order. Use for frequent cosmetic updates (aim direction, effect positions) where only the latest value matters.

Put remotes in `ReplicatedStorage` (for example a `Remotes` folder) so both sides can see them. Create them in Studio or from a server script, never from a LocalScript.

## Key API

| Name | Side | What it does |
|---|---|---|
| `remoteEvent:FireServer(...)` | Client | Sends to the server. |
| `remoteEvent.OnServerEvent:Connect(fn(player, ...))` | Server | Runs when a client fires. `player` is added for you. |
| `remoteEvent:FireClient(player, ...)` | Server | Sends to one player. |
| `remoteEvent:FireAllClients(...)` | Server | Sends to everyone. |
| `remoteEvent.OnClientEvent:Connect(fn(...))` | Client | Runs when the server fires to this client. |
| `remoteFunction:InvokeServer(...)` | Client | Calls the server and waits for the return value. |
| `remoteFunction.OnServerInvoke = fn(player, ...)` | Server | The function that answers. Only one at a time. |
| `remoteFunction:InvokeClient(player, ...)` | Server | Calls a client and waits. **Avoid.** |
| `remoteFunction.OnClientInvoke = fn(...)` | Client | Answers `InvokeClient`. |

## Example
Folder `ReplicatedStorage/Remotes` holds a RemoteEvent `EquipItem`, a RemoteEvent `Notify`, and a RemoteFunction `GetShopPrices`.

Server (`Script` in `ServerScriptService`):

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local PRICES = { Sword = 100, Bow = 250 }

Remotes.EquipItem.OnServerEvent:Connect(function(player: Player, itemName: unknown)
	-- Check the type and value. Exploiters can send anything.
	if typeof(itemName) ~= "string" or PRICES[itemName] == nil then
		return
	end
	-- Also check the player actually owns the item before equipping.
	print(player.Name .. " equips " .. itemName)
	Remotes.Notify:FireClient(player, "Equipped " .. itemName)
end)

Remotes.GetShopPrices.OnServerInvoke = function(_player: Player)
	return PRICES
end
```

Client (`LocalScript` in `StarterPlayerScripts`):

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

Remotes:WaitForChild("Notify").OnClientEvent:Connect(function(message: string)
	print("Server says: " .. message)
end)

local ok, prices = pcall(function()
	return Remotes:WaitForChild("GetShopPrices"):InvokeServer()
end)
if ok then
	print("Sword costs", prices.Sword)
end

Remotes:WaitForChild("EquipItem"):FireServer("Sword")
```

## Gotchas
- **Don't pass the player yourself.** On the server, the first argument of `OnServerEvent` / `OnServerInvoke` is always the sending player. `FireServer(player, x)` would make `x` the third argument.
- **Never trust what the client sends.** Check types, ranges, ownership, distance, and cooldowns on the server. Never send "add 100 coins" from the client; send "I clicked buy on item X" and let the server work out the price. See [[Validating Remotes]].
- **InvokeClient is dangerous.** If the client errors, leaves, or never returns, the server thread can hang forever or throw. Use a RemoteEvent to ask and another RemoteEvent to answer instead.
- **Only one `OnServerInvoke`.** Assigning it again replaces the old function. Same for `OnClientInvoke`.
- **InvokeServer yields** until the server returns. If the server function errors, the error comes back to the client, so wrap it in `pcall`.
- **What can be sent:** numbers, strings, booleans, `nil`, tables, Vector3, CFrame, Color3, and Instances. Rules:
  - Use arrays **or** string-keyed dictionaries, not mixed tables (data can be lost).
  - Metatables are stripped, and functions can't be sent.
  - An Instance arrives as `nil` if the receiver can't see it (for example something in `ServerStorage`, or a part not streamed in yet).
- **Don't fire every frame.** Too many messages lag the game. Batch updates, send only changes, and use UnreliableRemoteEvent for high-frequency visuals.
- **Rate limit** remotes that do anything costly. See [[Rate Limiting]].
- Use `WaitForChild` on the client. Remotes may not have replicated yet when a LocalScript starts.

## Limits
- Payload size and throughput have limits (UnreliableRemoteEvent payloads are smaller): check the Creator Docs for current limits.

## Related
- [[Client vs Server]]
- [[Validating Remotes]]
- [[Never Trust the Client]]
- [[Rate Limiting]]
- [[Where Scripts Go]]
