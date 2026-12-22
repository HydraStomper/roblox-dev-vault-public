---
tags: [roblox, luau-basics, tables, loops]
---

# Tables and Loops

How to store lists and data in Luau tables, and how to loop over them safely.

## Two kinds of tables

| Kind | Looks like | Keys | Use for |
|---|---|---|---|
| Array | `{ "Sword", "Bow" }` | 1, 2, 3... | Ordered lists: inventory slots, round players |
| Dictionary | `{ Coins = 10, Level = 2 }` | Names (or any value) | Named data: player stats, item info |

Arrays start at **1**, not 0.

```lua
local items = { "Sword", "Bow", "Shield" }
print(items[1])           -- Sword
print(#items)             -- 3 (length, arrays only)

local stats = { Coins = 10, Level = 2 }
print(stats.Coins)        -- 10
stats.Gems = 5            -- add a key
stats.Level = nil         -- remove a key
```

`#` only works for arrays. On a dictionary it gives a wrong or zero answer. Count dictionary entries with a loop.

## Nested tables

```lua
local ItemInfo = {
	Sword = { Price = 100, Damage = 10 },
	Bow = { Price = 250, Damage = 7, Range = 50 },
}
print(ItemInfo.Sword.Price)        -- 100
print(ItemInfo["Bow"].Range)       -- 50

local id = "Sword"
local info = ItemInfo[id]          -- look up by a variable
if not info then warn("[Shop] unknown item", id) end
```

## Array functions

| Function | Does |
|---|---|
| `table.insert(t, v)` | Add to the end |
| `table.insert(t, 1, v)` | Add at position 1 (shifts others) |
| `table.remove(t)` | Remove and return the last item |
| `table.remove(t, i)` | Remove item at position i (shifts others down) |
| `table.find(t, v)` | Position of v, or nil |
| `table.sort(t, fn)` | Sort in place |
| `table.concat(t, ", ")` | Join strings: `"a, b, c"` |
| `table.clear(t)` | Empty the table, keep the same table |
| `table.clone(t)` | Shallow copy (nested tables are still shared) |

## Loops over tables

```lua
-- Any table (Luau's generalized iteration)
for key, value in stats do
	print(key, value)
end

-- Arrays, in order
for i, item in ipairs(items) do
	print(i, item)
end

-- Dictionaries (order is NOT guaranteed)
for name, info in pairs(ItemInfo) do
	print(name, info.Price)
end
```

- Arrays loop in order (1, 2, 3...).
- **Dictionaries have no order.** If you need a sorted shop list, keep an array of ids or sort them first.

## Sorting

```lua
local scores = {
	{ Name = "A", Score = 50 },
	{ Name = "B", Score = 90 },
}
table.sort(scores, function(a, b)
	return a.Score > b.Score   -- highest first
end)
```

The compare function must return `true` only when `a` should come before `b`. Using `>=` can cause errors.

## Removing while looping

Removing items while looping forward skips items. Loop backwards instead:

```lua
for i = #items, 1, -1 do
	if items[i] == "Bow" then
		table.remove(items, i)
	end
end
```

For dictionaries, setting a key to `nil` that you're currently on is fine.

## Looping over instances

```lua
for _, part in workspace.Coins:GetChildren() do      -- direct children
	if part:IsA("BasePart") then
		part.Transparency = 0
	end
end

for _, obj in workspace.Map:GetDescendants() do      -- everything inside
	if obj:IsA("ProximityPrompt") then
		obj.Enabled = true
	end
end
```

Use `:IsA()` to check type before using properties. Folders can contain more than you expect.

## Copying tables

```lua
local a = { Coins = 1 }
local b = a            -- NOT a copy; same table
b.Coins = 99
print(a.Coins)         -- 99

local c = table.clone(a) -- real (shallow) copy
```

When saving default player data, copy the template for each player. Otherwise every player shares one table. For nested templates, use a deep copy function.

```lua
local function deepCopy(t)
	local copy = {}
	for k, v in t do
		copy[k] = if type(v) == "table" then deepCopy(v) else v
	end
	return copy
end
```

## Common mistakes

- Starting arrays at 0.
- Using `#` on a dictionary.
- Expecting dictionaries to loop in the order you wrote them.
- Using a Player object as a dictionary key and never removing it on `PlayerRemoving` (memory leak).
- Sharing one default-data table between all players.
- Arrays with holes (`{1, nil, 3}`): `#` and `ipairs` behave unpredictably. Remove with `table.remove` instead of setting to nil.

## Related
- [[Luau Cheat Sheet]]
- [[Types in Luau]]
- [[ModuleScripts]]
- [[Player Data Saving]]
- [[Inventory System]]
