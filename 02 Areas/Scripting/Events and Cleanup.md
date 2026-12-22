---
type: note
tags: [scripting, events, cleanup]
status: active
---

# Events and Cleanup

Leaks are the most common long-session bug. Rule: **whatever a system creates, its Maid destroys.**

## Patterns
- **Per-player system:** create a Maid when the player joins, give it every connection and instance, `maid:Clean()` on `PlayerRemoving`.
- **Per-object system (enemy, tool, popup):** the class owns a Maid, `Destroy()` calls `maid:Clean()`.
- **Custom events:** use `Signal` for module-to-module events (`Health.Died`, `Inventory.Changed`). Never poll a value in a loop to detect change.
- **One-shot waits:** `signal:Once(fn)` or `signal:Wait()`. `Once` disconnects itself.
- **Per-frame work:** one `RunService.Heartbeat` (or `RenderStepped` for camera/visuals on the client) connection per system, given to the Maid. Never one connection per object.
- **Timers:** `task.delay` for one-offs, store the thread and `task.cancel` it in the Maid (Maid cancels threads).

```lua
local Maid = require(Shared.Maid)
local Signal = require(Shared.Signal)

local Enemy = {}
Enemy.__index = Enemy
function Enemy.new(model: Model)
	local self = setmetatable({ model = model, maid = Maid.new(), Died = Signal.new() }, Enemy)
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	self.maid:Give(hum.Died:Connect(function() self.Died:Fire() self:Destroy() end))
	self.maid:Give(self.Died)       -- Signal has Destroy
	return self
end
function Enemy.Destroy(self) self.maid:Clean() end
```
(Maid and Signal behavior tested; this Enemy sketch itself not run.)

## Server shutdown
`game:BindToClose(function() ... end)` to save data and clean up. It has about 30 seconds, so do the saves in parallel ([[Data and Saving]]).

Related: [[Scripting]], [[Script Module Library]], [[Scripting Pitfalls]]
