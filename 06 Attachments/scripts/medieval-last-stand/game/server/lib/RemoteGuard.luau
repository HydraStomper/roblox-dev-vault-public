--!strict
-- RemoteGuard (SERVER): every RemoteEvent handler goes through this. Checks argument types, limits how often
-- each player may call, runs the handler in pcall, and drops bad input silently.
-- The limit is a token bucket (a short burst is fine, a flood is not): a plain "minimum gap" dropped real
-- inputs that arrive together, such as a key press and its release.
local Players = game:GetService("Players")

local RemoteGuard = {}

function RemoteGuard.IsNumber(v: any, min: number?, max: number?): boolean
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return false end
	if min and v < min then return false end
	if max and v > max then return false end
	return true
end
function RemoteGuard.IsString(v: any, maxLen: number?): boolean
	return type(v) == "string" and (maxLen == nil or #v <= maxLen)
end
function RemoteGuard.IsBoolean(v: any): boolean
	return type(v) == "boolean"
end
function RemoteGuard.IsVector3(v: any): boolean
	return typeof(v) == "Vector3" and RemoteGuard.IsNumber(v.X) and RemoteGuard.IsNumber(v.Y) and RemoteGuard.IsNumber(v.Z)
end

export type Options = {
	perSecond: number?, -- calls refilled per second (default 10)
	burst: number?, -- calls allowed at once (default 6)
	validate: ((player: Player, ...any) -> boolean)?,
	handler: (player: Player, ...any) -> (),
}

function RemoteGuard.Bind(remote: RemoteEvent, opts: Options): RBXScriptConnection
	local perSecond = opts.perSecond or 10
	local burst = opts.burst or 6
	local buckets: { [Player]: { tokens: number, t: number } } = {}
	Players.PlayerRemoving:Connect(function(p) buckets[p] = nil end)
	return remote.OnServerEvent:Connect(function(player: Player, ...: any)
		local now = os.clock()
		local b = buckets[player]
		if not b then
			b = { tokens = burst, t = now }
			buckets[player] = b
		end
		b.tokens = math.min(burst, b.tokens + (now - b.t) * perSecond)
		b.t = now
		if b.tokens < 1 then return end -- flooding
		b.tokens -= 1
		if opts.validate then
			local ok, valid = pcall(opts.validate, player, ...)
			if not ok or valid ~= true then return end
		end
		local ok, err = pcall(opts.handler, player, ...)
		if not ok then warn("[RemoteGuard] handler error:", err) end
	end)
end

return RemoteGuard
