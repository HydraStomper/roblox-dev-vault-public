---
tags: [roblox, luau-basics, types, type-checking]
---

# Types in Luau

How to add type annotations to Luau code so Studio catches mistakes before you press Play.

## Why bother

- Studio's Script Analysis underlines type mistakes as you write (wrong argument, misspelled field, possible `nil`).
- Types make code easier for Claude to read and change correctly. A function marked `(player: Player, amount: number)` is hard to misuse.
- Types are only checked in the editor. They don't change how the game runs and don't slow it down.

## Turning checking on

Put one of these on the **very first line** of a script:

| Line | Checking |
|---|---|
| `--!nocheck` | Off |
| `--!nonstrict` | Light (default); only obvious problems |
| `--!strict` | Full; flags anything it can't prove is safe |

Start with no header or `--!nonstrict`. Use `--!strict` on important modules (data, shop, purchases) once you're comfortable.

## Annotating

```lua
local coins: number = 0
local name: string = "Noob"
local target: Part? = nil          -- ? means "this or nil"

local function give(player: Player, amount: number): boolean
	if amount <= 0 then
		return false
	end
	return true
end
```

| Type | Example |
|---|---|
| `number`, `string`, `boolean` | Basic values |
| `nil` | Nothing |
| `Player`, `Part`, `Model`, `Instance` | Roblox classes |
| `Vector3`, `CFrame`, `Color3` | Roblox data types |
| `{ string }` | Array of strings |
| `{ [string]: number }` | Dictionary of string keys to numbers |
| `string?` | A string or nil |
| A pipe between strings (see ItemInfo below) | Only these exact strings |
| `(number) -> boolean` | A function that takes a number, returns a boolean |
| `any` | Turns checking off for this value; avoid when you can |

## Making your own types

```lua
type ItemInfo = {
	Name: string,
	Price: number,
	Rarity: "Common" | "Rare" | "Legendary",
	Damage: number?,         -- optional field
}

local Sword: ItemInfo = {
	Name = "Sword",
	Price = 100,
	Rarity = "Common",
}
```

Share a type from a ModuleScript with `export type`:

```lua
-- ReplicatedStorage.Shared.Types (ModuleScript)
export type PlayerData = {
	Coins: number,
	Level: number,
	Owned: { [string]: boolean },
}

return {}
```

```lua
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local data: Types.PlayerData = { Coins = 0, Level = 1, Owned = {} }
```

## Narrowing (checking before using)

The type checker understands `if` checks:

```lua
local function getHumanoid(model: Model): Humanoid?
	return model:FindFirstChildOfClass("Humanoid")
end

local hum = getHumanoid(character)
if hum then
	hum.WalkSpeed = 24      -- safe: hum can't be nil here
end
```

```lua
-- Check what a remote sent, since clients can send anything
remote.OnServerEvent:Connect(function(player, itemId: unknown)
	if typeof(itemId) ~= "string" then return end
	-- itemId is a string from here on
end)
```

## Casting

When you know better than the checker, cast with `::`.

```lua
local gui = player.PlayerGui:WaitForChild("ShopGui") :: ScreenGui
```

A cast doesn't check anything at runtime. If you're wrong, it still breaks. Prefer `IsA` checks for anything uncertain.

## Typing a module

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Shop = {}

function Shop.getPrice(itemId: string): number?
	local info = Config.Shop[itemId]
	return if info then info.Price else nil
end

return Shop
```

## Common mistakes

- Putting `--!strict` anywhere but the first line (it's ignored).
- Using `any` everywhere to make warnings go away. That removes the point of types.
- Casting remote arguments (`itemId :: string`) instead of checking them. A cast trusts the client; a `typeof` check doesn't.
- Typing a field as required when it's sometimes missing. Use `?`.
- Thinking types protect against exploiters. They only help in the editor.

## Related
- [[Luau Cheat Sheet]]
- [[ModuleScripts]]
- [[Common Luau Errors]]
- [[Validating Remotes]]
- [[Tables and Loops]]
