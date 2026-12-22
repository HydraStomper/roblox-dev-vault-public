---
tags: [roblox, engine-reference, tags]
---

# CollectionService

Reference card for tags: label many objects with a word, then run one script for all of them. Works on **both** sides.

## What it's for
- Instead of putting a copy of a script in every kill brick, coin, or door, tag them (`"KillBrick"`) and have **one** script handle every tagged object.
- Easy to update: change one script, every tagged object changes.
- Tags can be added in Studio (select a part, then the **Tags** section in the Properties window) or from code.

## Key API

| Name | What it does |
|---|---|
| `CollectionService:GetTagged(tag)` | Array of every instance that has the tag right now. |
| `CollectionService:GetInstanceAddedSignal(tag)` | Event that fires when an instance gets the tag (or a tagged instance appears). |
| `CollectionService:GetInstanceRemovedSignal(tag)` | Event that fires when the tag is removed or the instance leaves the game. |
| `CollectionService:AddTag(instance, tag)` | Adds a tag. Same as `instance:AddTag(tag)`. |
| `CollectionService:RemoveTag(instance, tag)` | Removes a tag. Same as `instance:RemoveTag(tag)`. |
| `CollectionService:HasTag(instance, tag)` | `true` if it has the tag. Same as `instance:HasTag(tag)`. |
| `CollectionService:GetTags(instance)` | All tags on an instance. Same as `instance:GetTags()`. |
| `CollectionService:GetAllTags()` | Every tag name used in the place. |

## Example: one script for every kill brick
`Script` in `ServerScriptService`. Tag any part `KillBrick`.

```lua
local CollectionService = game:GetService("CollectionService")

local TAG = "KillBrick"
local connections: { [Instance]: RBXScriptConnection } = {}

local function setup(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	connections[instance] = instance.Touched:Connect(function(hit: BasePart)
		local character = hit.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = 0
		end
	end)
end

local function cleanup(instance: Instance)
	local connection = connections[instance]
	if connection then
		connection:Disconnect()
		connections[instance] = nil
	end
end

-- Handle parts that already exist AND parts added later
for _, instance in CollectionService:GetTagged(TAG) do
	setup(instance)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(setup)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(cleanup)
```

## Gotchas
- **Always do both:** loop `GetTagged` for what exists now, **and** connect `GetInstanceAddedSignal` for what comes later. Using only one misses objects.
- **Clean up on removed.** Disconnect connections and stop loops in the removed handler, or you leak memory when objects are destroyed.
- **Tags replicate one way.** Tags added on the server show on clients. Tags added on a client stay on that client only.
- **StreamingEnabled:** on the client, tagged parts stream in and out as the player moves. The added/removed signals fire each time, so the client setup must handle a part showing up more than once.
- **Check the class.** A tag can go on anything (a Model, a Folder). Check `IsA` before using part-only properties.
- **Tagged Models:** if you tag a Model, `Touched` doesn't exist on it. Connect to its parts or its `PrimaryPart`.
- **Tag names are case sensitive.** `"KillBrick"` and `"killbrick"` are different tags. Keep tag names in one shared ModuleScript to avoid typos.
- **Tags vs attributes:** a tag says *what* something is ("Coin"). An attribute stores a *value* on it (`Value = 5`). They work great together. See [[Attributes]].
- **Touched on the server** fires for anything touching, including other parts. Always check that the hit belongs to a character before acting.

## Related
- [[Attributes]]
- [[Events and Connections]]
- [[Performance and Streaming]]
- [[Checkpoints and Obby]]
- [[ModuleScripts]]
