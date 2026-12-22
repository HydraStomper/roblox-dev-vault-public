---
tags: [roblox, luau-basics, cheat-sheet]
---

# Luau Cheat Sheet

Quick reference for everyday Luau syntax and the most-used built-in functions in Roblox scripts.

## Variables and values

```lua
local coins = 0              -- always use local
local name = "Noob"
local alive = true
local nothing = nil

coins += 10                  -- also -=, *=, /=, //=, %=, ..=
local msg = `Hi {name}, you have {coins} coins`  -- string interpolation (backticks)
local joined = "a" .. "b"    -- join strings
local len = #"hello"         -- 5
```

| Operator | Meaning |
|---|---|
| `==` / `~=` | equal / not equal (`~=`, not `!=`) |
| `and` / `or` / `not` | logic (not `&&`, double pipe, or `!`) |
| `//` | floor division (`7 // 2` is `3`) |
| `%` | remainder |
| `^` | power |

Only `nil` and `false` are "falsy". `0` and `""` count as true.

## If statements

```lua
if coins >= 100 then
	print("rich")
elseif coins > 0 then
	print("some")
else
	print("broke")
end

-- if-expression (like a ternary)
local label = if coins >= 100 then "Rich" else "Poor"

-- default value
local speed = savedSpeed or 16
```

## Loops

```lua
for i = 1, 10 do print(i) end          -- 1 to 10
for i = 10, 1, -1 do print(i) end      -- count down
for index, value in items do end        -- loop any table
while running do task.wait(1) end
repeat count += 1 until count >= 5
-- break: leave the loop; continue: skip to next pass
```

More in [[Tables and Loops]].

## Functions

```lua
local function add(a, b)
	return a + b
end

local function getStats()
	return 10, 20             -- return more than one value
end
local hp, mp = getStats()

local onClick = function() print("clicked") end
```

Define a local function **above** the code that calls it.

## Tables

```lua
local list = { "Sword", "Shield" }        -- array, starts at 1
local data = { Coins = 0, Level = 1 }      -- dictionary
print(list[1], data.Coins, data["Level"])
table.insert(list, "Bow")
```

## Common built-ins

| Function | Does |
|---|---|
| `print(...)` / `warn(...)` | Output (warn is orange) |
| `error("msg")` | Stop with an error |
| `tostring(x)` / `tonumber(s)` | Convert (tonumber returns nil if it can't) |
| `typeof(x)` | Type name, including Roblox types (`"Vector3"`, `"Instance"`) |
| `math.floor`, `math.ceil`, `math.round` | Rounding |
| `math.clamp(x, min, max)` | Keep x between min and max |
| `math.random(1, 6)` | Random whole number |
| `Random.new():NextNumber()` | Random object, better for lots of rolls |
| `math.min`, `math.max`, `math.abs` | Usual math |
| `string.format("%.1f", 3.14159)` | `"3.1"` |
| `string.lower`, `string.upper` | Change case |
| `string.split("a,b", ",")` | `{"a", "b"}` |
| `string.sub(s, 1, 3)` | First 3 characters |
| `os.time()` | Seconds since 1970 (for daily rewards, cooldowns that save) |
| `os.clock()` | High-precision timer (for measuring how long code takes) |

## Tasks and timing

```lua
task.wait(2)                         -- pause this thread 2 seconds
task.spawn(function() end)           -- run now in a new thread
task.delay(5, function() end)        -- run after 5 seconds
task.defer(function() end)           -- run a moment later
local t = task.spawn(loopFunction)
task.cancel(t)                       -- stop a thread
```

Never use the old `wait()`, `spawn()`, or `delay()`.

## Safe calls

```lua
local ok, result = pcall(function()
	return someDataStore:GetAsync(key)
end)
if not ok then
	warn("[Data] load failed:", result)
end
```

Use `pcall` for things that can fail for reasons outside your code (DataStores, HTTP, marketplace calls). Don't use it to hide your own bugs.

## Getting services and objects

```lua
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local part = workspace:FindFirstChild("Door")      -- nil if missing
local remote = ReplicatedStorage:WaitForChild("BuyItem") -- waits until it exists
local new = Instance.new("Part")
new.Anchored = true
new.Parent = workspace                             -- set Parent last
```

## Related
- [[Tables and Loops]]
- [[Events and Connections]]
- [[Common Luau Errors]]
- [[Types in Luau]]
- [[Where Scripts Go]]
