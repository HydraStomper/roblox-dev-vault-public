---
tags: [roblox, engine-reference, pathfinding]
---

# PathfindingService

Reference card for making NPCs walk around walls to a target. Usually **server** (NPCs that everyone sees); can run on the client for local-only NPCs or guide arrows.

## What it's for
- Computing a walkable route from point A to point B, avoiding obstacles.
- NPC enemies that chase players, pets that follow, shopkeepers that wander, tutorial path arrows.

## Key API

| Name | What it does |
|---|---|
| `PathfindingService:CreatePath(agentParams)` | Makes a `Path` object set up for your NPC's size. Reuse it. |
| `path:ComputeAsync(startPos, endPos)` | Works out the route. Yields. Can error. |
| `path.Status` | `Enum.PathStatus.Success` if a route was found, otherwise a failure value like `NoPath`. |
| `path:GetWaypoints()` | Array of `PathWaypoint`s: `.Position`, `.Action` (`Walk`, `Jump`, `Custom`), `.Label`. |
| `path.Blocked` | Event `(waypointIndex)` when something new blocks the route ahead. |
| `path.Unblocked` | Event `(waypointIndex)` when a blocked spot clears. |
| `PathfindingModifier` (instance) | Put inside a part to label an area (for costs) or set `PassThrough` so the path ignores it. |
| `PathfindingLink` (instance) | Connects two Attachments so the path can use jumps, ladders, or teleporters. |

Common `agentParams` keys:

| Key | Meaning |
|---|---|
| `AgentRadius` | How wide the NPC is (studs). |
| `AgentHeight` | How tall the NPC is. |
| `AgentCanJump` | Can the path use jumps. |
| `AgentCanClimb` | Can the path use TrussParts. |
| `WaypointSpacing` | Distance between waypoints. |
| `Costs` | Table of material names or modifier labels to a cost. Higher = avoid. `math.huge` = never. |

## Example: NPC walks to a point
`Script` inside an NPC Model that has a `Humanoid` and `HumanoidRootPart`.

```lua
local PathfindingService = game:GetService("PathfindingService")

local npc = script.Parent :: Model
local humanoid = npc:WaitForChild("Humanoid") :: Humanoid
local root = npc:WaitForChild("HumanoidRootPart") :: BasePart

-- Server controls this NPC's physics, so it doesn't stutter
root:SetNetworkOwner(nil)

local path = PathfindingService:CreatePath({
	AgentRadius = 2,
	AgentHeight = 5,
	AgentCanJump = true,
	Costs = { Water = 20, DangerZone = math.huge },
})

local function walkTo(target: Vector3): boolean
	local ok, err = pcall(function()
		path:ComputeAsync(root.Position, target)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		warn("No path: " .. tostring(err or path.Status))
		return false
	end

	for _, waypoint in path:GetWaypoints() do
		if waypoint.Action == Enum.PathWaypointAction.Jump then
			humanoid.Jump = true
		end
		humanoid:MoveTo(waypoint.Position)
		local reached = humanoid.MoveToFinished:Wait()
		if not reached then
			return false -- stuck or timed out
		end
	end
	return true
end

walkTo(workspace:WaitForChild("Goal").Position)
```

## Gotchas
- **Wrap `ComputeAsync` in `pcall`** and always check `path.Status` before reading waypoints.
- **MoveTo gives up after about 8 seconds** if the NPC doesn't arrive. That's why you walk one waypoint at a time and wait for `MoveToFinished`.
- **Moving targets:** a path is a snapshot. To chase a player, recompute every 0.5 to 1 seconds, or when the target moved far. Never compute every frame.
- **Close and in sight?** Skip pathfinding and just `MoveTo` the target directly. It's cheaper and smoother.
- **Network owner:** if a player stands near an unanchored NPC, the engine may give that player physics control, which causes jitter. `root:SetNetworkOwner(nil)` keeps it on the server.
- **Agent size matters.** If `AgentRadius`/`AgentHeight` are too small, the NPC tries to squeeze through gaps it can't fit. Too big, and it can't find any route.
- **Listen to `Blocked`.** When a door closes or a part drops in the way, recompute if the blocked index is ahead of your current waypoint.
- **Doors and gates:** a closed door is an obstacle, so the path goes around it. Put a `PathfindingModifier` with `PassThrough = true` inside parts the NPC is allowed to go through (like a door that opens when touched).
- **Many NPCs:** stagger path computations so they don't all compute on the same frame.
- **Deprecated:** `FindPathAsync`, `ComputeRawPathAsync`, `ComputeSmoothPathAsync`, `Path:GetPointCoordinates`. Use `CreatePath` + `ComputeAsync` + `GetWaypoints`.

## Related
- [[Collision Groups and Physics]]
- [[RunService]]
- [[Playing Animations from Scripts]]
- [[Performance and Streaming]]
