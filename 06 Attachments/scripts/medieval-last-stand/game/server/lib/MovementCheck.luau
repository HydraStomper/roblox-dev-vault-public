--!strict
-- MovementCheck (SERVER): flags players moving faster than possible. Call Check on a slow timer (every 0.5 to 1 s).
-- It only FLAGS. Decide the punishment yourself: teleport back first, kick on repeated flags, always log.
-- (Copied from the vault: 06 Attachments/scripts/scripting/MovementCheck.luau.)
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
