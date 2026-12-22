--!strict
-- SaveService (SERVER): keeps each player's progress between visits, using Lib/DataService (session lock, retries,
-- versions; the vault's Data and Saving rules).
--   Saved: Coins, XP, Wins, Kills, Matches and the chosen loadout (Primary, Secondary).
--   The game keeps using player attributes; this copies them into the profile whenever they change.
--   Saves every 60 s, when the player leaves and when the server shuts down.
--   A failed load kicks the player with a clear message: never play (and later save) on blank data.
--   (2026-11-22) A SLOW load (DataStore hanging, LOAD_WAIT) no longer blocks spawning: the player plays on a
--   temporary profile that is never saved (attribute SaveTemp; shop and Robux wait), and when the real progress
--   arrives it replaces the temporary one, keeping the coins, XP, gems and counts earned meanwhile (attribute SaveSwap
--   while it swaps). The Studio store check has a time limit too (PROBE_WAIT).
--   Studio: a separate store ("_Studio"), and an in-memory store when Studio has no API access, so play tests never
--   touch live data.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Lib.DataService)
local Remotes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Remotes"))
local FighterService = require(script.Parent.FighterService)
local Cosmetics = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Cosmetics"))

local SaveService = {}

local LOAD_WAIT = 12 -- seconds before a slow load lets the player play on a temporary profile
local PROBE_WAIT = 6 -- seconds for the Studio store check before using the memory store
-- numbers earned on a temporary profile that are added to the real one when it arrives
local KEEP_EARNED = { "Coins", "XP", "Wins", "Kills", "Matches", "Gems", "Top3" }

-- Runs fn in its own thread and waits at most `seconds` (DataStore calls can hang for minutes).
local function withTimeout(seconds: number, fn: () -> any): (boolean, any)
	local done, ok, result = false, false, nil
	task.spawn(function()
		ok, result = pcall(fn)
		done = true
	end)
	local start = os.clock()
	while not done and os.clock() - start < seconds do task.wait(0.1) end
	if not done then return false, "timed out" end
	return ok, result
end

local STORE_NAME = "MLS_Players_v1"
-- player attribute name -> profile field (and its starting value)
local FIELDS: { [string]: { key: string, default: any } } = {
	Coins = { key = "coins", default = 0 },
	XP = { key = "xp", default = 0 },
	Wins = { key = "wins", default = 0 },
	Kills = { key = "kills", default = 0 },
	Matches = { key = "matches", default = 0 },
	Primary = { key = "primary", default = "Sword" },
	Secondary = { key = "secondary", default = "Shield" },
	Gems = { key = "gems", default = 0 },
	Top3 = { key = "top3", default = 0 },
	Armor = { key = "armor", default = "Leather" },
	LastFreeSpin = { key = "lastFreeSpin", default = 0 },
	-- extras worn on top of the armor (Cosmetics.Extras, MLS Library pass); "" = nothing in that slot
	WearHead = { key = "wearHead", default = "" },
	WearBack = { key = "wearBack", default = "" },
	WearWaist = { key = "wearWaist", default = "" },
	-- the title worn above the head (Shared/Titles); "" = none
	Title = { key = "title", default = "" },
	-- (2026-11-22) Robux: lucky spins bought and not used yet; the day number (os.time() // 86400) VIP gems were last given
	LuckySpins = { key = "luckySpins", default = 0 },
	VipGemsDay = { key = "vipGemsDay", default = 0 },
}

-- tables EconomyService keeps in the profile itself: owned armor, weapon mastery XP, settings, owned sword skins,
-- the skin chosen per sword type, and Robux receipts already granted
local TEMPLATE: { [string]: any } = { firstJoin = 0, owned = { Leather = true }, mastery = {}, settings = {}, swords = {}, swordSkin = {}, receipts = {},
	daily = { day = 0, last = 0 } } -- daily: the last streak day claimed (1..7) and when
for _, field in FIELDS do TEMPLATE[field.key] = field.default end

local data: any
local profiles: { [Player]: any } = {}
SaveService.UsingMemory = false

-- A stand-in for a DataStore that lives only while this server runs (Studio without API access).
local function memoryStore()
	local records: { [string]: any } = {}
	return {
		UpdateAsync = function(_self: any, key: string, fn: (any) -> any)
			local result = fn(records[key])
			if result ~= nil then records[key] = result end
			return result
		end,
	}
end

local function openStore(): any
	if not RunService:IsStudio() then return DataStoreService:GetDataStore(STORE_NAME) end
	local ok, store = withTimeout(PROBE_WAIT, function()
		local s = DataStoreService:GetDataStore(STORE_NAME .. "_Studio")
		s:GetAsync("probe")
		return s
	end)
	if ok then return store end
	SaveService.UsingMemory = true
	warn("[SaveService] Studio DataStore unavailable (" .. tostring(store) .. "): saving to memory for this test only")
	return memoryStore()
end

-- Puts a loaded (or temporary) profile on the player: attributes, live copy back into the profile, DataLoaded.
local function apply(player: Player, profile: any)
	if profile.Data.firstJoin == 0 then profile.Data.firstJoin = os.time() end
	-- everyone starts in (and always owns) the Leather set; an empty or unknown saved armor goes back to Leather
	profile.Data.owned = profile.Data.owned or {}
	profile.Data.owned.Leather = true
	local armor = profile.Data.armor
	if type(armor) ~= "string" or armor == "" or not profile.Data.owned[armor] or not Cosmetics.ArmorByName(armor) then
		profile.Data.armor = "Leather"
	end
	profiles[player] = profile
	for attribute, field in FIELDS do
		player:SetAttribute(attribute, profile.Data[field.key])
		player:GetAttributeChangedSignal(attribute):Connect(function()
			local value = player:GetAttribute(attribute)
			if value ~= nil and type(value) == type(field.default) and profile.Active then
				profile.Data[field.key] = value
			end
		end)
	end
	player:SetAttribute("DataLoaded", true)
	-- the character may have spawned before the load finished: give it the saved loadout now (lobby only)
	local f = FighterService.FromPlayer(player)
	if f and not f.inMatch then
		FighterService.SetLoadout(f, profile.Data.primary, profile.Data.secondary)
	end
end

local function announce(player: Player, text: string)
	local ok, notify = pcall(function() return Remotes.Get("Notify") end)
	if ok and notify then notify:FireClient(player, "Announce", text) end
end

local function onJoin(player: Player)
	local done, profile, why = false, nil, nil
	task.spawn(function()
		profile, why = data:Load("Player_" .. player.UserId)
		done = true
	end)
	local start = os.clock()
	while not done and os.clock() - start < LOAD_WAIT do task.wait(0.25) end
	if done then
		if not profile then
			player:Kick("We could not load your progress (" .. tostring(why) .. "). Please rejoin!")
			return
		end
		if not player:IsDescendantOf(Players) then
			data:Release(profile) -- left while loading
			return
		end
		apply(player, profile)
		return
	end
	-- slow load: play now on a temporary profile that is never saved (Active = false, not in DataService)
	if player:IsDescendantOf(Players) then
		warn("[SaveService] slow load for " .. player.Name .. ": playing on a temporary profile until it arrives")
		player:SetAttribute("SaveTemp", true)
		apply(player, { Data = SaveService.Template(), Active = false, Temp = true })
		announce(player, "Your saved progress is still loading. Play on: it appears as soon as it loads.")
	end
	while not done do task.wait(1) end
	if not player:IsDescendantOf(Players) then
		if profile then data:Release(profile) end
		return
	end
	if not profile then
		-- never loaded: keep playing; nothing from this visit is saved
		warn("[SaveService] load failed for " .. player.Name .. ": " .. tostring(why))
		announce(player, "Your saved progress could not load, so this visit will not be saved. Rejoin later!")
		return
	end
	-- the real progress arrived: keep what was earned meanwhile
	local earned: { [string]: number } = {}
	for _, attribute in KEEP_EARNED do
		local field = FIELDS[attribute]
		local now = player:GetAttribute(attribute)
		if field and type(now) == "number" and type(field.default) == "number" then
			earned[attribute] = math.max(0, now - field.default)
		end
	end
	player:SetAttribute("SaveSwap", true)
	apply(player, profile)
	for attribute, n in earned do
		if n > 0 then player:SetAttribute(attribute, ((player:GetAttribute(attribute) :: number?) or 0) + n) end
	end
	player:SetAttribute("SaveTemp", nil)
	player:SetAttribute("SaveSwap", nil)
	announce(player, "Your saved progress has loaded!")
end

local function onLeave(player: Player)
	local profile = profiles[player]
	if profile then
		profiles[player] = nil
		-- a temporary profile (slow load) is never saved; onJoin releases the real one when it arrives
		if not profile.Temp then data:Release(profile) end
	end
end

-- A fresh copy of the starting profile (the admin RESET DATA uses it).
function SaveService.Template(): { [string]: any }
	local copy = {}
	for k, v in TEMPLATE do copy[k] = if type(v) == "table" then table.clone(v) else v end
	return copy
end

-- The loaded profile data of a player (read only for other services), or nil while loading.
function SaveService.Get(player: Player): { [string]: any }?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

function SaveService.Init()
	data = DataService.new(openStore(), { jobId = if game.JobId ~= "" then game.JobId else "studio", template = TEMPLATE, migrations = {} })
end

function SaveService.Start()
	Players.PlayerAdded:Connect(onJoin)
	for _, player in Players:GetPlayers() do task.spawn(onJoin, player) end
	Players.PlayerRemoving:Connect(onLeave)
	game:BindToClose(function() data:SaveAllAndRelease() end)
	data:StartAutosave(60)
end

return SaveService
