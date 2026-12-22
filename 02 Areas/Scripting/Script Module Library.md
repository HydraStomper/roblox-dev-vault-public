---
type: note
tags: [scripting, code, library]
status: active
---

# Script Module Library

Copy these into `ReplicatedStorage/Shared` (Signal, Maid, Cooldown) or `ServerScriptService/Lib` (the rest). Source files are in `06 Attachments/scripts/scripting/`.

**Test status:** Signal, Maid, Cooldown, RemoteGuard, AbilityService, HitCheck and Spawner were loaded as ModuleScripts in Studio and run against test cases; all results matched (listed per module). PathMover compiled but was not run (it needs an NPC in a real world). `--!strict` type errors are not checked by the runtime, so run Studio's script analysis when you paste them in.

## Signal
Custom events between modules: `local died = Signal.new()`, `died:Connect(fn)`, `died:Fire(arg)`. Tested: Connect, Once, Fire with args, Disconnect, Wait.
```lua
--!strict
-- Signal: lightweight custom event. Handlers run in their own thread (task.spawn).
export type Connection = { Connected: boolean, Disconnect: (self: Connection) -> () }
type Handler = (...any) -> ()
type Node = { fn: Handler, connected: boolean, signal: any }

local Signal = {}
Signal.__index = Signal

local ConnMethods = {}
ConnMethods.__index = ConnMethods
function ConnMethods.Disconnect(self: any)
	if not self.Connected then return end
	self.Connected = false
	local list = self._signal._handlers
	local i = table.find(list, self)
	if i then table.remove(list, i) end
end

function Signal.new()
	return setmetatable({ _handlers = {} :: { any }, _destroyed = false }, Signal)
end

function Signal.Connect(self: any, fn: Handler): Connection
	local conn = setmetatable({ Connected = true, _fn = fn, _signal = self }, ConnMethods)
	table.insert(self._handlers, conn)
	return conn :: any
end

function Signal.Once(self: any, fn: Handler): Connection
	local conn: any
	conn = self:Connect(function(...)
		conn:Disconnect()
		fn(...)
	end)
	return conn
end

function Signal.Fire(self: any, ...: any)
	for _, conn in table.clone(self._handlers) do
		if conn.Connected then task.spawn(conn._fn, ...) end
	end
end

function Signal.Wait(self: any): ...any
	local co = coroutine.running()
	self:Once(function(...) task.spawn(co, ...) end)
	return coroutine.yield()
end

function Signal.Destroy(self: any)
	for _, conn in table.clone(self._handlers) do conn:Disconnect() end
	self._destroyed = true
end

return Signal
```

## Maid
Own everything a system creates: `maid:Give(conn)` then `maid:Clean()` when the system ends. Tested: functions run in reverse order, Instances destroyed, connections disconnected.
```lua
--!strict
-- Maid: collects things to clean up later (connections, instances, functions, objects with Destroy/Disconnect).
local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _tasks = {} :: { any } }, Maid)
end

function Maid.Give(self: any, item: any): any
	table.insert(self._tasks, item)
	return item
end

local function clean(item: any)
	local t = typeof(item)
	if t == "function" then
		item()
	elseif t == "RBXScriptConnection" then
		item:Disconnect()
	elseif t == "Instance" then
		item:Destroy()
	elseif t == "thread" then
		pcall(task.cancel, item)
	elseif t == "table" then
		if type(item.Destroy) == "function" then item:Destroy()
		elseif type(item.Disconnect) == "function" then item:Disconnect() end
	end
end

function Maid.Clean(self: any)
	local tasks = self._tasks
	self._tasks = {}
	for i = #tasks, 1, -1 do -- reverse order: last given is cleaned first
		clean(tasks[i])
	end
end

Maid.Destroy = Maid.Clean
return Maid
```

## Cooldown
Per-player action limits. Key by Player or `player.UserId`. Tested: true, false while cooling, true after the duration.
```lua
--!strict
-- Cooldown: per-key cooldown tracker. Key is usually a Player or "Player_Ability" string.
local Cooldown = {}
Cooldown.__index = Cooldown

function Cooldown.new(duration: number)
	return setmetatable({ _duration = duration, _last = {} :: { [any]: number } }, Cooldown)
end

-- true if the action is allowed now (and starts the cooldown), false if still cooling down
function Cooldown.Try(self: any, key: any): boolean
	local now = os.clock()
	local last = self._last[key]
	if last and now - last < self._duration then return false end
	self._last[key] = now
	return true
end

function Cooldown.Remaining(self: any, key: any): number
	local last = self._last[key]
	if not last then return 0 end
	return math.max(0, self._duration - (os.clock() - last))
end

function Cooldown.Clear(self: any, key: any) self._last[key] = nil end
return Cooldown
```

## RemoteGuard
The ONLY way to listen to a RemoteEvent on the server. Tested with a fake remote: first call passes, a call inside minInterval is dropped, out-of-range, NaN and wrong-type arguments are dropped.
```lua
--!strict
-- RemoteGuard (SERVER): every RemoteEvent handler goes through this. Validates argument types,
-- rate limits per player, runs the handler in pcall, and ignores bad input silently.
-- Never trust the client: it may send anything, any number of times.
local Players = game:GetService("Players")

local RemoteGuard = {}

-- Argument checkers. Use inside `validate`.
function RemoteGuard.IsNumber(v: any, min: number?, max: number?): boolean
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return false end
	if min and v < min then return false end
	if max and v > max then return false end
	return true
end
function RemoteGuard.IsString(v: any, maxLen: number?): boolean
	return type(v) == "string" and (maxLen == nil or #v <= maxLen)
end
function RemoteGuard.IsVector3(v: any): boolean
	return typeof(v) == "Vector3" and RemoteGuard.IsNumber(v.X) and RemoteGuard.IsNumber(v.Y) and RemoteGuard.IsNumber(v.Z)
end
function RemoteGuard.IsInstance(v: any, className: string?): boolean
	return typeof(v) == "Instance" and (className == nil or v:IsA(className))
end

export type Options = {
	minInterval: number?,                         -- seconds between calls per player (default 0.1)
	validate: ((player: Player, ...any) -> boolean)?, -- return false to drop the call
	handler: (player: Player, ...any) -> (),
}

function RemoteGuard.Bind(remote: any, opts: Options): RBXScriptConnection
	local minInterval = opts.minInterval or 0.1
	local last: { [Player]: number } = {}
	local removing = Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
	local conn = remote.OnServerEvent:Connect(function(player: Player, ...: any)
		local now = os.clock()
		if last[player] and now - last[player] < minInterval then return end -- rate limited
		last[player] = now
		if opts.validate then
			local ok, valid = pcall(opts.validate, player, ...)
			if not ok or valid ~= true then return end
		end
		local ok, err = pcall(opts.handler, player, ...)
		if not ok then warn("[RemoteGuard] handler error:", err) end
	end)
	return conn
end

return RemoteGuard
```

## AbilityService
Server-side abilities with cooldown and validation. Pair it with a RemoteGuard-bound remote. Tested: failed validation does not start the cooldown, second use inside the cooldown is refused, unknown ability refused, execute ran once.
```lua
--!strict
-- AbilityService (SERVER): register abilities once, call Use() from a guarded remote.
-- The server owns cooldowns and results. The client only asks.
local Cooldown = require(script.Parent.Cooldown)

export type Ability = {
	cooldown: number,
	validate: ((player: Player, payload: any) -> boolean)?,
	execute: (player: Player, payload: any) -> (),
}

local AbilityService = {}
local abilities: { [string]: Ability } = {}
local cooldowns: { [string]: any } = {}

function AbilityService.Register(name: string, ability: Ability)
	abilities[name] = ability
	cooldowns[name] = Cooldown.new(ability.cooldown)
end

-- returns true if the ability ran
function AbilityService.Use(player: Player, name: string, payload: any): boolean
	local ability = abilities[name]
	if not ability then return false end
	if ability.validate and not ability.validate(player, payload) then return false end
	if not cooldowns[name]:Try(player) then return false end
	local ok, err = pcall(ability.execute, player, payload)
	if not ok then warn("[AbilityService] " .. name .. " failed:", err) end
	return ok
end

function AbilityService.Remaining(player: Player, name: string): number
	local cd = cooldowns[name]
	return cd and cd:Remaining(player) or 0
end

return AbilityService
```

## HitCheck
Server-side hit detection: verify the client's claimed origin, raycast on the server. Tested: ValidateOrigin accepts near, rejects far and missing character, Cast returns nil for a zero direction. Cast and GetHumanoid against real geometry not run.
```lua
--!strict
-- HitCheck (SERVER): server-side hit detection helpers. Client sends origin/direction, server verifies.
local HitCheck = {}

-- Client-claimed origin must be near the player's real position (blocks teleporting shots).
function HitCheck.ValidateOrigin(player: Player, origin: Vector3, maxDistance: number): boolean
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return false end
	return (root.Position - origin).Magnitude <= maxDistance
end

-- Raycast from the server. Returns RaycastResult or nil. Direction is normalized and scaled to range.
function HitCheck.Cast(origin: Vector3, direction: Vector3, range: number, ignore: { Instance }?): RaycastResult?
	if direction.Magnitude < 1e-3 then return nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore or {}
	return workspace:Raycast(origin, direction.Unit * range, params)
end

-- Walk up from a hit part to a Model that has a Humanoid.
function HitCheck.GetHumanoid(part: Instance?): Humanoid?
	local model = part and part:FindFirstAncestorOfClass("Model")
	return model and model:FindFirstChildOfClass("Humanoid") or nil
end

return HitCheck
```

## Spawner
Keep N enemies/pickups alive, or run a wave to completion. Tested: fills to maxAlive, never exceeds it, spawns a replacement when one is destroyed. RunWave not run.
```lua
--!strict
-- Spawner: keeps up to maxAlive spawned things alive, spawning one every `interval` seconds.
-- spawnFn returns the new Instance (already parented). Dead = Instance destroyed or removed from the DataModel.
local Spawner = {}
Spawner.__index = Spawner

export type Config = { maxAlive: number, interval: number, spawnFn: () -> Instance? }

function Spawner.new(cfg: Config)
	return setmetatable({ _cfg = cfg, _alive = {} :: { [Instance]: boolean }, _count = 0, _running = false, _thread = nil :: thread? }, Spawner)
end

function Spawner.Alive(self: any): number return self._count end

function Spawner._track(self: any, inst: Instance)
	self._alive[inst] = true
	self._count += 1
	local done = false
	local function dead()
		if done then return end
		done = true
		self._alive[inst] = nil
		self._count -= 1
	end
	inst.Destroying:Once(dead)
end

function Spawner.Start(self: any)
	if self._running then return end
	self._running = true
	self._thread = task.spawn(function()
		while self._running do
			if self._count < self._cfg.maxAlive then
				local inst = self._cfg.spawnFn()
				if inst then self:_track(inst) end
			end
			task.wait(self._cfg.interval)
		end
	end)
end

function Spawner.Stop(self: any)
	self._running = false
	if self._thread then pcall(task.cancel, self._thread); self._thread = nil end
end

-- Wave helper: run `count` spawns, wait until all are dead, return. Use inside a task.
function Spawner.RunWave(cfg: Config, count: number)
	local sp = Spawner.new({ maxAlive = count, interval = 0, spawnFn = cfg.spawnFn })
	for _ = 1, count do
		local inst = cfg.spawnFn()
		if inst then sp:_track(inst) end
	end
	while sp._count > 0 do task.wait(0.25) end
end

return Spawner
```

## PathMover
Move an NPC to a position with PathfindingService and a straight-walk fallback. Compiles. NOT run: test it on a real NPC before relying on it.
```lua
--!strict
-- PathMover (SERVER): move an NPC Humanoid to a target using PathfindingService, re-pathing if blocked.
-- Falls back to a direct MoveTo when no path is found. Set NPC root network owner to server for smooth motion.
local PathfindingService = game:GetService("PathfindingService")

local PathMover = {}

export type Options = { agentRadius: number?, agentHeight: number?, agentCanJump: boolean?, timeout: number? }

-- Returns true when the humanoid reached the target (within 4 studs) before the timeout.
function PathMover.MoveTo(humanoid: Humanoid, target: Vector3, opts: Options?): boolean
	local o = opts or {}
	local root = humanoid.RootPart
	if not root then return false end
	local path = PathfindingService:CreatePath({
		AgentRadius = o.agentRadius or 2,
		AgentHeight = o.agentHeight or 5,
		AgentCanJump = o.agentCanJump ~= false,
	})
	local ok = pcall(function() path:ComputeAsync(root.Position, target) end)
	local deadline = os.clock() + (o.timeout or 15)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		humanoid:MoveTo(target) -- fallback: walk straight
		repeat task.wait(0.2) until (root.Position - target).Magnitude < 4 or os.clock() > deadline
		return (root.Position - target).Magnitude < 4
	end
	for _, wp in path:GetWaypoints() do
		if wp.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
		humanoid:MoveTo(wp.Position)
		local reached = false
		local c = humanoid.MoveToFinished:Once(function(r) reached = r end)
		local t0 = os.clock()
		while not reached and os.clock() - t0 < 2 and os.clock() < deadline do task.wait(0.1) end
		c:Disconnect()
		if not reached then return PathMover.MoveTo(humanoid, target, { timeout = math.max(0, deadline - os.clock()), agentRadius = o.agentRadius, agentHeight = o.agentHeight }) end
	end
	return (root.Position - target).Magnitude < 4
end

return PathMover
```

Related: [[Scripting]], [[Script Architecture]], [[Events and Cleanup]], [[Tools and Abilities]], [[NPCs and Spawners]]
