--!strict
-- DailyService (server, Free Roam + Lobby): the forgiving daily gift. One claim per UTC day gives a small coin gift
-- (100 coins, +100 for every streak day up to 700 on day 7; sized to the 2026-11-17 garage ladder). The streak only softens: claiming the day after the last claim
-- adds one; if days were missed the streak drops by ONE (never below 1), and nothing else is lost. The client only
-- asks ("get" / "claim"); the server decides with its own clock. Saved in PlayerData as daily = { last, streak }.
-- Remote "Daily": client -> { action = "get" | "claim" }; server -> { type = "State", ... } | { type = "Claimed", ... }.
-- Admin buttons: RESET DAILY and SKIP DAY (pretend one more day went by; press twice to miss a day).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlaceConfig = require(ReplicatedStorage.Shared.PlaceConfig)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)
local AdminService = require(script.Parent.AdminService)

local DAY = 86400
local BASE, STEP, WEEK = 100, 100, 7

local DailyService = {}
local remote: RemoteEvent

local function today(): number
	return os.time() // DAY
end

local function rewardFor(streak: number): number
	return BASE + STEP * (math.clamp(streak, 1, WEEK) - 1)
end

-- the streak a claim made on day t would give
local function nextStreak(last: number, streak: number, t: number): number
	if last == 0 then return 1 end
	local gap = t - last
	if gap == 1 then return streak + 1 end
	if gap >= 2 then return math.max(1, streak - 1) end
	return streak
end

local function dailyOf(player: Player): { [string]: any }?
	local data = PlayerData.Get(player)
	if not data then return nil end
	local d = data.daily
	if type(d) ~= "table" then
		d = { last = 0, streak = 0 }
		data.daily = d
	end
	if type(d.last) ~= "number" then d.last = 0 end
	if type(d.streak) ~= "number" then d.streak = 0 end
	return d
end

local function push(player: Player)
	local d = dailyOf(player)
	if not d then return end
	local t = today()
	local can = d.last < t
	local n = if can then nextStreak(d.last, d.streak, t) else d.streak + 1
	local rewards = {}
	for i = 1, WEEK do table.insert(rewards, rewardFor(i)) end
	remote:FireClient(player, { type = "State", streak = d.streak, can = can, nextStreak = n, reward = rewardFor(n), rewards = rewards,
		secs = DAY - os.time() % DAY, tomorrow = rewardFor(if can then n + 1 else n) }) -- tomorrow: TomorrowController card
end

local function claim(player: Player)
	local d = dailyOf(player)
	if not d then return end
	local t = today()
	if d.last >= t then push(player) return end
	local softened = d.last ~= 0 and t - d.last >= 2
	local n = nextStreak(d.last, d.streak, t)
	d.last = t
	d.streak = n
	local coins = rewardFor(n)
	PlayerData.AddCoins(player, coins, "bonus")
	remote:FireClient(player, { type = "Claimed", coins = coins, streak = n, softened = softened })
	push(player)
end

-- the quests share the calendar day: tell them the day changed (admin only)
local function dayChanged(player: Player)
	if PlaceConfig.runs("QuestService") then
		local ok, Quest = pcall(require, script.Parent:FindFirstChild("QuestService") :: ModuleScript)
		if ok and Quest.dayChanged then Quest.dayChanged(player) end
	end
end

function DailyService.Init()
	remote = Remotes.Init({ "Daily" }):FindFirstChild("Daily") :: RemoteEvent
	AdminService.Register("daily_reset", "RESET DAILY", function(p)
		local d = dailyOf(p)
		if not d then return "Not loaded" end
		d.last = 0
		d.streak = 0
		local data = PlayerData.Get(p)
		if data and type(data.quests) == "table" then data.quests.day = 0 end
		push(p)
		dayChanged(p)
		return "Daily gift reset"
	end)
	AdminService.Register("daily_skip", "SKIP DAY", function(p)
		local d = dailyOf(p)
		if not d or d.last == 0 then return "Claim first, then skip" end
		d.last -= 1
		local data = PlayerData.Get(p)
		if data and type(data.quests) == "table" and type(data.quests.day) == "number" and data.quests.day > 0 then data.quests.day -= 1 end
		push(p)
		dayChanged(p)
		return "A day went by"
	end)
end

function DailyService.Start()
	RemoteGuard.Bind(remote, {
		minInterval = 0.4,
		validate = function(_, msg: any)
			return type(msg) == "table" and (msg.action == "get" or msg.action == "claim")
		end,
		handler = function(player: Player, msg: any)
			if msg.action == "claim" then claim(player) else push(player) end
		end,
	})
end

return DailyService
