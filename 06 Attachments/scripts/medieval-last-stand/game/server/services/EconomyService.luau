--!strict
-- EconomyService (SERVER): everything players spend coins and gems on. Coins and earned gems only; nothing sold
-- makes anyone stronger (vault rule: never pay-to-win). Numbers live in Shared/Cosmetics.
--   Remote Shop(action, value):
--     "Crate", 1..3      pay the crate's coins, roll a rarity, get armor (duplicate = part refund), Notify "Reveal"
--     "Spin"              free once a day, else Cosmetics.SpinCost gems; Notify "Spin" with the prize slot
--     "Equip", name       wear an owned armor look (attribute Armor)
--     "Setting", {key,v}  save a setting (Music, Sounds 0..1; ShiftLock, CameraFx, LowGraphics true/false)
--     "EquipSword", name  show an owned sword skin for its type (attribute SwordSkin_<Type>, model Skin_<Type>)
--   Swords (Shared/Swords): crates roll armor AND crate swords of the rolled rarity; Level and Mastery swords unlock
--   on their own; Robux packs (ProcessReceipt) grant their swords, coins and gems once per receipt.
--   Attribute OwnedSwords = "A,B,C" (defaults included).
--   Earned on its own: gems for wins and top 3 finishes, armor for Wins / Level / Top3 goals, weapon mastery XP
--   for knockouts (the weapon in hand) and for each match (both loadout weapons).
-- The client sees it all as player attributes: Coins, Gems, Armor, OwnedArmor ("A,B,C"), Mastery_<Weapon> (XP),
-- NextFreeSpin (os.time), Set<Key>.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local Swords = require(Shared.Swords)
local Titles = require(Shared.Titles)
local MarketplaceService = game:GetService("MarketplaceService")
local Remotes = require(Shared.Remotes)
local RemoteGuard = require(ServerScriptService.Lib.RemoteGuard)
local SaveService = require(script.Parent.SaveService)
local FighterService = require(script.Parent.FighterService)

local EconomyService = {}

local SETTINGS: { [string]: string } = { Music = "number", Sounds = "number", ShiftLock = "boolean", CameraFx = "boolean", LowGraphics = "boolean" }

local notify: RemoteEvent
local rng = Random.new()
local checkPasses: (player: Player) -> () -- set in PASSES below (watch() uses it first)

local function num(player: Player, name: string): number
	return (player:GetAttribute(name) :: number?) or 0
end

local function add(player: Player, name: string, amount: number)
	player:SetAttribute(name, num(player, name) + amount)
end

local function dataOf(player: Player): { [string]: any }?
	if player:GetAttribute("DataLoaded") ~= true then return nil end
	return SaveService.Get(player)
end

local function publishOwned(player: Player, data: { [string]: any })
	local names = {}
	for _, a in Cosmetics.Armor do
		if data.owned[a.name] then table.insert(names, a.name) end
	end
	player:SetAttribute("OwnedArmor", table.concat(names, ","))
	-- extras (helmets, cape, back banner, belt) live in the same owned table
	local extras = {}
	for _, e in Cosmetics.Extras do
		if data.owned[e.name] then table.insert(extras, e.name) end
	end
	player:SetAttribute("OwnedExtras", table.concat(extras, ","))
end

local function ownsSword(data: { [string]: any }, name: string): boolean
	local s = Swords.Skin(name)
	return s ~= nil and (s.source == "Default" or data.swords[name] == true)
end

local function publishSwords(player: Player, data: { [string]: any })
	local names = {}
	for _, s in Swords.Skins do
		if ownsSword(data, s.name) then table.insert(names, s.name) end
	end
	player:SetAttribute("OwnedSwords", table.concat(names, ","))
	for _, t in Swords.Types do
		local chosen = data.swordSkin[t.key]
		player:SetAttribute("SwordSkin_" .. t.key, if type(chosen) == "string" and ownsSword(data, chosen) then chosen else t.default)
	end
end

-- Give a sword skin (crate, level, mastery, pack). False when already owned.
local function grantSword(player: Player, data: { [string]: any }, name: string): boolean
	if ownsSword(data, name) or not Swords.Skin(name) then return false end
	data.swords[name] = true
	publishSwords(player, data)
	return true
end

-- DAILY REWARD: attributes DailyDay (the day you claim next, 1..7) and DailyAt (when it can be claimed, os.time)
local function dailyState(data: { [string]: any }): (number, number)
	local d = data.daily or { day = 0, last = 0 }
	data.daily = d
	local now = os.time()
	if d.last > 0 and now - d.last > Cosmetics.DailyMiss then return 1, now end -- missed a day: day 1 again
	return d.day % #Cosmetics.Daily + 1, if d.last > 0 then d.last + Cosmetics.DailyEvery else now
end
local function publishDaily(player: Player, data: { [string]: any })
	local day, at = dailyState(data)
	player:SetAttribute("DailyDay", day)
	player:SetAttribute("DailyAt", at)
end

local function publishAll(player: Player, data: { [string]: any })
	publishDaily(player, data)
	publishOwned(player, data)
	publishSwords(player, data)
	for _, w in Cosmetics.MasteryWeapons do
		player:SetAttribute("Mastery_" .. w, data.mastery[w] or 0)
	end
	for key, kind in SETTINGS do
		local v = data.settings[key]
		if type(v) == kind then player:SetAttribute("Set" .. key, v) end
	end
	player:SetAttribute("NextFreeSpin", num(player, "LastFreeSpin") + Cosmetics.FreeSpinEvery)
end

-- Earned armor: King for wins, Ranger for level, Dragon for top 3 finishes.
local function checkEarned(player: Player)
	local data = dataOf(player)
	if not data then return end
	local changed = false
	for _, a in Cosmetics.Armor do
		if a.earn and not data.owned[a.name] then
			local have = if a.earn == "Level" then Config.LevelFor(num(player, "XP")) else num(player, a.earn)
			if have >= (a.need or math.huge) then
				data.owned[a.name] = true
				changed = true
				notify:FireClient(player, "Unlocked", a.name, a.rarity)
			end
		end
	end
	-- earned extras (Winged Helm at level 25, Cape at 25 wins, Back Banner at 10 top 3s, Utility Belt at level 15)
	for _, e in Cosmetics.Extras do
		if e.earn ~= "Crate" and not data.owned[e.name] then
			local have = if e.earn == "Level" then Config.LevelFor(num(player, "XP")) else num(player, e.earn)
			if have >= (e.need or math.huge) then
				data.owned[e.name] = true
				changed = true
				notify:FireClient(player, "Unlocked", e.name, e.rarity)
			end
		end
	end
	if changed then publishOwned(player, data) end
	-- level swords
	local level = Config.LevelFor(num(player, "XP"))
	for _, s in Swords.Skins do
		if s.source == "Level" and level >= (s.need or math.huge) and grantSword(player, data, s.name) then
			notify:FireClient(player, "UnlockedSword", s.name, s.rarity, "LEVEL " .. tostring(s.need))
		end
	end
end

-- mastery swords: reaching mastery n with a sword type unlocks that type's Mastery n skin
local function checkMasterySwords(player: Player, data: { [string]: any }, weapon: string)
	local level = Cosmetics.MasteryFor(data.mastery[weapon] or 0)
	for _, s in Swords.Skins do
		if s.source == "Mastery" and s.type == weapon and level >= (s.need or math.huge) and grantSword(player, data, s.name) then
			notify:FireClient(player, "UnlockedSword", s.name, s.rarity, "MASTERY " .. tostring(s.need))
		end
	end
end

local function addMastery(player: Player, weapon: string, amount: number)
	local data = dataOf(player)
	if not data or not table.find(Cosmetics.MasteryWeapons, weapon) then return end
	data.mastery[weapon] = (data.mastery[weapon] or 0) + amount
	player:SetAttribute("Mastery_" .. weapon, data.mastery[weapon])
	checkMasterySwords(player, data, weapon)
end

local function rollRarity(crate: Cosmetics.Crate): string
	local total = 0
	for _, r in Cosmetics.Rarities do total += crate.rates[r] or 0 end
	local pick = rng:NextNumber(0, total)
	for _, r in Cosmetics.Rarities do
		pick -= crate.rates[r] or 0
		if pick <= 0 then return r end
	end
	return "Common"
end

-- Open a crate (already paid for). Sends the reveal to the player.
local function openCrate(player: Player, data: { [string]: any }, crate: Cosmetics.Crate, index: number?)
	local rarity = rollRarity(crate)
	local pool = {}
	for _, a in Cosmetics.Armor do
		if a.rarity == rarity and not a.earn then table.insert(pool, { kind = "ARMOR", name = a.name }) end
	end
	for _, s in Swords.Skins do
		if s.rarity == rarity and s.source == "Crate" then table.insert(pool, { kind = "SWORD", name = s.name }) end
	end
	for _, e in Cosmetics.Extras do
		if e.rarity == rarity and e.earn == "Crate" then table.insert(pool, { kind = "EXTRA", name = e.name }) end
	end
	if #pool == 0 then
		add(player, "Coins", Cosmetics.Jackpot)
		notify:FireClient(player, "Reveal", "JACKPOT", rarity, "COINS", "+" .. Cosmetics.Jackpot .. " COINS", index)
		return
	end
	local item = pool[rng:NextInteger(1, #pool)]
	local owned = if item.kind == "SWORD" then ownsSword(data, item.name) else data.owned[item.name] == true
	if owned then
		local refund = math.floor(crate.price * Cosmetics.DuplicateRefund)
		add(player, "Coins", refund)
		notify:FireClient(player, "Reveal", item.name, rarity, item.kind, "Already yours: +" .. refund .. " COINS", index)
	else
		if item.kind == "SWORD" then
			grantSword(player, data, item.name)
		else
			data.owned[item.name] = true
			publishOwned(player, data)
		end
		notify:FireClient(player, "Reveal", item.name, rarity, item.kind, "NEW ITEM!", index)
	end
end

local function spin(player: Player, data: { [string]: any })
	local now = os.time()
	local free = now >= num(player, "LastFreeSpin") + Cosmetics.FreeSpinEvery
	local lucky = false
	if free then
		player:SetAttribute("LastFreeSpin", now)
		player:SetAttribute("NextFreeSpin", now + Cosmetics.FreeSpinEvery)
	elseif num(player, "LuckySpins") > 0 then
		-- (2026-11-22) a bought lucky spin: better odds for the rare prizes
		add(player, "LuckySpins", -1)
		lucky = true
	elseif num(player, "Gems") >= Cosmetics.SpinCost then
		add(player, "Gems", -Cosmetics.SpinCost)
	else
		notify:FireClient(player, "ShopNo", "GEMS")
		return
	end
	local function weight(p: Cosmetics.Prize): number
		return p.weight * (if lucky then (Cosmetics.LuckyBoost[p.kind] or 1) else 1)
	end
	local total = 0
	for _, p in Cosmetics.Spin do total += weight(p) end
	local pick, slot = rng:NextNumber(0, total), 1
	for i, p in Cosmetics.Spin do
		pick -= weight(p)
		if pick <= 0 then slot = i break end
	end
	local prize = Cosmetics.Spin[slot]
	local text = prize.label
	if prize.kind == "Coins" then
		add(player, "Coins", prize.amount or 0)
		text = (prize.amount or 0) .. " COINS"
	elseif prize.kind == "Gems" then
		add(player, "Gems", prize.amount or 0)
		text = (prize.amount or 0) .. " GEMS"
	elseif prize.kind == "Armor" then
		-- an armor look you do not have yet (coins if you have them all)
		local pool = {}
		for _, a in Cosmetics.Armor do
			if not a.earn and not data.owned[a.name] then table.insert(pool, a) end
		end
		if #pool > 0 then
			local a = pool[rng:NextInteger(1, #pool)]
			data.owned[a.name] = true
			publishOwned(player, data)
			text = a.name:upper() .. " ARMOR"
		else
			add(player, "Coins", 300)
			text = "300 COINS"
		end
	elseif prize.kind == "Crate" then
		text = "A WOOD CRATE"
		task.delay(4.6, function()
			if player.Parent then openCrate(player, data, Cosmetics.Crates[1], 1) end
		end)
	end
	notify:FireClient(player, "Spin", slot, text, free or lucky)
end

local function claimDaily(player: Player, data: { [string]: any })
	local day, at = dailyState(data)
	if os.time() < at then return end
	local reward = Cosmetics.Daily[day]
	data.daily.day = day
	data.daily.last = os.time()
	local text = reward.label
	if reward.kind == "Coins" then
		add(player, "Coins", reward.amount or 0)
		text = (reward.amount or 0) .. " COINS"
	elseif reward.kind == "Gems" then
		add(player, "Gems", reward.amount or 0)
		text = (reward.amount or 0) .. " GEMS"
	elseif reward.kind == "Skin" then
		-- a daily-only weapon skin; already owned (second time round) = coins instead
		local name = reward.skin or ""
		if grantSword(player, data, name) then
			text = name:upper()
			notify:FireClient(player, "Daily", day, "Skin", 0, text, name)
			publishDaily(player, data)
			return
		end
		add(player, "Coins", reward.instead or 0)
		publishDaily(player, data)
		notify:FireClient(player, "Daily", day, "Coins", reward.instead or 0, (reward.instead or 0) .. " COINS")
		return
	elseif reward.kind == "Crate" then
		local crate = Cosmetics.Crates[reward.crate or 1]
		text = crate.name:upper()
		task.delay(1.6, function()
			if player.Parent then openCrate(player, data, crate, reward.crate or 1) end
		end)
	end
	publishDaily(player, data)
	notify:FireClient(player, "Daily", day, reward.kind, reward.amount or 0, text)
end

local function onShop(player: Player, action: string, value: any)
	local data = dataOf(player)
	if not data then return end
	if action == "Crate" then
		local crate = Cosmetics.Crates[value]
		if not crate then return end
		if num(player, "Coins") < crate.price then
			notify:FireClient(player, "ShopNo", "COINS")
			return
		end
		add(player, "Coins", -crate.price)
		openCrate(player, data, crate, value)
	elseif action == "CrateGems" then
		-- the same crate for gems
		local crate = Cosmetics.Crates[value]
		if not crate then return end
		if num(player, "Gems") < crate.gems then
			notify:FireClient(player, "ShopNo", "GEMS")
			return
		end
		add(player, "Gems", -crate.gems)
		openCrate(player, data, crate, value)
	elseif action == "Daily" then
		claimDaily(player, data)
	elseif action == "Spin" then
		spin(player, data)
	elseif action == "Equip" then
		if type(value) == "string" and data.owned[value] and Cosmetics.ArmorByName(value) then player:SetAttribute("Armor", value) end
	elseif action == "EquipExtra" then
		-- wear an owned extra in its slot; the same one again takes it off
		local e = if type(value) == "string" then Cosmetics.ExtraByName(value) else nil
		if e and data.owned[e.name] then
			local attr = "Wear" .. e.slot
			player:SetAttribute(attr, if player:GetAttribute(attr) == e.name then "" else e.name)
		end
	elseif action == "EquipTitle" then
		-- wear an earned title ("" takes it off); the server checks it is really earned
		if value == "" then
			player:SetAttribute("Title", "")
		else
			local t = if type(value) == "string" then Titles.ByName(value) else nil
			if t and Titles.Has(player, t) then player:SetAttribute("Title", t.name) end
		end
	elseif action == "EquipSword" then
		local s = if type(value) == "string" then Swords.Skin(value) else nil
		if s and ownsSword(data, s.name) then
			data.swordSkin[s.type] = s.name
			player:SetAttribute("SwordSkin_" .. s.type, s.name)
			local character = player.Character
			if character then character:SetAttribute("Skin_" .. s.type, s.name) end
		end
	elseif action == "Setting" and type(value) == "table" then
		local key, v = value[1], value[2]
		local kind = SETTINGS[key]
		if kind and type(v) == kind then
			if kind == "number" then v = math.clamp(v, 0, 1) end
			data.settings[key] = v
			player:SetAttribute("Set" .. key, v)
		end
	end
end

local function watch(player: Player)
	-- the last counts seen; loading saved numbers is not "earning" them, so ready() resets these
	local last = { Wins = num(player, "Wins"), Top3 = num(player, "Top3"), Matches = num(player, "Matches") }
	local isReady = false
	local function ready()
		local data = dataOf(player)
		if not data or isReady then return end
		isReady = true
		for k in last do last[k] = num(player, k) end
		publishAll(player, data)
		checkEarned(player)
		task.spawn(checkPasses, player)
	end
	player:GetAttributeChangedSignal("DataLoaded"):Connect(ready)
	-- (2026-11-22) the real profile replaced a temporary one (SaveService): show its owned items, armor and skins
	player:GetAttributeChangedSignal("SaveSwap"):Connect(function()
		local data = dataOf(player)
		if isReady and data and player:GetAttribute("SaveSwap") == nil then
			for k in last do last[k] = num(player, k) end
			publishAll(player, data)
			checkEarned(player)
		end
	end)
	ready()
	-- gems for wins and top 3, earned armor, mastery for each match played
	for name, gems in { Wins = Cosmetics.GemsForWin, Top3 = Cosmetics.GemsForTop3 } do
		player:GetAttributeChangedSignal(name):Connect(function()
			local now = num(player, name)
			-- (2026-11-22) a temporary profile being swapped for the real one: counts jump, nothing was earned
			if player:GetAttribute("SaveSwap") then last[name] = now return end
			if isReady and now > last[name] then add(player, "Gems", gems * (now - last[name])) end
			last[name] = now
			checkEarned(player)
		end)
	end
	player:GetAttributeChangedSignal("XP"):Connect(function() checkEarned(player) end)
	player:GetAttributeChangedSignal("Matches"):Connect(function()
		local now = num(player, "Matches")
		if player:GetAttribute("SaveSwap") then last.Matches = now return end
		if isReady and now > last.Matches then
			add(player, "Gems", Cosmetics.GemsForMatch * (now - last.Matches))
			for _, w in { player:GetAttribute("Primary"), player:GetAttribute("Secondary") } do
				if type(w) == "string" then addMastery(player, w, Cosmetics.MasteryForMatch) end
			end
		end
		last.Matches = now
	end)
end

-- Robux packs (Swords.Packs). Granted once per receipt, recorded in the profile; NotProcessedYet while the
-- profile is not loaded, so Roblox asks again later.
local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end
	-- a temporary profile (SaveService: slow load) is never saved: Roblox asks again later
	if player:GetAttribute("SaveTemp") then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local data = dataOf(player)
	if not data then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local id = tostring(receipt.PurchaseId)
	if data.receipts[id] then return Enum.ProductPurchaseDecision.PurchaseGranted end
	-- (2026-11-22) lucky spins and gem packs
	local spins = Cosmetics.Robux.Spins[receipt.ProductId]
	local gems = Cosmetics.Robux.Gems[receipt.ProductId]
	if spins or gems then
		if spins then add(player, "LuckySpins", spins) end
		if gems then add(player, "Gems", gems) end
		data.receipts[id] = true
		notify:FireClient(player, "RobuxBought", if spins then "Spins" else "Gems", spins or gems)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local pack
	for _, p in Swords.Packs do
		if p.productId ~= 0 and p.productId == receipt.ProductId then pack = p end
	end
	if not pack then return Enum.ProductPurchaseDecision.NotProcessedYet end
	for _, name in pack.swords do grantSword(player, data, name) end
	if pack.coins then add(player, "Coins", pack.coins) end
	if pack.gems then add(player, "Gems", pack.gems) end
	data.receipts[id] = true
	notify:FireClient(player, "PackBought", pack.key)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- PASSES (2026-11-22): attributes PassVIP (1/0, the VIP title reads it) and Pass2xCoins (MatchService doubles match
-- coins). VIP gives Cosmetics.Robux.VipDailyGems once a day (saved day number VipGemsDay).
local function vipGems(player: Player)
	if num(player, "PassVIP") < 1 or not dataOf(player) then return end
	local today = os.time() // 86400
	if num(player, "VipGemsDay") >= today then return end
	player:SetAttribute("VipGemsDay", today)
	add(player, "Gems", Cosmetics.Robux.VipDailyGems)
	notify:FireClient(player, "VipGems", Cosmetics.Robux.VipDailyGems)
end
local function setPass(player: Player, passId: number, owns: boolean)
	if passId == Cosmetics.Robux.VipPass then
		player:SetAttribute("PassVIP", if owns then 1 else 0)
		if owns then vipGems(player) end
		checkEarned(player)
	elseif passId == Cosmetics.Robux.CoinsPass then
		player:SetAttribute("Pass2xCoins", owns)
	end
end
checkPasses = function(player: Player)
	for _, passId in { Cosmetics.Robux.VipPass, Cosmetics.Robux.CoinsPass } do
		local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
		if ok then setPass(player, passId, owns == true) end
	end
end

-- ADMIN helpers (AdminService checks the owner before calling these)
function EconomyService.Publish(player: Player)
	local data = dataOf(player)
	if data then
		publishAll(player, data)
		checkEarned(player)
	end
end
function EconomyService.CheckMastery(player: Player, weapon: string)
	local data = dataOf(player)
	if data then checkMasterySwords(player, data, weapon) end
end
-- (2026-11-21) admin "daily": the daily reward can be claimed now, on day `day` (1..7) or the day it is on
function EconomyService.DailyNow(player: Player, day: number?): boolean
	local data = dataOf(player)
	if not data then return false end
	local d = data.daily or { day = 0, last = 0 }
	data.daily = d
	if day then d.day = (math.clamp(math.floor(day), 1, #Cosmetics.Daily) - 1) end
	d.last = if d.day > 0 or day then os.time() - Cosmetics.DailyEvery - 1 else 0
	publishDaily(player, data)
	return true
end
function EconomyService.OpenFree(player: Player, n: number): boolean
	local data = dataOf(player)
	local crate = Cosmetics.Crates[n]
	if not data or not crate then return false end
	openCrate(player, data, crate)
	return true
end

function EconomyService.Init()
	notify = Remotes.Get("Notify")
end

function EconomyService.Start()
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do task.spawn(watch, p) end
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
		if bought then
			setPass(player, passId, true)
			notify:FireClient(player, "PassBought", passId)
		end
	end)
	-- knockouts give mastery to the weapon the knocker held
	FighterService.Died:Connect(function(_victim: FighterService.Fighter, killer: FighterService.Fighter?)
		if killer and killer.player then addMastery(killer.player, killer.weapon, Cosmetics.MasteryForKnockout) end
	end)
	RemoteGuard.Bind(Remotes.Get("Shop"), {
		perSecond = 3, burst = 4,
		validate = function(_player, action) return RemoteGuard.IsString(action, 12) end,
		handler = function(player: Player, ...: any)
			-- nothing bought on a temporary profile (SaveService: slow load) would be kept
			if player:GetAttribute("SaveTemp") then
				notify:FireClient(player, "Announce", "Your progress is still loading. Try again in a moment!")
				return
			end
			return onShop(player, ...)
		end,
	})
end

return EconomyService
