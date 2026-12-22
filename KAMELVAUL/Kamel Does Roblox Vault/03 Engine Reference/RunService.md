---
tags: [roblox, engine-reference, runservice]
---

# RunService

Reference card for running code every frame and for checking where code is running. Used on **both** sides (some events are client only).

## What it's for
- Per-frame updates: spinning coins, custom cameras, smooth followers, timers, homing projectiles.
- Checking "am I the server? am I in Studio?" for debug features.

## Key API

| Name | Side | What it does |
|---|---|---|
| `RunService.Heartbeat` | Both | Fires every frame **after** physics. Gets `deltaTime`. The default choice for game logic. |
| `RunService.PreSimulation` | Both | Fires every frame **before** physics. For setting forces or velocities. |
| `RunService.PostSimulation` | Both | Fires after physics (same timing as Heartbeat). |
| `RunService.PreRender` | Client | Fires before each frame is drawn. For camera and visuals that must look perfectly smooth. |
| `RunService.RenderStepped` | Client | Older event with the same timing as `PreRender`. |
| `RunService:BindToRenderStep(name, priority, fn)` | Client | Runs `fn(dt)` before render at a set priority (for example after the default camera). |
| `RunService:UnbindFromRenderStep(name)` | Client | Removes that binding. |
| `RunService:IsServer()` / `IsClient()` | Both | Which side this code runs on. |
| `RunService:IsStudio()` | Both | `true` when running in Studio. Use for debug-only tools. |

## Example: smooth spinning coin (client)
`LocalScript` in `StarterPlayerScripts`. The coin is an anchored part.

```lua
local RunService = game:GetService("RunService")

local coin = workspace:WaitForChild("Coin") :: BasePart
local DEGREES_PER_SECOND = 120

local connection = RunService.Heartbeat:Connect(function(deltaTime: number)
	-- Multiply by deltaTime so speed is the same at 30 FPS or 144 FPS
	local turn = math.rad(DEGREES_PER_SECOND * deltaTime)
	coin.CFrame *= CFrame.Angles(0, turn, 0)
end)

-- Stop it when the coin is removed
coin.Destroying:Connect(function()
	connection:Disconnect()
end)
```

Custom camera step that runs right after the default camera:

```lua
RunService:BindToRenderStep("CameraShake", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	-- offset workspace.CurrentCamera.CFrame here
end)
-- later: RunService:UnbindFromRenderStep("CameraShake")
```

## Gotchas
- **Always use deltaTime.** Frame rate changes between devices and moments. Without `deltaTime`, things move faster on fast PCs.
- **Prefer events over `while true do task.wait() end`** for per-frame work. For slow timers (every few seconds), a `task.wait(n)` loop is fine.
- **Keep per-frame code light.** No `GetDescendants`, no DataStore calls, no remotes every frame. Heavy work in Heartbeat causes lag for everyone (on the server) or low FPS (on the client).
- **Client-only events:** `PreRender`, `RenderStepped`, and `BindToRenderStep` don't work in server Scripts.
- **Disconnect when done.** A Heartbeat connection keeps running forever, even after the object it touches is gone, which causes errors and memory leaks.
- **Server visuals stutter.** Moving parts every frame on the server sends constant updates. Do smooth visuals on the client.
- **Don't trust frame timing for gameplay rules.** Cooldowns and timers that matter should use `os.clock()` or `workspace:GetServerTimeNow()` checks on the server.
- **`IsStudio()` checks** are good for debug buttons, but never use them as a security check.

## Related
- [[Events and Connections]]
- [[TweenService]]
- [[Client vs Server]]
- [[Performance and Streaming]]
- [[Game Feel and Juice]]
