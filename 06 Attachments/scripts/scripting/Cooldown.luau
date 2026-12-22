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
