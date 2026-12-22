--!strict
-- Analytics (SERVER): thin wrapper over AnalyticsService:LogCustomEvent.
-- Whitelist of event names (max 100 per game), batches repeats into one call, never errors the game.
-- Events only record in a published game on the server (not in Studio, not from the client).
local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}
Analytics.__index = Analytics

-- events: list of allowed event names. service: override for tests.
function Analytics.new(events: { string }, service: any?)
	local allowed = {}
	for _, e in events do allowed[e] = true end
	return setmetatable({ _allowed = allowed, _svc = service or AnalyticsService, _pending = {} :: { [any]: { [string]: number } } }, Analytics)
end

-- Count an event (value defaults to 1). Batched until Flush.
function Analytics.Log(self: any, player: Player, event: string, value: number?)
	if not self._allowed[event] then warn("[Analytics] event not in whitelist: " .. event) return end
	local p = self._pending[player]
	if not p then p = {} self._pending[player] = p end
	p[event] = (p[event] or 0) + (value or 1)
end

function Analytics.FlushPlayer(self: any, player: Player)
	local p = self._pending[player]
	self._pending[player] = nil
	if not p then return end
	for event, total in p do
		pcall(function() self._svc:LogCustomEvent(player, event, total) end)
	end
end

function Analytics.Flush(self: any)
	for player in table.clone(self._pending) do self:FlushPlayer(player) end
end

-- Flush every `interval` seconds (default 30). Also call FlushPlayer on PlayerRemoving and Flush in BindToClose.
function Analytics.StartAutoFlush(self: any, interval: number?)
	task.spawn(function()
		while true do
			task.wait(interval or 30)
			self:Flush()
		end
	end)
end

return Analytics
