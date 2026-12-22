--!strict
-- BadgeService (server, every mode): Roblox badges for the big moments, each awarded once (BadgeService:AwardBadge,
-- pcall'd). Events come from QuestService.record (fare, rare, run, race); owning cars, Checkpoint rank, the daily
-- streak and the friend bonus are checked when the data loads and every CHECK seconds.
-- A badge whose id is 0 is not made yet (Creator Hub steps in the Alexandria plan note): it is skipped, and awarded
-- later once it has an id. Saved in PlayerData as badges = { fares = lifetime deliveries, got = { [key] = true } }.
local Players = game:GetService("Players")
local RobloxBadges = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TaxiConfig = require(ReplicatedStorage.Shared.TaxiConfig)
local PlayerData = require(script.Parent.PlayerData)

local IDS: { [string]: number } = {
	FirstFare = 0, -- first passenger delivered
	Fares100 = 0, -- 100 passengers delivered
	NewCar = 0, -- bought a second vehicle
	AllCars = 0, -- owns every vehicle in the showroom
	BikeRun = 0, -- a Sea Road Dash run of BIKE_POINTS or more
	RaceWin = 0, -- won a race
	TopRank = 0, -- Checkpoint rank 6 (the top)
	Friend = 0, -- played with a Roblox friend
	Streak7 = 0, -- daily gift streak of 7
	Special = 0, -- drove a special passenger
}
local BIKE_POINTS = 1000
local TOP_RANK = 6
local CHECK = 20

local BadgeService = {}
BadgeService.IDS = IDS

local function statsOf(player: Player): { fares: number, got: { [string]: boolean } }?
	local data = PlayerData.Get(player)
	if not data then return nil end
	local b = data.badges
	if type(b) ~= "table" then b = {}; data.badges = b end
	if type(b.fares) ~= "number" then b.fares = 0 end
	if type(b.got) ~= "table" then b.got = {} end
	return b
end

function BadgeService.award(player: Player, key: string)
	local b = statsOf(player)
	local id = IDS[key]
	if not b or not id or id == 0 or b.got[key] then return end
	b.got[key] = true -- set first so two events in a row ask Roblox once
	task.spawn(function()
		local ok, err = pcall(function() RobloxBadges:AwardBadge(player.UserId, id) end)
		if not ok then
			b.got[key] = nil -- try again next time
			warn("BadgeService:", key, err)
		end
	end)
end

-- from QuestService.record
function BadgeService.event(player: Player, kind: string, value: number)
	if kind == "fare" then
		local b = statsOf(player)
		if not b then return end
		b.fares += 1
		BadgeService.award(player, "FirstFare")
		if b.fares >= 100 then BadgeService.award(player, "Fares100") end
	elseif kind == "rare" then
		BadgeService.award(player, "Special")
	elseif kind == "run" and value >= BIKE_POINTS then
		BadgeService.award(player, "BikeRun")
	elseif kind == "race" and value == 1 then
		BadgeService.award(player, "RaceWin")
	end
end

local function check(player: Player)
	local data = PlayerData.Get(player)
	if not data then return end
	local owned, all = 0, true
	for _, t in TaxiConfig.TAXIS do
		if type(data.taxis) == "table" and data.taxis[t.id] then owned += 1 else all = false end
	end
	if owned >= 2 then BadgeService.award(player, "NewCar") end
	if all then BadgeService.award(player, "AllCars") end
	if type(data.rank) == "number" and data.rank >= TOP_RANK then BadgeService.award(player, "TopRank") end
	if type(data.daily) == "table" and type(data.daily.streak) == "number" and data.daily.streak >= 7 then BadgeService.award(player, "Streak7") end
	local fb = player:GetAttribute("FriendBonus")
	if type(fb) == "number" and fb > 1 then BadgeService.award(player, "Friend") end
end
BadgeService.check = check

function BadgeService.Start()
	Players.PlayerAdded:Connect(function(p)
		p:GetAttributeChangedSignal("DataLoaded"):Once(function() check(p) end)
	end)
	while true do
		task.wait(CHECK)
		for _, p in Players:GetPlayers() do task.spawn(check, p) end
	end
end

return BadgeService
