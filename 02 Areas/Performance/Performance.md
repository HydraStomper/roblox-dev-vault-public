---
type: area
tags: [area, performance]
status: active
---

# Performance

**Target: a low-end phone at a stable 30+ FPS** (owner decision, kids often have older phones). Better devices get the same game, just smoother. Test on the weakest device you can, not the Studio PC.

## Targets and budgets
| Item | Budget |
|---|---|
| Frame rate | 30+ FPS on the baseline phone (Roblox's default target is 60) |
| Draw calls | Under about 1,000 on the baseline device (Roblox docs example) |
| Triangles on screen | Under about 1,000,000 on the baseline device (Roblox docs example) |
| Frame time | Scripts under about 5 ms per frame; a 60 FPS frame is 16.7 ms |
| Join time | Short; players leave if the world is slow to appear |
| Memory | Low enough for older phones; streaming enabled for big maps |
Per-model polygon and part budgets: [[Budgets and Scale]].

## Rules
- **Pick a baseline device first** and check Render/Summary stats and the Developer Console (F9) on it all through development.
- **Instance streaming on** for most maps, especially large ones (better join time, memory and FPS).
- **Transparency is 0 or 1.** Avoid partial transparency and stacked transparent layers (overdraw).
- **Reuse meshes and textures;** prefer built-in materials over custom textures; one asset, one ID (packages).
- **Light the cheap way:** few shadow-casting lights, emissive parts instead of many PointLights ([[VFX and Lighting]]).
- **Particles:** short lifetimes, small counts, cap simultaneous bursts (`VFXKit` default 24).
- **Scripts are event driven.** No per-frame polling. One Heartbeat per system. Heavy work is sliced (`TimeSlice`, 5 ms per frame). Disconnect everything you stop using ([[Events and Cleanup]]).
- **Pool repeated objects** (damage numbers, projectiles, popups) with `Pool` instead of create/destroy.
- **Keep server-only content out of ReplicatedStorage** (clients download it all). Use ServerStorage.
- **Physics:** anchor everything that does not move; simple CollisionFidelity (Box/Hull) on decoration; NPCs capped per zone ([[NPCs and Spawners]]).
- **UI:** avoid hundreds of animated objects; pool list items; use `ScrollingFrame` virtualization for long lists ([[UI Layout Rules]]).
- **Leaks:** memory should not grow over a long session. Use Maids.
- **Network:** send deltas, batch, no per-frame remotes ([[Networking and Security]]).

## Tools
- Developer Console (F9): memory, network, scripts. MicroProfiler (Ctrl+F6) for frame breakdown. Studio render stats for draw calls and triangles. Studio device emulator for aspect ratio and controls (not for memory).
- After launch: the Performance dashboard in Creator Hub, and fix the biggest crash/memory problem first ([[Publishing and Analytics]]).

## Modules
Source `06 Attachments/scripts/scripting/`: `Pool.luau`, `TimeSlice.luau`.

**Tested:** Pool creates only what it needs, reuses released instances, resets them, destroys extras beyond the idle cap. TimeSlice processed 60 items in order, yielding across multiple frames at a 4 ms budget. Neither was tested for real FPS impact on a phone.

```lua
--!strict
-- Pool: reuse instances (damage numbers, projectiles, popups, particles carriers) instead of creating/destroying every time.
local Pool = {}
Pool.__index = Pool

function Pool.new(create: () -> Instance, reset: ((Instance) -> ())?, maxIdle: number?)
	return setmetatable({ _create = create, _reset = reset, _idle = {} :: { Instance }, _max = maxIdle or 32, _made = 0 }, Pool)
end

function Pool.Get(self: any): Instance
	local n = #self._idle
	if n > 0 then
		local inst = self._idle[n]
		self._idle[n] = nil
		return inst
	end
	self._made += 1
	return self._create()
end

function Pool.Release(self: any, inst: Instance)
	if self._reset then self._reset(inst) end
	if #self._idle >= self._max then inst:Destroy() return end
	table.insert(self._idle, inst)
end

function Pool.Made(self: any): number return self._made end
function Pool.Idle(self: any): number return #self._idle end

function Pool.Destroy(self: any)
	for _, inst in self._idle do inst:Destroy() end
	table.clear(self._idle)
end

return Pool
```
```lua
--!strict
-- TimeSlice: process a big list without a frame hitch. Works until the per-frame budget is used, then waits a frame.
-- Example: build 5000 parts, update 2000 labels, scan a big folder. Run inside task.spawn if the caller must not yield.
local TimeSlice = {}

function TimeSlice.Run<T>(items: { T }, fn: (item: T, index: number) -> (), budgetSeconds: number?)
	local budget = budgetSeconds or 0.005 -- 5 ms per frame (a 60 FPS frame is 16.7 ms)
	local frameStart = os.clock()
	for i, item in items do
		fn(item, i)
		if os.clock() - frameStart >= budget then
			task.wait()
			frameStart = os.clock()
		end
	end
end

return TimeSlice
```

Facts in the Rules and Targets sections come from the Roblox performance documentation (draw call and triangle figures are the docs' example baseline, not hard limits).

Related: [[Game Quality Checklist]], [[Models and Building]], [[VFX and Lighting]], [[Audio]]
