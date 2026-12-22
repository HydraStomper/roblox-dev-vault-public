--!strict
-- FleetService (server, every mode): the taxi fleet. Every vehicle you own and are not driving earns RATE coins an hour
-- times its fare multiplier (TaxiConfig) while you are away, capped at 8 h (24 h with Pass_FleetManager). Pass-only
-- vehicles (Gold VIP Taxi) do not earn, so the fleet stays fair. Paid as "bonus" on join, a few seconds after the data
-- loads (so Pass_ attributes are on), with a big count-up card (FleetController). Server time only: data.fleet.at is
-- refreshed every 30 s while playing, so the time away is now - at.
-- Attributes: FleetRate (coins an hour, 0 = no fleet yet: a second vehicle starts it), FleetCap (hours), FleetAsked.
-- Remote "Fleet": server -> { type = "Paid", coins, hours, cars, capped, cap }; client -> { action = "asked" } once the
-- "Tell me when my fleet is full?" card was answered.
-- Saved in PlayerData as fleet = { at, asked } (made here when missing).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local TaxiConfig = require(ReplicatedStorage.Shared.TaxiConfig)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)

local RATE = 40 -- coins an hour for a x1 vehicle
local CAP, CAP_PASS = 8, 24 -- hours
local WAIT_PASSES = 5 -- seconds after DataLoaded before paying (MonetizationService sets Pass_ attributes)

local FleetService = {}
local remote: RemoteEvent
local ready: { [Player]: boolean } = {}

local function fleetOf(player: Player): { [string]: any }?
	local data = PlayerData.Get(player)
	if not data then return nil end
	if type(data.fleet) ~= "table" then data.fleet = { at = 0, asked = false } end
	return data.fleet
end

-- coins an hour and how many vehicles earn (owned, not pass-only, not the one being driven)
function FleetService.rate(data: { [string]: any }): (number, number)
	local sum, cars = 0, 0
	for _, t in TaxiConfig.TAXIS do
		if not t.pass and t.id ~= data.taxi and type(data.taxis) == "table" and data.taxis[t.id] then
			sum += t.fare
			cars += 1
		end
	end
	return math.floor(RATE * sum + 0.5), cars
end

local function capOf(player: Player): number
	return if player:GetAttribute("Pass_FleetManager") == true then CAP_PASS else CAP
end

local function mirror(player: Player)
	local data = PlayerData.Get(player)
	local f = fleetOf(player)
	if not data or not f then return end
	player:SetAttribute("FleetRate", (FleetService.rate(data)))
	player:SetAttribute("FleetCap", capOf(player))
	player:SetAttribute("FleetAsked", f.asked == true)
end

-- pay for the time since data.fleet.at (capped), then start counting again from now
function FleetService.collect(player: Player)
	local data = PlayerData.Get(player)
	local f = fleetOf(player)
	if not data or not f then return end
	local now = os.time()
	if type(f.at) == "number" and f.at > 0 then
		local cap = capOf(player)
		local away = math.clamp(now - f.at, 0, cap * 3600)
		local rate, cars = FleetService.rate(data)
		local coins = math.floor(rate * away / 3600)
		if coins > 0 then
			PlayerData.AddCoins(player, coins, "bonus")
			remote:FireClient(player, { type = "Paid", coins = coins, hours = away / 3600, cars = cars, capped = away >= cap * 3600, cap = cap })
		end
	end
	f.at = now
	ready[player] = true
	mirror(player)
end

-- tests: pretend the player left `hours` ago, then collect
function FleetService.fakeAway(player: Player, hours: number)
	local f = fleetOf(player)
	if not f then return end
	f.at = os.time() - math.floor(hours * 3600)
	FleetService.collect(player)
end

local function onJoin(player: Player)
	if player:GetAttribute("DataLoaded") ~= true then player:GetAttributeChangedSignal("DataLoaded"):Wait() end
	task.wait(WAIT_PASSES) -- shortcut: a Roblox ownership check slower than this pays the 8 h cap once; fine, it is a bonus
	if player.Parent then FleetService.collect(player) end
	player:GetAttributeChangedSignal("Taxis"):Connect(function() mirror(player) end)
	player:GetAttributeChangedSignal("Taxi"):Connect(function() mirror(player) end)
	player:GetAttributeChangedSignal("Pass_FleetManager"):Connect(function() mirror(player) end)
end

function FleetService.Init()
	Remotes.Init({ "Fleet" })
	remote = Remotes.Get("Fleet")
	-- self-check: two vehicles, one driven -> only the other earns
	local r, n = FleetService.rate({ taxi = "ClassicSaloon", taxis = { ClassicSaloon = true, CityHatch = true, GoldTaxi = true } })
	assert(n == 1 and r == math.floor(RATE * 1.25 + 0.5), "FleetService: bad rate")
end

function FleetService.Start()
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do task.spawn(onJoin, p) end
	Players.PlayerRemoving:Connect(function(p) ready[p] = nil end)
	RemoteGuard.Bind(remote, {
		minInterval = 1,
		validate = function(_, msg: any) return type(msg) == "table" and msg.action == "asked" end,
		handler = function(player: Player)
			local f = fleetOf(player)
			if f then f.asked = true; mirror(player) end
		end,
	})
	while true do
		task.wait(30)
		for p in ready do
			local f = fleetOf(p)
			if f then f.at = os.time() end
		end
	end
end

return FleetService
