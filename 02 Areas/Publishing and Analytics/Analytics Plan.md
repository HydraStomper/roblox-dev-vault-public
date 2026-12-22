---
type: note
tags: [analytics, code, library]
status: active
---

# Analytics Plan

## API facts (Roblox docs)
`AnalyticsService:LogCustomEvent(player, eventName, value)`. Server only, published games only (not Studio, not client). Up to 100 custom events per game, so use few event names and vary with custom fields instead of one event per variation. Batch repeated values into one call to avoid rate limits. Dashboard data can take up to 24 hours to appear (Explore page in Creator Hub).

## What to track (core events, tune per game)
| Event | When | Why |
|---|---|---|
| TutorialStep1..N | each onboarding step done | find where new players quit |
| TutorialDone | tutorial finished | funnel |
| FirstReward / FirstUpgrade | the first of each | time-to-fun |
| LoopCycle | each full core loop (collect+spend) | engagement depth |
| UpgradeBought | upgrade purchased | economy pacing ([[Economy and Balancing]]) |
| AreaUnlocked | new area opened | progression |
| QuestDone / DailyClaimed | quest or daily reward | retention features ([[Retention Systems]]) |
| ShopOpened / PurchaseDone | shop and purchase | monetization funnel ([[Monetization]]) |
| Rebirth (or equivalent) | reset moment | long loop |
Pass the amount or step as the `value`, and the product/area name as a custom field where your dashboard supports it.

## KPIs
- **D1 and D7 retention:** share of new players who return the next day / a week later. The main health metric.
- **Session length and sessions per day.**
- **First-session funnel:** what share reaches each tutorial step, first reward, first upgrade.
- **Concurrent players** and time-to-join.
- **Shop conversion:** share of players who open the shop and who buy; revenue per user.
- **Crash and memory rates** ([[Performance]]).
There is no universal target; compare each update to your own previous numbers and fix the biggest drop-off first.

## Process
1. Define events with the systems ([[Game Creation Process]]) and whitelist them in the Analytics module.
2. Log from server services only, at the moment of truth (after the server confirmed the action).
3. Flush on a timer, on `PlayerRemoving`, and in `BindToClose`.
4. Review weekly; write findings in the project note; make one change at a time.

## Module (tested with a fake service)
Source `06 Attachments/scripts/scripting/Analytics.luau`. Whitelist enforced (unknown events ignored with a warning), repeated events summed into one call (Sold x2 + Sold(5) logged as Sold=7), flush sends once and then nothing pending. Not tested against the real AnalyticsService (needs a published game). Always call `FlushPlayer` on PlayerRemoving so the pending table does not leak.

```lua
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
```

Related: [[Publishing and Analytics]], [[Launch Checklist]], [[Script Module Library]]
