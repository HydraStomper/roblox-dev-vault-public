---
tags: [roblox, luau-basics, modulescripts]
---

# ModuleScripts

How to split code into reusable ModuleScripts, where to put them, and the mistakes AI often makes with `require`.

## What a ModuleScript is

- A script that **returns one value** (almost always a table) and doesn't run until something calls `require` on it.
- Lets many scripts share the same functions and settings.
- Keeps each system in its own file, so Claude only has to read the part that matters.

## Basic shape

```lua
-- ReplicatedStorage.Shared.MathUtil (ModuleScript)
local MathUtil = {}

function MathUtil.formatNumber(n: number): string
	if n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(n)
end

return MathUtil
```

```lua
-- Any script on either side
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MathUtil = require(ReplicatedStorage.Shared.MathUtil)
print(MathUtil.formatNumber(12500)) -- 12.5K
```

## How require works

- The module's code runs **once**, the first time it's required. After that, `require` returns the **same table** every time.
- This means a module can hold shared state, like a table of player data that every server script uses.
- **Server and client each get their own copy.** A module required on the server and on a client are two separate tables. Changing one does not change the other. Use remotes to sync.
- `require` waits until the module finishes running. If the module yields forever (a `WaitForChild` that never resolves), the script that required it hangs too.

## Where to put modules

| Who uses it | Put it in |
|---|---|
| Server only (data, purchases, secrets) | ServerScriptService (or ServerStorage) |
| Client only (UI helpers, camera) | StarterPlayerScripts, or a client folder in ReplicatedStorage |
| Both (config, shared helpers, item lists) | ReplicatedStorage |

Modules in ReplicatedStorage can be read by exploiters. Never put admin lists, secret codes, or reward logic there.

## Common module patterns

### Config module
All tweakable numbers in one place. See the example in [[CLAUDE.md Starter]].

### Service module (one per system)

```lua
-- ServerScriptService.Systems.CoinService (ModuleScript)
local CoinService = {}

local balances: { [Player]: number } = {}

function CoinService.get(player: Player): number
	return balances[player] or 0
end

function CoinService.add(player: Player, amount: number)
	balances[player] = CoinService.get(player) + amount
	print("[Coins]", player.Name, "+", amount, "=", balances[player])
end

function CoinService.remove(player: Player)
	balances[player] = nil
end

return CoinService
```

```lua
-- ServerScriptService.Main (Script)
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local CoinService = require(ServerScriptService.Systems.CoinService)

Players.PlayerRemoving:Connect(function(player)
	CoinService.remove(player)
end)
```

A common setup is one Script that requires every service module and starts them. This makes the start order clear.

## Common mistakes

- **Circular requires.** Module A requires B and B requires A. Roblox stops this with an error. Fix it by moving the shared part into a third module, or by having one module pass itself to the other in an `init` function.
- **Forgetting `return`.** A module must return exactly one value. Missing it causes an error when required.
- **Requiring the wrong thing.** Pass the ModuleScript instance itself (`require(Shared.Config)`), not its parent folder or a Script.
- **Requiring a server module from the client.** It's in ServerScriptService, so the client can't see it; `WaitForChild` hangs.
- **Expecting state to sync.** Setting `Config.Price = 5` on the client doesn't change the server's copy.
- **Doing heavy work at the top of a module.** It runs during `require` and slows down every script that needs it. Put work in functions.
- **Leaking player tables.** If a module stores data per player, clear it on `PlayerRemoving`.

## Related
- [[Where Scripts Go]]
- [[Client vs Server]]
- [[CLAUDE.md Starter]]
- [[Types in Luau]]
- [[Tables and Loops]]
