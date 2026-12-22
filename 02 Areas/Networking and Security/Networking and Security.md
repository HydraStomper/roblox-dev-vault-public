---
type: area
tags: [area, security, networking]
status: active
---

# Networking and Security

## Golden rule
The client is controlled by the player. Anything the client sends can be forged, repeated, or sent at any time.

## Standards
- **Server is authoritative** for currency, inventory, damage, cooldowns, purchases and anything that affects other players.
- **Client owns feel only** (animation, sound, camera, UI). It plays feedback immediately and the server confirms ([[Game Feel]], [[Script Architecture]]).
- **Every server-side remote listener goes through `RemoteGuard`** ([[Script Module Library]]): argument type checks, range checks, NaN checks, per-player rate limit, pcall around the handler. Invalid calls are dropped silently.
- **Clients send requests, not results.** "Buy sword_01", never "give me 100 coins". "Swing toward this direction", never "I hit enemy X for 50".
- **All remotes are created by the server from one list** with `Remotes.Init` (the Remotes module below).
- **Prefer `RemoteEvent`.** `RemoteFunction` only client -> server and always expect it may never return. **Never `InvokeClient`** (a client can hang the server thread).
- **Secrets and sensitive logic stay out of ReplicatedStorage.** Server modules live in ServerScriptService/ServerStorage. Anything in ReplicatedStorage or StarterGui can be read by exploiters.
- **Send less.** Deltas not full state, batch updates, no per-frame remotes. Visual-only effects can be one remote with the effect name and position.
- **Own the NPCs.** Network ownership of NPCs and server-driven physics to the server (`SetNetworkOwner(nil)`). Players own their own character.
- **Validate the world, not just the arguments.** "Is the player alive, near the shop, holding the tool, off cooldown, not already doing this?"
- **Log suspicious behavior** with `warn` and player id; kick on repeated clear violations, not on a single glitch.

## Validation checklist for every remote
1. Is the argument count and each type right? (`RemoteGuard.IsNumber/IsString/IsVector3/IsInstance`)
2. Are numbers finite and in range? Strings short? Instances the class and location you expect?
3. Is the player allowed to do this right now? (alive, in range, has the item, has the money)
4. Is it rate limited? (`minInterval` plus a per-ability cooldown)
5. Does the server recompute the result instead of trusting the client's?
6. Does a failure leave state unchanged (no half-done purchases)?

## Typical exploits and the fix
| Exploit | Fix |
|---|---|
| Fire a remote 1000 times | `RemoteGuard` rate limit |
| Send wrong types / NaN / huge numbers | Type and range checks |
| "Give me currency/items" remotes | No such remotes; the server grants on its own events |
| Fake hit claims | Server raycast from a validated origin ([[Tools and Abilities]]) |
| Speed / fly / teleport | `MovementCheck` flag, then correct position or kick (the Movement Check module below) |
| Buy without paying | Grant only inside `MarketplaceService.ProcessReceipt` ([[Monetization]]) |
| Read server secrets | They are not in ReplicatedStorage |
| Edit client UI to show fake state | Harmless if the server owns the truth |
| Spam chat/ui requests | Rate limit + length limits |

## Server-side movement sanity (the Movement Check module below)
Run every 0.5 to 1 s per player with `MovementCheck.Check`. When it flags, first teleport the player back to their last good position; kick only on repeated flags. Call `Reset` after any legitimate teleport (respawn, portal, ability dash) and pass the current max speed when boosts are active, or players get false flags.

Putting a player back (tested in Medieval Last Stand, 2026-11-19): the client owns its character physics, so a plain server `root.CFrame = lastGood` can be ignored by the client and the two disagree. Take ownership for a moment: `root:SetNetworkOwner(nil)`, set the CFrame, then `SetNetworkOwner(player)` after about 0.4 s. Only count a spot as "last good" when it was reached at a fair speed (never during strikes, never the first sample after a put-back), and also put back at once on one far-too-fast sample (over about 3x sprint) so short bursts between checks do not leak.

## Remotes Module
Source `06 Attachments/scripts/scripting/Remotes.luau`, tested with a detached folder: Init creates the named RemoteEvents under the given parent, Get returns one by name, a missing remote errors.
```lua
--!strict
-- Remotes: the server creates every RemoteEvent once at startup; the client fetches them by name.
-- One list of names = one place to see the whole client/server surface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}
local cached: Instance? = nil

-- SERVER, call once in Main before anything else. Returns the Remotes folder.
function Remotes.Init(names: { string }, parent: Instance?): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in names do
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	folder.Parent = parent or ReplicatedStorage
	cached = folder
	return folder
end

-- SERVER or CLIENT. Client waits (max 10 s) for the folder, then the remote.
function Remotes.Get(name: string, parent: Instance?): RemoteEvent
	local folder = cached or (parent or ReplicatedStorage):WaitForChild("Remotes", 10)
	assert(folder, "Remotes folder missing; did the server call Remotes.Init?")
	cached = folder
	local r = folder:WaitForChild(name, 10)
	assert(r and r:IsA("RemoteEvent"), "Remote missing: " .. name)
	return r :: RemoteEvent
end

return Remotes
```

## Movement Check
Source `06 Attachments/scripts/scripting/MovementCheck.luau`, tested: first sample never flags, normal speed ok, three consecutive speeding samples flag, Reset clears it, vertical movement ignored, raised limit respected.
```lua
--!strict
-- MovementCheck (SERVER): flags players moving faster than possible. Call Check on a slow timer (every 0.5 to 1 s).
-- It only FLAGS. Decide the punishment yourself: teleport back first, kick on repeated flags, always log.
local MovementCheck = {}
MovementCheck.__index = MovementCheck

export type Config = { maxSpeed: number, tolerance: number?, strikesToFlag: number? }

function MovementCheck.new(cfg: Config)
	return setmetatable({
		_max = cfg.maxSpeed, _tol = cfg.tolerance or 1.6, _need = cfg.strikesToFlag or 3,
		_last = {} :: { [any]: { pos: Vector3, t: number } }, _strikes = {} :: { [any]: number },
	}, MovementCheck)
end

-- Horizontal speed since the last call. Returns true when the player is flagged as suspicious.
-- Pass the current WalkSpeed-based max as `maxSpeedNow` if your game changes speed (sprint, boosts, vehicles).
function MovementCheck.Check(self: any, key: any, pos: Vector3, t: number, maxSpeedNow: number?): boolean
	local last = self._last[key]
	self._last[key] = { pos = pos, t = t }
	if not last or t <= last.t then return false end
	local flat = Vector3.new(pos.X - last.pos.X, 0, pos.Z - last.pos.Z).Magnitude
	local speed = flat / (t - last.t)
	local limit = (maxSpeedNow or self._max) * self._tol
	if speed > limit then
		self._strikes[key] = (self._strikes[key] or 0) + 1
	else
		self._strikes[key] = 0
	end
	return (self._strikes[key] or 0) >= self._need
end

-- Call after a legitimate teleport (respawn, portal) so it is not counted as speeding.
function MovementCheck.Reset(self: any, key: any)
	self._last[key] = nil
	self._strikes[key] = nil
end

return MovementCheck
```

Not tested: the modules against real players over a network. Test with a Studio server + 2 clients on the first real game.

Related: [[Scripting]], [[Data and Saving]], [[Monetization]], [[Script Module Library]]
