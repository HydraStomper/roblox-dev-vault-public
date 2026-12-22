--!strict
-- QuestService (server; Free Roam, Sea Road Dash, Racing, Checkpoint): one MAIN goal and three small daily quests,
-- always on screen, never a gap.
--   MAIN (per mode, never resets): a counter in steps of 3, 6, 10 (then 10 again). The next step starts as soon as one is
--        claimed; extra progress carries over. Free Roam: deliveries. Bike: runs. Racing: laps. Checkpoint: right calls.
--   SMALL (renewed every UTC midnight): Free Roam draws 3 of a pool of 12 for the day (the same 3 all day for a player);
--        the other modes have their own 3.
-- Rewards grow with the best vehicle the player owns (its fare multiplier in TaxiConfig, rounded to 5) and are paid as
-- "bonus" coins (the 2x pass does not double them).
-- Progress comes only from events the server sees: each mode service's onEvent hook (player, kind, value), plus
-- TrafficService.onPassed and TrickService.onDrift. Every event also goes to BadgeService.event.
-- Remote "Quest": client -> { action = "get" } | { action = "claim", id = 0..3 }; server -> State / Claimed.
-- Saved in PlayerData as quests = { day, mm = { [mode] = { t, n } }, sm = { [mode] = { ids?, p, c } } }
-- (older saves: tier/main become the Free Roam main goal).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local TaxiConfig = require(ReplicatedStorage.Shared.TaxiConfig)
local PlaceConfig = require(ReplicatedStorage.Shared.PlaceConfig)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)
local BadgeService = require(script.Parent.BadgeService)
local StickerService = require(script.Parent.StickerService)

local DAY = 86400
-- weekly goal: every claimed quest is a star; WEEK_GOAL stars in a UTC week (Monday to Sunday) pay WEEK_REWARD (scaled) once.
-- Nothing is lost when a week is missed: the count just starts again on Monday.
local WEEK_GOAL, WEEK_REWARD = 7, 300
-- kind: the event; goal: how many (or how much, with sum); min/max: the event's value must be in range (chain, score, place)
type Def = { kind: string, text: string, goal: number, reward: number, sum: boolean?, min: number?, max: number? }
type Main = { kind: string, text: string, goals: { number }, rewards: { number }, min: number? }

local MAIN: { [string]: Main } = {
	FreeRoam = { kind = "fare", text = "MAIN: Deliver %d passengers", goals = { 3, 6, 10 }, rewards = { 60, 120, 200 } },
	Bike = { kind = "run", text = "MAIN: Finish %d bike runs", goals = { 3, 6, 10 }, rewards = { 40, 80, 140 } },
	Racing = { kind = "lap", text = "MAIN: Drive %d laps", goals = { 3, 6, 10 }, rewards = { 40, 80, 140 } },
	Checkpoint = { kind = "right", text = "MAIN: Make %d right calls", goals = { 5, 10, 20 }, rewards = { 40, 80, 140 } },
}
-- Free Roam: 3 of these a day
local POOL: { Def } = {
	{ kind = "fare", text = "Deliver 5 passengers", goal = 5, reward = 40 },
	{ kind = "fare", text = "Deliver 10 passengers", goal = 10, reward = 80 },
	{ kind = "district", text = "Drop 2 riders in town", goal = 2, reward = 35 },
	{ kind = "farecoins", sum = true, text = "Earn 400 from fares", goal = 400, reward = 40 },
	{ kind = "pass", text = "Pass 5 cars close", goal = 5, reward = 30 },
	{ kind = "pass", min = 2, text = "Chain 2 close passes", goal = 1, reward = 30 },
	{ kind = "drift", text = "Drift 3 combos", goal = 3, reward = 30 },
	{ kind = "driftcoins", sum = true, text = "Earn 40 drift coins", goal = 40, reward = 35 },
	{ kind = "refuel", text = "Fill up at the pumps", goal = 1, reward = 25 },
	{ kind = "travel", text = "Travel with the map", goal = 1, reward = 25 },
	{ kind = "rare", text = "Drive a special rider", goal = 1, reward = 60 },
	{ kind = "drive", sum = true, text = "Drive 2000 metres", goal = 2000, reward = 40 },
}
local SMALL: { [string]: { Def } } = {
	Bike = {
		{ kind = "run", min = 400, text = "Score 400 in one run", goal = 1, reward = 25 },
		{ kind = "pass", text = "Pass 8 cars close", goal = 8, reward = 25 },
		{ kind = "run", min = 1000, text = "Score 1000 in one run", goal = 1, reward = 40 },
	},
	Racing = {
		{ kind = "race", text = "Finish 2 races", goal = 2, reward = 30 },
		{ kind = "race", max = 3, text = "Finish in the top 3", goal = 1, reward = 30 },
		{ kind = "race", max = 1, text = "Win a race", goal = 1, reward = 40 },
	},
	Checkpoint = {
		{ kind = "right", text = "Make 8 right calls", goal = 8, reward = 25 },
		{ kind = "catch", text = "Catch 2 bad drivers", goal = 2, reward = 30 },
		{ kind = "shift", text = "Finish a shift", goal = 1, reward = 40 },
	},
}

local QuestService = {}
local remote: RemoteEvent
local mode = "FreeRoam"

-- the 3 Free Roam pool quests for a player on a day (seeded, so they stay the same all day)
local function draw(userId: number, day: number): { number }
	local rng = Random.new(day * 7919 + userId)
	local ids = {}
	for i = 1, #POOL do ids[i] = i end
	for i = #ids, 2, -1 do
		local j = rng:NextInteger(1, i)
		ids[i], ids[j] = ids[j], ids[i]
	end
	return { ids[1], ids[2], ids[3] }
end

-- the player's state for this mode: main { t, n } and today's small { ids, p, c }, renewed on a new day
local function stateOf(player: Player): ({ t: number, n: number }?, { [string]: any }?)
	local data = PlayerData.Get(player)
	if not data then return nil, nil end
	local q = data.quests
	if type(q) ~= "table" then q = {}; data.quests = q end
	if type(q.mm) ~= "table" then
		q.mm = { FreeRoam = { t = if type(q.tier) == "number" then q.tier else 1, n = if type(q.main) == "number" then q.main else 0 } }
	end
	if type(q.mm[mode]) ~= "table" then q.mm[mode] = { t = 1, n = 0 } end
	local day = os.time() // DAY
	if q.day ~= day or type(q.sm) ~= "table" then q.day = day; q.sm = {} end
	if type(q.sm[mode]) ~= "table" then
		q.sm[mode] = { ids = if mode == "FreeRoam" then draw(player.UserId, day) else nil, p = { 0, 0, 0 }, c = { false, false, false } }
	end
	return q.mm[mode], q.sm[mode]
end

local function defsOf(s: { [string]: any }): { Def }
	if mode ~= "FreeRoam" then return SMALL[mode] end
	local list = {}
	for i, id in s.ids do list[i] = POOL[id] end
	return list
end

-- rewards grow with the best vehicle owned (its fare multiplier), rounded to 5
local function scaled(player: Player, base: number): number
	local data = PlayerData.Get(player)
	local best = 1
	if data and type(data.taxis) == "table" then
		for id, yes in data.taxis do
			local t = yes and TaxiConfig.taxi(id)
			if t and t.fare > best then best = t.fare end
		end
	end
	return math.max(5, math.floor(base * best / 5 + 0.5) * 5)
end

-- this UTC week's stars { w, n, got } (saved as quests.wk); weeks start on Monday (day 0 was a Thursday)
local function weekOf(player: Player): { [string]: any }?
	local data = PlayerData.Get(player)
	if not data or type(data.quests) ~= "table" then return nil end
	local w = (os.time() // DAY + 3) // 7
	if type(data.quests.wk) ~= "table" or data.quests.wk.w ~= w then data.quests.wk = { w = w, n = 0, got = false } end
	return data.quests.wk
end

local function push(player: Player)
	local m, s = stateOf(player)
	if not m or not s then return end
	local main = MAIN[mode]
	local tier = math.clamp(m.t, 1, #main.goals)
	local goal = main.goals[tier]
	local list = { { id = 0, text = string.format(main.text, goal), n = math.min(m.n, goal), goal = goal, reward = scaled(player, main.rewards[tier]), claimed = false } }
	for i, def in defsOf(s) do
		table.insert(list, { id = i, text = def.text, n = math.min(s.p[i], def.goal), goal = def.goal, reward = scaled(player, def.reward), claimed = s.c[i] == true })
	end
	local wk = weekOf(player)
	remote:FireClient(player, { type = "State", list = list, secs = DAY - os.time() % DAY,
		week = if wk then { n = math.min(wk.n, WEEK_GOAL), goal = WEEK_GOAL, got = wk.got } else nil })
end

local function fits(kind: string, value: number, d: { kind: string, min: number?, max: number? }): boolean
	return d.kind == kind and (d.min == nil or value >= d.min) and (d.max == nil or value <= d.max)
end

-- an event from a mode service: kind ("fare", "pass", "run", ...) and its value (fare, chain, score, place, metres)
local function record(player: Player, kind: string, value: number)
	BadgeService.event(player, kind, value)
	StickerService.event(player, kind, value)
	local m, s = stateOf(player)
	if not m or not s then return end
	local changed = false
	if fits(kind, value, MAIN[mode]) then m.n += 1; changed = true end
	for i, def in defsOf(s) do
		if s.c[i] ~= true and s.p[i] < def.goal and fits(kind, value, def) then
			s.p[i] = math.min(def.goal, s.p[i] + (if def.sum then value else 1))
			changed = true
		end
	end
	if changed then push(player) end
end
QuestService.record = record -- tests and admin
QuestService.scaled = scaled -- GiftService: same ladder scale for playtime gifts

local function claim(player: Player, id: number)
	local m, s = stateOf(player)
	if not m or not s then return end
	local coins = 0
	if id == 0 then
		local main = MAIN[mode]
		local tier = math.clamp(m.t, 1, #main.goals)
		if m.n < main.goals[tier] then return end
		coins = scaled(player, main.rewards[tier])
		m.n -= main.goals[tier] -- extra progress carries over to the next step
		m.t += 1
	else
		local def = defsOf(s)[id]
		if not def or s.c[id] == true or s.p[id] < def.goal then return end
		coins = scaled(player, def.reward)
		s.c[id] = true
	end
	PlayerData.AddCoins(player, coins, "bonus")
	remote:FireClient(player, { type = "Claimed", id = id, coins = coins })
	local wk = weekOf(player)
	if wk then
		wk.n += 1
		if wk.n >= WEEK_GOAL and not wk.got then
			wk.got = true
			local bonus = scaled(player, WEEK_REWARD)
			PlayerData.AddCoins(player, bonus, "bonus")
			remote:FireClient(player, { type = "Week", coins = bonus })
		end
	end
	push(player)
end

-- admin: the calendar day moved or was reset, so renew the small quests now
function QuestService.dayChanged(player: Player)
	push(player)
end

function QuestService.Init()
	mode = PlaceConfig.mode()
	remote = Remotes.Init({ "Quest" }):FindFirstChild("Quest") :: RemoteEvent
	-- self-check: the daily draw gives 3 different pool quests and is the same all day
	local a, b = draw(1, 20000), draw(1, 20000)
	assert(a[1] ~= a[2] and a[2] ~= a[3] and a[1] ~= a[3] and a[1] == b[1] and a[3] == b[3], "QuestService: bad daily draw")
end

function QuestService.Start()
	local services = script.Parent
	-- Studio only: the command bar gets its own module copies, so play tests reach the live services through this.
	-- ServerStorage.QuestTest:Invoke(player, action, a, b): "record" kind value | "rare" key | "friends" on | "gift" secs | "fleet" hours away | "sticker" id |
	-- "data" -> the player's saved data as JSON
	if game:GetService("RunService"):IsStudio() then
		local test = Instance.new("BindableFunction")
		test.Name = "QuestTest"
		test.OnInvoke = function(player: Player, action: string, a: any, b: any): any
			if action == "record" then record(player, a, b)
			elseif action == "rare" then (require(services.TaxiService) :: any).forceRare[player] = a
			elseif action == "friends" then
				local social = require(services.SocialService) :: any
				social.areFriends = function() return a == true end
				social.refresh()
			elseif action == "data" then return game:GetService("HttpService"):JSONEncode(PlayerData.Get(player))
			elseif action == "gift" then (require(services.GiftService) :: any).addTime(player, a)
			elseif action == "fleet" then (require(services.FleetService) :: any).fakeAway(player, a)
			elseif action == "sticker" then StickerService.give(player, a) end
			return true
		end
		test.Parent = game:GetService("ServerStorage")
	end
	for _, name in { "TaxiService", "TravelService", "BikeService", "RaceService", "CheckpointService" } do
		local mod = services:FindFirstChild(name)
		if mod and PlaceConfig.runs(name) then (require(mod) :: any).onEvent = record end
	end
	if PlaceConfig.runs("TrafficService") then
		(require(services.TrafficService) :: any).onPassed = function(player: Player, chain: number) record(player, "pass", chain) end
	end
	if PlaceConfig.runs("TrickService") then
		(require(services.TrickService) :: any).onDrift = function(player: Player, coins: number) record(player, "drift", 1); record(player, "driftcoins", coins) end
	end
	RemoteGuard.Bind(remote, {
		minInterval = 0.4,
		validate = function(_, msg: any)
			if type(msg) ~= "table" then return false end
			if msg.action == "get" then return true end
			return msg.action == "claim" and type(msg.id) == "number" and msg.id == math.floor(msg.id) and msg.id >= 0 and msg.id <= 3
		end,
		handler = function(player: Player, msg: any)
			if msg.action == "claim" then claim(player, msg.id) else push(player) end
		end,
	})
end

return QuestService
