--!strict
-- RemoteGuard (SERVER): every RemoteEvent handler goes through this. Validates argument types,
-- rate limits per player, runs the handler in pcall, and ignores bad input silently.
-- Never trust the client: it may send anything, any number of times.
local Players = game:GetService("Players")

local RemoteGuard = {}
-- The last thing each player did (the remote's name and when), for AnalyticsServer's Session End. Automatic remotes are not actions.
RemoteGuard.Last = {} :: { [Player]: { name: string, at: number } }
local NOT_ACTIONS = { RequestTufts = true, Rammed = true, Track = true, LiftMove = true }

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
	minInterval: number?,                         -- seconds between calls per player (default 0.1). 0 = no limit here: the handler counts its own
	validate: ((player: Player, ...any) -> boolean)?, -- return false to drop the call
	handler: (player: Player, ...any) -> (),
}

function RemoteGuard.Bind(remote: any, opts: Options): RBXScriptConnection
	local minInterval = opts.minInterval or 0.1
	local last: { [Player]: number } = {}
	local removing = Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
	local conn = remote.OnServerEvent:Connect(function(player: Player, ...: any)
		local now = os.clock()
		if minInterval > 0 then
			if last[player] and now - last[player] < minInterval then return end -- rate limited
			last[player] = now
		end
		if opts.validate then
			local ok, valid = pcall(opts.validate, player, ...)
			if not ok or valid ~= true then return end
		end
		if not NOT_ACTIONS[remote.Name] then RemoteGuard.Last[player] = { name = remote.Name, at = now } end
		local ok, err = pcall(opts.handler, player, ...)
		if not ok then warn("[RemoteGuard] handler error:", err) end
	end)
	return conn
end

return RemoteGuard
