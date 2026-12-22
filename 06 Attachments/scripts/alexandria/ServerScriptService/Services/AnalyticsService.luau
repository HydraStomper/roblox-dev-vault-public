--!strict
-- AnalyticsService (server, every mode): where do kids leave? Read in Creator Hub > the experience > Analytics:
--   Funnels: the Onboarding funnel, once per new player (TutorialDone not yet set when they first join):
--     1 Joined, 2 Seated, 3 First pickup, 4 First fare, 5 Played 5 min, 6 Played 15 min, 7 Played 30 min.
--   Custom events, every session: Played5Min / Played15Min / Played30Min (minutes count across mode teleports),
--     SecondModeTried (a second mode in one session), Purchase (a pass or coin pack bought; unique users = first buys).
--   Economy: every change of the Coins leaderstat, a gain as a Source (Gameplay), a spend as a Sink (Shop).
-- Roblox only records these in a published game; in Studio each event is printed "[Analytics] ..." instead.
-- Session info (minutes, modes tried, new player) rides along in the teleport data: LobbyService puts Carry(player)
-- under data.party[userId]; it is a hint only, so a wrong value only skews a chart.
-- Hooks: TaxiService calls Step(player, 3, "First pickup") and Step(player, 4, "First fare").
local AnalyticsService = game:GetService("AnalyticsService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PlaceConfig = require(ReplicatedStorage.Shared.PlaceConfig)

local Analytics = {}
type Info = { t0: number, before: number, modes: { string }, new: boolean, steps: { [number]: boolean }, marks: { [number]: boolean } }
local info: { [Player]: Info } = {}
local MARKS = { { 5, 5 }, { 15, 6 }, { 30, 7 } } -- minutes, onboarding step
local STUDIO = RunService:IsStudio()

local function log(method: string, ...: any)
	if STUDIO then
		local args = table.pack(...)
		for n = 1, args.n do args[n] = tostring(args[n]) end -- a Player prints as its name, not every property
		print("[Analytics]", method, table.concat(args, " "))
		return
	end
	local ok, err = pcall((AnalyticsService :: any)[method], AnalyticsService, ...)
	if not ok then warn("[Analytics]", method, err) end
end

local function played(i: Info): number
	return i.before + (os.clock() - i.t0)
end

-- an onboarding step, once per player per server (Roblox keeps only the first anyway)
function Analytics.Step(player: Player, step: number, name: string)
	local i = info[player]
	if not i or not i.new or i.steps[step] then return end
	i.steps[step] = true
	log("LogOnboardingFunnelStepEvent", player, step, name)
end

-- what travels with this player to the next server
function Analytics.Carry(player: Player): { [string]: any }
	local i = info[player]
	if not i then return {} end
	return { played = math.floor(played(i)), modes = i.modes, new = i.new }
end

local function join(player: Player)
	local data = player:GetJoinData().TeleportData
	local party = type(data) == "table" and type((data :: any).party) == "table" and (data :: any).party[tostring(player.UserId)]
	local carried: { [string]: any } = if type(party) == "table" then party else {}
	local modes: { string } = {}
	if type(carried.modes) == "table" then
		for _, m in carried.modes do if type(m) == "string" and #modes < 8 then table.insert(modes, m) end end
	end
	local before = if type(carried.played) == "number" then math.clamp(carried.played, 0, 86400) else 0
	local fresh = before == 0 -- the session starts here
	local i: Info = { t0 = os.clock(), before = before, modes = modes, new = carried.new == true, steps = {}, marks = {} }
	info[player] = i
	local mode = PlaceConfig.mode()
	if not table.find(modes, mode) then
		table.insert(modes, mode)
		if #modes == 2 then log("LogCustomEvent", player, "SecondModeTried", 1) end
	end
	for _, m in MARKS do i.marks[m[1]] = before >= m[1] * 60 end -- already passed in an earlier server
	-- new player? decided once, on the first server of the session, from the saved tutorial flag
	local t0 = os.clock()
	while not player:GetAttribute("DataLoaded") and player.Parent and os.clock() - t0 < 30 do task.wait(0.2) end
	if not player.Parent then return end
	if fresh then i.new = player:GetAttribute("TutorialDone") ~= true end
	Analytics.Step(player, 1, "Joined")
	-- coins in and out (the first value is the saved balance, not a change)
	local stats = player:WaitForChild("leaderstats", 10)
	local coins = stats and stats:FindFirstChild("Coins")
	if coins and coins:IsA("ValueBase") then
		local last = (coins :: any).Value :: number
		(coins :: any).Changed:Connect(function(v: number)
			local d = v - last
			last = v
			if d > 0 then
				log("LogEconomyEvent", player, Enum.AnalyticsEconomyFlowType.Source, "Coins", d, v, Enum.AnalyticsEconomyTransactionType.Gameplay.Name)
			elseif d < 0 then
				log("LogEconomyEvent", player, Enum.AnalyticsEconomyFlowType.Sink, "Coins", -d, v, Enum.AnalyticsEconomyTransactionType.Shop.Name)
			end
		end)
	end
end

local function character(player: Player, c: Model)
	local hum = c:WaitForChild("Humanoid", 10)
	if not hum or not hum:IsA("Humanoid") then return end
	hum.Seated:Connect(function(on: boolean, seat: BasePart?)
		if on and seat and seat:IsA("VehicleSeat") then Analytics.Step(player, 2, "Seated") end
	end)
end

function Analytics.Start()
	local function added(p: Player)
		p.CharacterAdded:Connect(function(c) character(p, c) end)
		if p.Character then task.spawn(character, p, p.Character) end
		join(p)
	end
	Players.PlayerAdded:Connect(added)
	for _, p in Players:GetPlayers() do task.spawn(added, p) end
	Players.PlayerRemoving:Connect(function(p) info[p] = nil end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(p: Player, _, bought: boolean)
		if bought then log("LogCustomEvent", p, "Purchase", 1) end
	end)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, _, bought: boolean)
		local p = Players:GetPlayerByUserId(userId)
		if bought and p then log("LogCustomEvent", p, "Purchase", 1) end
	end)
	-- playtime marks
	task.spawn(function()
		while true do
			task.wait(20)
			for p, i in info do
				local minutes = played(i) / 60
				for _, m in MARKS do
					if not i.marks[m[1]] and minutes >= m[1] then
						i.marks[m[1]] = true
						log("LogCustomEvent", p, "Played" .. m[1] .. "Min", 1)
						Analytics.Step(p, m[2], "Played " .. m[1] .. " min")
					end
				end
			end
		end
	end)
end

return Analytics
