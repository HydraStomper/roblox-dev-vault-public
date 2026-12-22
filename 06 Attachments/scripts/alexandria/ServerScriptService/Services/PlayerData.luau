--!strict
-- PlayerData (server): loads and saves each player's progress with Lib.DataService (session lock, retries,
-- autosave every 60 s, save on leave and on shutdown). Coins live in leaderstats.Coins and are copied into the
-- profile; owned taxis, the chosen taxi and the turbo level are mirrored on player attributes for the client
-- ("Taxis" = comma list, "Taxi", "TurboLevel"). Clients never write data. A failed load kicks the player with a
-- clear message instead of letting them play on blank data. In Studio (API access off) an in-memory store is used.
-- Settings (camera effects, screen shake) are saved too: the client sends { key, on } on the "Settings" remote and
-- they come back as player attributes CamFX and Shake. Mode records are mirrored as attributes too:
-- TutorialDone, BikeBest (points), RaceBest (seconds, 0 = none yet), Rank (Checkpoint rank 1..6), Shifts.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataService = require(script.Parent.Parent.Lib.DataService)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local TEMPLATE = {
	coins = 0,
	taxis = { ClassicSaloon = true },
	taxi = "ClassicSaloon",
	turbo = 0, -- turbo upgrade level, 0..5
	firstRide = true, -- the short first ride has not been given yet
	firstJoin = 0,
	settings = { camFx = true, shake = true, radio = true, radioUp = false, radioBal = false, musicVol = 1, sfxVol = 1 }, -- radio on/off and station (RadioController), Music and Sound sliders 0..1
	tutorial = false, -- the Free Roam tutorial has been finished or skipped
	bikeBest = 0, raceBest = 0, rank = 1, shifts = 0,
	daily = { last = 0, streak = 0 }, -- DailyService: UTC day number of the last claim, and the (forgiving) streak
	quests = { day = 0, tier = 1, main = 0 }, -- QuestService fills in p (small progress) and c (claimed) itself
	paints = {}, -- PaintService: { [vehicleId] = { on, have, glow }, flame }
	receipts = {}, -- MonetizationService: PurchaseIds of coin packs already granted (newest last, capped)
	passes = {}, -- MonetizationService: pass keys bought while playing (kept so a rejoin never waits on Roblox's cache)
	starter = false, -- MonetizationService: the one-time Starter Pack was bought
	rushLeft = 0, -- MonetizationService: seconds of Rush Boost (x2 earned coins) left; counts down only while playing
}
local SETTINGS = { camFx = "CamFX", shake = "Shake", radio = "Radio", radioUp = "RadioUp", radioBal = "RadioBal" }
local VOLUMES = { musicVol = "MusicVol", sfxVol = "SfxVol" } -- numbers 0..1 (SettingsController sliders), sent as { key, vol }

local PlayerData = {}
local profiles: { [Player]: any } = {}
local service: any

-- Studio has no DataStore access here: a store with the same UpdateAsync shape, kept in memory
local function memoryStore()
	local rows: { [string]: any } = {}
	return {
		UpdateAsync = function(_, key: string, fn: (any) -> any)
			local new = fn(rows[key])
			if new ~= nil then rows[key] = new end
			return new
		end,
	}
end

local function mirror(player: Player, data: { [string]: any })
	local owned = {}
	for id, yes in data.taxis do if yes then table.insert(owned, id) end end
	table.sort(owned)
	player:SetAttribute("Taxis", table.concat(owned, ","))
	player:SetAttribute("Taxi", data.taxi)
	player:SetAttribute("TurboLevel", data.turbo)
	for key, attr in SETTINGS do player:SetAttribute(attr, data.settings[key] ~= false) end
	for key, attr in VOLUMES do player:SetAttribute(attr, data.settings[key]) end
	player:SetAttribute("TutorialDone", data.tutorial == true)
	player:SetAttribute("BikeBest", data.bikeBest)
	player:SetAttribute("RaceBest", data.raceBest)
	player:SetAttribute("Rank", data.rank)
	player:SetAttribute("Shifts", data.shifts)
end

local function coinsValue(player: Player): IntValue
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = player
	end
	local c = (ls :: Instance):FindFirstChild("Coins")
	if not c then
		c = Instance.new("IntValue")
		c.Name = "Coins"
		c.Parent = ls
	end
	return c :: IntValue
end

local function onJoin(player: Player)
	local profile, why = service:Load("Player_" .. player.UserId)
	if not profile then
		player:Kick("Could not load your progress (" .. tostring(why) .. "). Please rejoin.")
		return
	end
	if not player:IsDescendantOf(Players) then service:Release(profile) return end -- left while loading
	local data = profile.Data
	if data.firstJoin == 0 then data.firstJoin = os.time() end
	-- fields added after the first saves: fill them in for older profiles
	for key, value in TEMPLATE do
		if data[key] == nil then data[key] = if type(value) == "table" then table.clone(value) else value end
	end
	for key, value in TEMPLATE.settings do
		if data.settings[key] == nil then data.settings[key] = value end
	end
	if not data.taxis[data.taxi] then data.taxi = "ClassicSaloon" end
	profiles[player] = profile
	local c = coinsValue(player)
	c.Value = data.coins
	c.Changed:Connect(function(v: number) data.coins = math.max(0, math.floor(v)) end)
	mirror(player, data)
	player:SetAttribute("DataLoaded", true)
end

local function onLeave(player: Player)
	local profile = profiles[player]
	if profile then
		profiles[player] = nil
		service:Release(profile)
	end
end

-- the player's data table, or nil while it is still loading. Write through the functions below.
function PlayerData.Get(player: Player): { [string]: any }?
	local p = profiles[player]
	return if p then p.Data else nil
end

function PlayerData.Coins(player: Player): number
	return coinsValue(player).Value
end

-- spend coins if there are enough; returns true when paid
function PlayerData.Spend(player: Player, amount: number): boolean
	local c = coinsValue(player)
	if amount < 0 or c.Value < amount then return false end
	c.Value -= math.floor(amount)
	return true
end

function PlayerData.Set(player: Player, key: string, value: any)
	local data = PlayerData.Get(player)
	if not data then return end
	data[key] = value
	mirror(player, data)
end

function PlayerData.GiveTaxi(player: Player, id: string)
	local data = PlayerData.Get(player)
	if not data then return end
	data.taxis[id] = true
	mirror(player, data)
end

-- add coins (or take them, never below 0); returns the new total and the amount actually added.
-- kind "earned" (fares, tricks, runs, shifts, races) is multiplied: x2 with Pass_Coins2x, times the FriendBonus
-- attribute (default 1), x2 while Rush Boost runs (RushLeft > 0), x1.1 for Roblox Premium (Premium). kind "bonus" (quests, daily gift, coin packs, admin) is paid as is. Taking coins is never multiplied.
export type CoinKind = "earned" | "bonus"
function PlayerData.AddCoins(player: Player, amount: number, kind: CoinKind): (number, number)
	if kind == "earned" and amount > 0 then
		local friend = player:GetAttribute("FriendBonus")
		amount *= (if player:GetAttribute("Pass_Coins2x") == true then 2 else 1) * (if type(friend) == "number" and friend > 0 then friend else 1)
		local rush = player:GetAttribute("RushLeft")
		if type(rush) == "number" and rush > 0 then amount *= 2 end
		if player:GetAttribute("Premium") == true then amount *= 1.1 end
	end
	local c = coinsValue(player)
	local before = c.Value
	c.Value = math.max(0, before + math.floor(amount + 0.5))
	local data = PlayerData.Get(player)
	if data then data.coins = c.Value end -- now, not on the deferred Changed signal, so a save right after has it
	return c.Value, c.Value - before
end

-- save this player's profile now (after a Robux grant); returns true when it was written
function PlayerData.Save(player: Player): boolean
	local p = profiles[player]
	return p ~= nil and service:Save(p)
end

function PlayerData.Init()
	Remotes.Init({ "Settings", "Tutorial" })
	local store: any
	if RunService:IsStudio() then
		store = memoryStore()
	else
		store = DataStoreService:GetDataStore("SeaRoadPlayers_v1")
	end
	service = DataService.new(store, { jobId = if game.JobId ~= "" then game.JobId else "studio", template = TEMPLATE, migrations = {} })
end

function PlayerData.Start()
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do task.spawn(onJoin, p) end
	Players.PlayerRemoving:Connect(onLeave)
	game:BindToClose(function() service:SaveAllAndRelease() end)
	service:StartAutosave(60)
	-- settings from the client's settings panel: { key = "camFx" | "shake", on = boolean }
	RemoteGuard.Bind(Remotes.Get("Settings"), {
		minInterval = 0.2,
		validate = function(_, msg: any)
			if type(msg) ~= "table" or type(msg.key) ~= "string" then return false end
			if VOLUMES[msg.key] then return type(msg.vol) == "number" and msg.vol >= 0 and msg.vol <= 1 end
			return SETTINGS[msg.key] ~= nil and type(msg.on) == "boolean"
		end,
		handler = function(player: Player, msg: any)
			local data = PlayerData.Get(player)
			if not data then return end
			data.settings[msg.key] = if VOLUMES[msg.key] then msg.vol else msg.on
			mirror(player, data)
		end,
	})
	-- the Free Roam tutorial was finished or skipped (no payload)
	RemoteGuard.Bind(Remotes.Get("Tutorial"), {
		minInterval = 1,
		handler = function(player: Player)
			PlayerData.Set(player, "tutorial", true)
		end,
	})
end

return PlayerData
