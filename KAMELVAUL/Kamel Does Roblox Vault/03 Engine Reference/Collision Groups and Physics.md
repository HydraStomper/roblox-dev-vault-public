---
tags: [roblox, engine-reference, physics]
---

# Collision Groups and Physics

Reference card for controlling what collides with what, plus the core physics properties and who simulates them. Set up on the **server** (or in Studio).

## What it's for
- **Collision groups:** let players walk through each other, let pets pass through players, make a door only one team can pass.
- **Physics properties:** anchoring, collisions, touch and raycast filtering, mass, velocity.
- **Network ownership:** deciding whether the server or a player's device simulates a moving part.

## Collision group API
Collision groups now live on `Workspace` (and any `WorldModel`). The old `PhysicsService` collision methods are **deprecated**.

| Name | What it does |
|---|---|
| `workspace:RegisterCollisionGroup(name)` | Creates a group. |
| `workspace:CollisionGroupSetCollidable(a, b, canCollide)` | Sets whether group `a` and group `b` collide. Use the same name twice for "within the group". |
| `workspace:CollisionGroupsAreCollidable(a, b)` | Checks the current rule. |
| `workspace:IsCollisionGroupRegistered(name)` | `true` if it exists. |
| `workspace:GetRegisteredCollisionGroups()` | List of all groups. |
| `workspace:UnregisterCollisionGroup(name)` / `RenameCollisionGroup(old, new)` | Remove or rename. |
| `workspace:GetMaxCollisionGroups()` | How many groups you're allowed. |
| `part.CollisionGroup = "Name"` | Puts a part in a group (string). Every part starts in `"Default"`. |

You can also make groups in Studio with the **Collision Groups** editor (Window > 3D).

## Core physics properties

| Name | What it does |
|---|---|
| `Anchored` | Part doesn't move from physics at all. |
| `CanCollide` | Other parts bump into it. |
| `CanTouch` | Fires `Touched` events. Turn off on decoration to save work. |
| `CanQuery` | Can be hit by raycasts and spatial queries. |
| `Massless` | Adds no mass to its assembly (welded accessories, decorations). |
| `CustomPhysicalProperties` | `PhysicalProperties.new(density, friction, elasticity)`. |
| `AssemblyLinearVelocity` / `AssemblyAngularVelocity` | Current speed of the whole welded group. |
| `part:ApplyImpulse(vector)` | Instant push (knockback, launch pads). |
| `part:SetNetworkOwner(player or nil)` | Who simulates it. `nil` = server. |
| `part:GetNetworkOwner()` / `SetNetworkOwnershipAuto()` | Check owner / give control back to the engine. |

Movers to use: `LinearVelocity`, `AngularVelocity`, `AlignPosition`, `AlignOrientation`, `VectorForce`. The old `BodyVelocity`, `BodyPosition`, `BodyGyro`, and `BodyForce` are deprecated.

## Example: players don't collide with each other
`Script` in `ServerScriptService`.

```lua
local Players = game:GetService("Players")

local GROUP = "Players"
if not workspace:IsCollisionGroupRegistered(GROUP) then
	workspace:RegisterCollisionGroup(GROUP)
end
workspace:CollisionGroupSetCollidable(GROUP, GROUP, false)

local function setGroup(instance: Instance)
	if instance:IsA("BasePart") then
		instance.CollisionGroup = GROUP
	end
end

local function onCharacterAdded(character: Model)
	for _, descendant in character:GetDescendants() do
		setGroup(descendant)
	end
	-- Accessories and tools are added a moment later
	character.DescendantAdded:Connect(setGroup)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
```

## Gotchas
- **Setting a group on a Model does nothing.** `CollisionGroup` is a BasePart property. Loop through the model's parts (and new parts added later).
- **Use the Workspace methods.** `PhysicsService:RegisterCollisionGroup`, `CollisionGroupSetCollidable`, `SetPartCollisionGroup`, `CreateCollisionGroup` and friends are deprecated. Older tutorials and AI answers still use them.
- **Group count is limited.** Plan a few broad groups (Players, NPCs, Pets, Projectiles) instead of one per object. Check `GetMaxCollisionGroups()`.
- **`Touched` can still fire** between groups that don't collide. Turn on `Workspace.TouchesUseCollisionGroups` in Studio (Workspace properties) if touches should follow the group rules, or set `CanTouch = false` where you don't need touch events.
- **Network ownership:** unanchored parts near a player are often simulated by that player's device. That means a cheater can move them. For anything that matters (balls in a sports game, NPCs, loot), call `SetNetworkOwner(nil)` on the server, or check results on the server.
- **`SetNetworkOwner` errors on anchored parts** or parts welded to anchored parts. Only call it on free-moving assemblies.
- **The player's own character is always simulated by their device.** Server-side speed and teleport checks are your defense. See [[Common Exploits and Fixes]].
- **Anchored + moving:** changing `CFrame` of an anchored part teleports it; it doesn't push or carry things. Use constraints on unanchored parts for real physics movement.
- **Raycasts:** use `workspace:Raycast(origin, direction, RaycastParams)`. The old `FindPartOnRay` family is deprecated. `RaycastParams.CollisionGroup` makes a ray respect a group's rules.

## Related
- [[Common Exploits and Fixes]]
- [[PathfindingService]]
- [[Players Service]]
- [[Never Trust the Client]]
