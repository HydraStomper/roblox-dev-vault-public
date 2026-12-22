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
