---
tags: [roblox, engine-reference, attributes]
---

# Attributes

Reference card for attributes: custom named values you store on any Instance. Used on **both** sides; the server's values replicate to clients.

## What they're for
- Storing small settings or state on objects: a coin's `Value`, a door's `Locked`, a player's `IsVIP`, an enemy's `Damage`.
- Replacing piles of `IntValue`/`BoolValue` objects with something lighter and cleaner.
- Letting builders tune numbers in the Properties window (Attributes section) without touching code.

## Key API

| Name | What it does |
|---|---|
| `instance:SetAttribute(name, value)` | Sets (or creates) an attribute. Set to `nil` to remove it. |
| `instance:GetAttribute(name)` | Returns the value, or `nil` if it doesn't exist. |
| `instance:GetAttributes()` | Dictionary of every attribute on the instance. |
| `instance:GetAttributeChangedSignal(name)` | Event that fires when that one attribute changes. |
| `instance.AttributeChanged` | Event `(name)` that fires when any attribute changes. |

## Supported value types
- `string`, `number`, `boolean`
- `Vector2`, `Vector3`, `CFrame`, `Color3`, `BrickColor`
- `UDim`, `UDim2`, `Rect`, `NumberRange`, `NumberSequence`, `ColorSequence`
- **Not allowed:** tables, Instances, functions. (Store an Instance by putting an `ObjectValue` inside it, or store a table as a JSON string with [[HttpService and JSON]].)

## Example: a door with a Locked attribute
Server (`Script` in `ServerScriptService`):

```lua
local door = workspace:WaitForChild("VaultDoor") :: BasePart

door:SetAttribute("Locked", true)
door:SetAttribute("RequiredLevel", 5)

-- Unlock it after 30 seconds
task.delay(30, function()
	door:SetAttribute("Locked", false)
end)
```

Client (`LocalScript` in `StarterPlayerScripts`), reacting to changes:

```lua
local door = workspace:WaitForChild("VaultDoor") :: BasePart

local function updateLook()
	local locked = door:GetAttribute("Locked") == true
	door.Color = if locked then Color3.fromRGB(200, 50, 50) else Color3.fromRGB(50, 200, 80)
end

updateLook()
door:GetAttributeChangedSignal("Locked"):Connect(updateLook)
```

Reading with a default:

```lua
local damage = (enemy:GetAttribute("Damage") :: number?) or 10
```

## Gotchas
- **Replication is one way.** Server sets -> every client sees it. Client sets -> only that client sees it; the server never knows. Never let the server read client-set attributes for anything important.
- **Clients can read everything replicated.** Don't store secrets (answers, hidden loot tables) in attributes on replicated objects.
- **Missing attributes return `nil`.** Always handle `nil` with a default (`or 10`). Typos in names also return `nil` silently, so keep names in one shared constants module.
- **Names:** use letters, numbers, and underscores. Names starting with `RBX` are reserved for Roblox.
- **No tables.** Split into several attributes or encode as a JSON string (and decode with `pcall`).
- **Numbers are doubles.** There is no separate integer type; `5` and `5.0` are the same.
- **Change events only fire on real changes.** Setting the same value again does nothing.
- **Do the initial read too.** Connecting to the change signal alone misses the current value. Call your update function once at start (like `updateLook()` above).
- **Attributes vs tags:** use a tag to say what something *is* ([[CollectionService]]), and attributes to store its *values*. Find all tagged objects, then read their attributes.
- **Attributes on players:** `player:SetAttribute("IsVIP", true)` on the server is a handy way for client UI to read state. Keep the real source of truth (saved data) on the server.
- **Not saved automatically.** Attributes reset when the server restarts. Save what matters with [[DataStoreService]].

## Related
- [[CollectionService]]
- [[Client vs Server]]
- [[Never Trust the Client]]
- [[HttpService and JSON]]
- [[Currency and Leaderstats]]
