--!strict
-- AnalyticsServer (owner, 2026-11-10): "figure out everything about the player: when he leaves, where, why, how long he stays". Everything goes to
-- Roblox's own AnalyticsService, so it shows in Creator Hub > Analytics (Funnels, Progression, Economy, Custom events). Same file in both places.
--
-- Funnels (Creator Hub > Funnels):
--   Onboarding: a new player's first time through the game, ONBOARD below. Each step logs once per player (saved in the profile).
--   Party, Run, Store, Barn, Classes, Cosmetics, Knockout: one funnel per attempt, steps in FUNNELS below.
-- Progression "Fields": start, complete or fail per field (time per field and where runs end).
-- Economy: coins (run) and gems (account) in and out, with what they were for.
-- Custom events:
--   Session End: value = seconds on this server; where they were, the last thing they did (and why they left when the game knows), idle time.
--   Field Time: value = seconds a field took. Run End: value = run minutes, how the run ended. Party Left: who left a pad and when.
-- Calls never error into the game (pcall), and Studio play tests send nothing that counts.
local Players = game:GetService("Players")
local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))

local Analytics = {}

local ONBOARD = {
	"Joined the lobby", "Stepped on a party pad", "Party ready", "Left for the run", "Arrived in the run", "Story finished", "First wool",
	"First sale", "Bought Steel Shears", "Bought Small Basket", "Tutorial finished", "First sheep sheared", "Field 2 opened", "Field 3 opened",
	"Mega Ram reached", "Mega Ram sheared",
}
Analytics.Onboard = {} :: { [string]: number }
for i, name in ONBOARD do Analytics.Onboard[name] = i end

local FUNNELS: { [string]: { string } } = {
	Party = { "Stepped on a pad", "Party ready", "Left for the run" },
	Run = { "In the run", "Story finished", "Field 2", "Field 3", "Field 4", "Field 5", "Field 6", "Field 7", "Field 8", "Mega Ram knocked out", "Mega Ram sheared" },
	Store = { "Opened the store", "Tapped buy", "Bought" },
	Barn = { "Opened the Barn", "Bought" },
	Classes = { "Opened Classes", "Spun" },
	Cosmetics = { "Opened the shop", "Bought" },
	Knockout = { "Knocked out", "Tapped Revive", "Revived" },
}
-- a screen opened on the player's own screen starts the funnel that belongs to it
local SCREEN_FUNNEL = { RobuxStore = "Store", RobuxStore_More = "Store", BarnCard = "Barn", Classes = "Classes", CosmeticShop = "Cosmetics" }

type Live = { joined: number, screen: string, leaving: string?, sessions: { [string]: { id: string, at: number } }, fieldAt: { [number]: number } }
local live: { [Player]: Live } = {}
local inRun = script.Parent:FindFirstChild("RunManager") ~= nil

local function fields(a: string?, b: string?, c: string?): { [string]: string }?
	if not a then return nil end
	local t = { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = a }
	if b then t[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = b end
	if c then t[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = c end
	return t
end

local function safe(fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then warn("[Analytics] " .. tostring(err)) end
end

local function stateOf(player: Player): Live
	local s = live[player]
	if not s then
		s = { joined = os.clock(), screen = "", sessions = {}, fieldAt = {} }
		live[player] = s
	end
	return s
end

-- ---- onboarding: each step once per player, in order (a later step marks the earlier ones as passed)
function Analytics.Onboarding(player: Player, name: string)
	local step = Analytics.Onboard[name]
	local d = require(script.Parent.ProgressionServer).Data(player)
	if not step or not d or (d.onboard or 0) >= step then return end
	d.onboard = step
	safe(function() AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name) end)
end

-- ---- funnels: step 1 starts a new attempt; later steps join the open attempt. `session` fixes the id (a run's id).
function Analytics.Funnel(player: Player, funnel: string, step: number, a: string?, b: string?, c: string?, session: string?)
	local steps = FUNNELS[funnel]
	if not steps or not steps[step] then return end
	local s = stateOf(player)
	local open = s.sessions[funnel]
	if session then
		open = { id = session, at = os.clock() }
	elseif step == 1 or not open then
		open = { id = HttpService:GenerateGUID(false), at = os.clock() }
	end
	s.sessions[funnel] = open
	safe(function() AnalyticsService:LogFunnelStepEvent(player, funnel, open.id, step, steps[step], fields(a, b, c)) end)
end

-- Was this funnel opened in the last few minutes? (a Robux prompt counts toward the Store only if the store was open)
function Analytics.Open(player: Player, funnel: string, within: number): boolean
	local open = live[player] and live[player].sessions[funnel]
	return open ~= nil and os.clock() - open.at <= within
end

-- ---- fields: start, complete or fail, with the time each field took
function Analytics.Field(player: Player, how: string, p: number)
	local s = stateOf(player)
	local name = "Field " .. p
	if how == "start" then
		if s.fieldAt[p] then return end
		s.fieldAt[p] = os.clock()
		safe(function() AnalyticsService:LogProgressionStartEvent(player, "Fields", p, name) end)
	elseif how == "complete" then
		safe(function() AnalyticsService:LogProgressionCompleteEvent(player, "Fields", p, name) end)
		local at = s.fieldAt[p]
		if at then safe(function() AnalyticsService:LogCustomEvent(player, "Field Time", math.floor(os.clock() - at), fields(name)) end) end
	elseif how == "fail" then
		safe(function() AnalyticsService:LogProgressionFailEvent(player, "Fields", p, name) end)
	end
end

-- ---- economy. flow "in" or "out"; kind says what for (Sell, Gate, tool, Spin, Daily...); sku names the thing
local function economy(player: Player, currency: string, flow: string, amount: number, balance: number, kind: string, sku: string?)
	if amount <= 0 then return end
	local flowType = if flow == "in" then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
	local tType = if flow == "in" then Enum.AnalyticsEconomyTransactionType.Gameplay.Name else Enum.AnalyticsEconomyTransactionType.Shop.Name
	safe(function() AnalyticsService:LogEconomyEvent(player, flowType, currency, amount, balance, tType, sku or kind, fields(kind)) end)
end

function Analytics.Coins(player: Player, flow: string, amount: number, kind: string, sku: string?)
	economy(player, "Coins", flow, amount, (player:GetAttribute("Coins") or 0) :: number, kind, sku)
end

function Analytics.Gems(player: Player, flow: string, amount: number, kind: string, sku: string?)
	economy(player, "Gems", flow, amount, (player:GetAttribute("Gems") or 0) :: number, kind, sku)
end

function Analytics.Event(player: Player, name: string, value: number?, a: string?, b: string?, c: string?)
	safe(function() AnalyticsService:LogCustomEvent(player, name, value or 1, fields(a, b, c)) end)
end

-- The game knows why this player is about to leave (a teleport to the run, the run was lost, back to the lobby...): said in Session End.
function Analytics.Leaving(player: Player, why: string)
	stateOf(player).leaving = why
end

-- ---- where the player is right now, for Session End
local function where(player: Player, s: Live): string
	local screen = if s.screen ~= "" then " / " .. s.screen else ""
	if inRun then
		if player:GetAttribute("KnockedOut") then return "Knocked out" end
		if player:GetAttribute("InCutscene") then return "Story" end
		local RunManager = require(script.Parent.RunManager) :: any
		if RunManager.Run.finished then return "End screen" end
		return "Field " .. RunManager.Current() .. screen
	end
	local pad = player:GetAttribute("PartyPad")
	if type(pad) == "string" and pad ~= "" then return "Party pad" .. screen end
	return "Lobby" .. screen
end

local function idleBucket(seconds: number): string
	if seconds < 15 then return "active (<15s)" end
	if seconds < 60 then return "idle 15s-1m" end
	if seconds < 300 then return "idle 1-5m" end
	return "idle 5m+"
end

local function sessionEnd(player: Player)
	local s = live[player]
	if not s then return end
	local last = RemoteGuard.Last[player]
	local action = if last then last.name else "nothing"
	local idle = if last then os.clock() - last.at else os.clock() - s.joined
	local why = s.leaving or ("Quit after " .. action)
	local place = (if inRun then "Run: " else "Lobby: ") .. where(player, s)
	Analytics.Event(player, "Session End", math.floor(os.clock() - s.joined), place, why, idleBucket(idle))
	live[player] = nil
	RemoteGuard.Last[player] = nil
end

function Analytics.Init() end

function Analytics.Start()
	local Progression = require(script.Parent.ProgressionServer)
	Progression.Loaded:Connect(function(player: Player)
		stateOf(player)
		local d = Progression.Data(player)
		-- players from before analytics (they played already) are not new: they skip the onboarding funnel
		if d and (d.onboard or 0) == 0 and (d.introStarted or d.tutorial or #d.runs > 0 or d.stats.wins > 0) and not inRun then
			d.onboard = #ONBOARD
		end
		if not inRun then Analytics.Onboarding(player, "Joined the lobby") end
	end)
	if inRun then
		-- a field opened: the one before it is done, the new one starts, and the Run funnel moves on
		local RunManager = require(script.Parent.RunManager) :: any
		RunManager.GateOpened:Connect(function(p: number)
			for _, plr in Players:GetPlayers() do
				Analytics.Field(plr, "complete", p - 1)
				Analytics.Field(plr, "start", p)
				Analytics.Funnel(plr, "Run", p + 1)
				if p == 2 then Analytics.Onboarding(plr, "Field 2 opened") end
				if p == 3 then Analytics.Onboarding(plr, "Field 3 opened") end
				if p == 8 then Analytics.Onboarding(plr, "Mega Ram reached") end
			end
		end)
	end
	Players.PlayerRemoving:Connect(sessionEnd)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do sessionEnd(p) end
	end)
	-- which screen is open on the player's own screen (TrackClient): it starts that screen's funnel and says where they are
	local count: { [Player]: { n: number, t: number } } = {}
	RemoteGuard.Bind(Remotes.Get("Track"), {
		minInterval = 0, -- a tab switch sends two at once; the handler limits itself
		validate = function(_, kind, name)
			return (kind == "open" or kind == "close") and RemoteGuard.IsString(name, 32)
		end,
		handler = function(player, kind, name)
			local c = count[player]
			if not c or os.clock() - c.t > 10 then
				c = { n = 0, t = os.clock() }
				count[player] = c
			end
			c.n += 1
			if c.n > 20 then return end
			local s = stateOf(player)
			if kind == "close" then
				s.screen = ""
				return
			end
			if not game:GetService("StarterGui"):FindFirstChild(name) then return end -- only the game's own screens
			s.screen = name
			local funnel = SCREEN_FUNNEL[name]
			-- switching between the store's tabs is the same visit
			if funnel and not (funnel == "Store" and Analytics.Open(player, "Store", 30)) then
				Analytics.Funnel(player, funnel, 1)
			end
		end,
	})
	Players.PlayerRemoving:Connect(function(p) count[p] = nil end)
end

return Analytics
