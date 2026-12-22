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
