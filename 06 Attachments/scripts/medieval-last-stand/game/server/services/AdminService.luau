--!strict
-- AdminService (SERVER): the owner's admin commands (2026-11-19), built from the owner's earlier panels (Shear the
-- Sheep, Alexandria) so it has everything from the start. Only the accounts in Config.Admins (and anyone in Studio)
-- get the player attribute IsAdmin, and the server checks the user id again on EVERY action, so a client can never
-- use it by faking the attribute. Every action is logged (server output and DataStore MLS_AdminLog).
-- A player touched by any admin action gets AdminTouched: their numbers never go on the public Wins / Level boards.
-- Remotes: Admin(action, targetUserId, a, b) client -> server; AdminData(kind, data) server -> client
--   kinds: "Done" text, "Info" text, "Logs" rows, "Servers" rows, "Fly" on, "Noclip" on, "Spectate" userId.
-- Actions (the panel and the "/a" chat command use the same ids):
--   PLAYER  info coins gems spins pass xp level wins allswords sword takesword allarmor mastery maxmastery freespin daily crate
--           weapon items heal kill god tpto bring spectate reset kick ban unban
--   ME      fly noclip speed jump unstuck
--   MATCH   start end scale skip zone drop bots clearbots freezebots botskill botlooks botlist
--   SERVER  announce global servers join logs shutdown
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local Swords = require(Shared.Swords)
local Remotes = require(Shared.Remotes)
local RemoteGuard = require(ServerScriptService.Lib.RemoteGuard)
local FighterService = require(script.Parent.FighterService)
local SaveService = require(script.Parent.SaveService)
local EconomyService = require(script.Parent.EconomyService)
local MatchService = require(script.Parent.MatchService)
local MovementService = require(script.Parent.MovementService)
local LootService = require(script.Parent.LootService)
local SupplyDropService = require(script.Parent.SupplyDropService)
local BotService = require(script.Parent.BotService)

local AdminService = {}

type Action = (admin: Player, target: Player?, a: any, b: any) -> string?
local actions: { [string]: Action } = {}
local QUIET = { info = true, servers = true, logs = true, spectate = true, botlist = true } -- change nothing: not logged, no AdminTouched
local TOPIC = "MLSAdmin"
local LOG_MAX = 100
local log: { { at: number, text: string } } = {}
local logStore: any = nil
local pendingLog: { { at: number, text: string } } = {}
local serverMap: any = nil
local dataRemote: RemoteEvent
local notify: RemoteEvent

local function isAdmin(player: Player): boolean
	return table.find(Config.Admins, player.UserId) ~= nil or RunService:IsStudio()
end

local function reply(player: Player, kind: string, data: any)
	dataRemote:FireClient(player, kind, data)
end

local function note(admin: Player, text: string)
	local row = { at = os.time(), text = admin.Name .. ": " .. text }
	table.insert(log, 1, row)
	if #log > LOG_MAX then table.remove(log) end
	print("[Admin] " .. row.text)
	table.insert(pendingLog, row)
end

-- the saved log is written in one go every 20 s (and when the server closes), not once per click:
-- clicking fast would fill the DataStore queue
local function flushLog()
	if not logStore or #pendingLog == 0 then return end
	local rows = pendingLog
	pendingLog = {}
	pcall(function()
		logStore:UpdateAsync("Log", function(old: any)
			local list = if type(old) == "table" then old else {}
			for _, row in rows do table.insert(list, 1, row) end
			while #list > LOG_MAX do table.remove(list) end
			return list
		end)
	end)
end

local function num(v: any, default: number): number
	local n = tonumber(v)
	return if n then n else default
end

local function attr(p: Player, name: string): number
	return (p:GetAttribute(name) :: number?) or 0
end

local function add(p: Player, name: string, amount: number)
	p:SetAttribute(name, math.max(0, attr(p, name) + amount))
end

local function dataOf(p: Player): { [string]: any }?
	if p:GetAttribute("DataLoaded") ~= true then return nil end
	return SaveService.Get(p)
end

local function rootOf(p: Player): BasePart?
	local ch = p.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- total XP needed to be at the start of `level`
local function xpForLevel(level: number): number
	local xp = 0
	for l = 1, level - 1 do xp += 100 + 50 * (l - 1) end
	return xp
end

-- find a weapon or skin name however it was typed ("great sword" -> Greatsword)
local function match(list: { string }, text: string): string?
	local t = text:lower():gsub("%s", "")
	for _, n in list do
		if n:lower():gsub("%s", "") == t then return n end
	end
	for _, n in list do
		if n:lower():gsub("%s", ""):find(t, 1, true) then return n end
	end
	return nil
end

local function skinNames(): { string }
	local list = {}
	for _, s in Swords.Skins do table.insert(list, s.name) end
	return list
end

------------------------------------------------------------------------------------------------
-- PLAYER
------------------------------------------------------------------------------------------------
actions.info = function(_admin, t)
	if not t then return "Pick a player" end
	local level = Config.LevelFor(attr(t, "XP"))
	local owned = 0
	for _ in string.gmatch((t:GetAttribute("OwnedSwords") :: string?) or "", "[^,]+") do owned += 1 end
	local f = FighterService.FromPlayer(t)
	return string.format("%s (%d) | level %d, %d XP | %d coins, %d gems | %d wins, %d kills, %d matches | %s + %s | %d/%d swords | %s%s%s",
		t.Name, t.UserId, level, attr(t, "XP"), attr(t, "Coins"), attr(t, "Gems"), attr(t, "Wins"), attr(t, "Kills"), attr(t, "Matches"),
		tostring(t:GetAttribute("Primary")), tostring(t:GetAttribute("Secondary")), owned, #Swords.Skins,
		if f and f.inMatch then "in match" else "in lobby", if t:GetAttribute("AdminGod") then ", god" else "",
		if t:GetAttribute("AdminTouched") then ", admin-touched" else "")
end
actions.coins = function(_admin, t, a)
	if not t then return "Pick a player" end
	local n = num(a, 1000)
	add(t, "Coins", n)
	return (if n >= 0 then "+" else "") .. n .. " coins to " .. t.Name
end
actions.gems = function(_admin, t, a)
	if not t then return "Pick a player" end
	local n = num(a, 100)
	add(t, "Gems", n)
	return (if n >= 0 then "+" else "") .. n .. " gems to " .. t.Name
end
-- (2026-11-22) Robux items without paying: lucky spins, and a pass turned on/off for this session (vip / coins)
actions.spins = function(_admin, t, a)
	if not t then return "Pick a player" end
	local n = num(a, 5)
	add(t, "LuckySpins", n)
	return (if n >= 0 then "+" else "") .. n .. " lucky spins to " .. t.Name
end
actions.pass = function(_admin, t, a)
	if not t then return "Pick a player" end
	local which = string.lower(tostring(a or "vip"))
	if which == "coins" or which == "2x" then
		local on = t:GetAttribute("Pass2xCoins") ~= true
		t:SetAttribute("Pass2xCoins", on)
		return "2x Coins " .. (if on then "ON" else "OFF") .. " for " .. t.Name .. " (this session)"
	end
	local on = t:GetAttribute("PassVIP") ~= 1
	t:SetAttribute("PassVIP", if on then 1 else 0)
	return "VIP " .. (if on then "ON" else "OFF") .. " for " .. t.Name .. " (this session)"
end
actions.xp = function(_admin, t, a)
	if not t then return "Pick a player" end
	local n = num(a, 500)
	add(t, "XP", n)
	return "+" .. n .. " XP to " .. t.Name .. " (level " .. Config.LevelFor(attr(t, "XP")) .. ")"
end
actions.level = function(_admin, t, a)
	if not t then return "Pick a player" end
	local level = math.clamp(math.floor(num(a, 15)), 1, 200)
	t:SetAttribute("XP", xpForLevel(level))
	return t.Name .. " is level " .. level .. " (every weapon up to it unlocked)"
end
actions.wins = function(_admin, t, a)
	if not t then return "Pick a player" end
	local n = num(a, 1)
	add(t, "Wins", n)
	return "+" .. n .. " wins to " .. t.Name
end
actions.allswords = function(_admin, t)
	if not t then return "Pick a player" end
	local data = dataOf(t)
	if not data then return "Still loading" end
	for _, s in Swords.Skins do data.swords[s.name] = true end
	EconomyService.Publish(t)
	return t.Name .. " owns all " .. #Swords.Skins .. " swords"
end
actions.sword = function(_admin, t, a)
	if not t then return "Pick a player" end
	local data = dataOf(t)
	if not data then return "Still loading" end
	local name = match(skinNames(), tostring(a or ""))
	if not name then return "No sword called " .. tostring(a) end
	data.swords[name] = true
	EconomyService.Publish(t)
	return t.Name .. " got " .. name
end
actions.takesword = function(_admin, t, a)
	if not t then return "Pick a player" end
	local data = dataOf(t)
	if not data then return "Still loading" end
	local text = tostring(a or "")
	if text:lower() == "all" then
		table.clear(data.swords)
		table.clear(data.swordSkin)
		EconomyService.Publish(t)
		return "Took every sword from " .. t.Name .. " (defaults stay)"
	end
	local name = match(skinNames(), text)
	if not name then return "No sword called " .. text end
	data.swords[name] = nil
	local s = Swords.Skin(name)
	if s and data.swordSkin[s.type] == name then data.swordSkin[s.type] = nil end
	EconomyService.Publish(t)
	return "Took " .. name .. " from " .. t.Name
end
actions.allarmor = function(_admin, t)
	if not t then return "Pick a player" end
	local data = dataOf(t)
	if not data then return "Still loading" end
	for _, ar in Cosmetics.Armor do data.owned[ar.name] = true end
	for _, e in Cosmetics.Extras do data.owned[e.name] = true end -- helmets, cape, back banner, belt
	EconomyService.Publish(t)
	return t.Name .. " owns every armor and extra"
end
actions.mastery = function(_admin, t, a, b)
	if not t then return "Pick a player" end
	local data = dataOf(t)
	if not data then return "Still loading" end
	local amount = num(b, 1000)
	local text = tostring(a or "all")
	local list = if text:lower() == "all" or text == "" then Cosmetics.MasteryWeapons else { match(Cosmetics.MasteryWeapons, text) }
	if #list == 0 then return "No weapon called " .. text end
	for _, w in list do
		data.mastery[w] = math.max(0, (data.mastery[w] or 0) + amount)
		t:SetAttribute("Mastery_" .. w, data.mastery[w])
		EconomyService.CheckMastery(t, w)
	end
	return "+" .. amount .. " mastery XP (" .. (if #list > 1 then "all weapons" else list[1]) .. ") to " .. t.Name
end
actions.maxmastery = function(_admin, t)
	if not t then return "Pick a player" end
	local data = dataOf(t)
	if not data then return "Still loading" end
	local total = 0
	for _, need in Cosmetics.MasteryNeed do total += need end
	for _, w in Cosmetics.MasteryWeapons do
		data.mastery[w] = total
		t:SetAttribute("Mastery_" .. w, total)
		EconomyService.CheckMastery(t, w)
	end
	return "Max mastery (+10%) on every weapon for " .. t.Name
end
actions.freespin = function(_admin, t)
	if not t then return "Pick a player" end
	t:SetAttribute("LastFreeSpin", 0)
	t:SetAttribute("NextFreeSpin", 0)
	return t.Name .. " has a free spin"
end
actions.daily = function(_admin, t, a)
	if not t then return "Pick a player" end
	local day = tonumber(a)
	if day and day < 1 then day = nil end -- an empty box sends 0: the next day
	if not EconomyService.DailyNow(t, day) then return "Still loading" end
	return t.Name .. " can claim the daily reward now" .. (if day then " (day " .. math.clamp(math.floor(day), 1, 7) .. ")" else "")
end
actions.crate = function(_admin, t, a)
	if not t then return "Pick a player" end
	local n = math.clamp(math.floor(num(a, 3)), 1, 3)
	if not EconomyService.OpenFree(t, n) then return "Still loading" end
	return "Opened a free " .. Cosmetics.Crates[n].name .. " for " .. t.Name
end
actions.weapon = function(_admin, t, a)
	if not t then return "Pick a player" end
	local f = FighterService.FromPlayer(t)
	if not f then return "No character" end
	local all = {}
	for k in Config.Weapons do table.insert(all, k) end
	for k in Config.Ranged do table.insert(all, k) end
	local w = match(all, tostring(a or "Greatsword"))
	if not w or Config.Shields[w] then return "No weapon called " .. tostring(a) end
	FighterService.GiveFloorWeapon(f, w)
	return t.Name .. " holds a " .. w .. " (slot 3)"
end
actions.items = function(_admin, t)
	if not t then return "Pick a player" end
	local f = FighterService.FromPlayer(t)
	if not f then return "No character" end
	-- the best backpack first, then fill the bag
	FighterService.GiveBackpack(f, #Config.PackSlots)
	local maxP, maxB = FighterService.BagSize(f)
	for _ = 1, maxP do FighterService.AddItem(f, "Potion") end
	for _ = 1, maxB do FighterService.AddItem(f, "Bandage") end
	return "Backpack II and a full bag for " .. t.Name
end
actions.heal = function(_admin, t)
	if not t then return "Pick a player" end
	local f = FighterService.FromPlayer(t)
	if not f then return "No character" end
	FighterService.Heal(f, f.humanoid.MaxHealth)
	return "Healed " .. t.Name
end
actions.kill = function(admin, t)
	if not t then return "Pick a player" end
	local f = FighterService.FromPlayer(t)
	if not f or not f.alive then return "Not alive" end
	if f.inMatch then
		FighterService.Eliminate(f, FighterService.FromPlayer(admin))
	else
		f.humanoid.Health = 0
	end
	return "Knocked out " .. t.Name
end
actions.god = function(_admin, t)
	if not t then return "Pick a player" end
	local on = t:GetAttribute("AdminGod") ~= true
	t:SetAttribute("AdminGod", on)
	return "God mode " .. (if on then "ON" else "OFF") .. " for " .. t.Name
end
actions.tpto = function(admin, t)
	local from, to = rootOf(admin), if t then rootOf(t) else nil
	if not (from and to) then return "No character" end
	MovementService.Allow(admin, 2)
	local body = from.Parent :: Model
	body:PivotTo(to.CFrame * CFrame.new(0, 0, 4))
	return "Went to " .. (t :: Player).Name
end
actions.bring = function(admin, t)
	local from, to = if t then rootOf(t) else nil, rootOf(admin)
	if not (from and to and t) then return "No character" end
	MovementService.Allow(t, 2)
	local body = from.Parent :: Model
	body:PivotTo(to.CFrame * CFrame.new(0, 0, -4))
	return "Brought " .. t.Name
end
actions.spectate = function(admin, t)
	reply(admin, "Spectate", if t and t ~= admin then t.UserId else 0)
	return if t and t ~= admin then "Watching " .. t.Name else "Back to you"
end
actions.reset = function(_admin, t, a)
	if not t then return "Pick a player" end
	if tostring(a or ""):upper() ~= "RESET" then return "Type RESET in the text box to confirm" end
	local data = dataOf(t)
	if not data then return "Still loading" end
	for k, v in pairs(SaveService.Template()) do
		data[k] = if type(v) == "table" then table.clone(v) else v
	end
	t:Kick("Your progress was reset by the game owner. Please rejoin!")
	return "Reset " .. t.Name .. " (they were sent out so it loads fresh)"
end
actions.kick = function(_admin, t, a)
	if not t then return "Pick a player" end
	if isAdmin(t) then return "Admins cannot be kicked here" end
	local reason = tostring(a or "")
	t:Kick(if reason ~= "" then reason else "Kicked by the game owner")
	return "Kicked " .. t.Name
end
-- ban: a = days (0 or empty = forever), b = reason. Uses Roblox's ban list (works across every server).
actions.ban = function(_admin, t, a, b)
	if not t then return "Pick a player" end
	if isAdmin(t) then return "Admins cannot be banned" end
	local days = num(a, 0)
	local ok, err = pcall(function()
		Players:BanAsync({
			UserIds = { t.UserId },
			Duration = if days > 0 then math.floor(days * 86400) else -1,
			DisplayReason = if b and tostring(b) ~= "" then tostring(b) else "Banned by the game owner",
			PrivateReason = "Admin panel",
			ApplyToUniverse = true,
		})
	end)
	return if ok then ("Banned " .. t.Name .. (if days > 0 then " for " .. days .. " days" else " forever")) else ("Ban failed: " .. tostring(err))
end
-- unban by user id (a) or the chosen player's id
actions.unban = function(_admin, t, a)
	local id = tonumber(a) or (if t then t.UserId else nil)
	if not id then return "Type a user id in the text box" end
	local ok, err = pcall(function()
		Players:UnbanAsync({ UserIds = { id }, ApplyToUniverse = true })
	end)
	return if ok then "Unbanned " .. id else "Unban failed: " .. tostring(err)
end

------------------------------------------------------------------------------------------------
-- ME
------------------------------------------------------------------------------------------------
local function moveFlag(admin: Player)
	local fly = admin:GetAttribute("AdminFly") == true
	local clip = admin:GetAttribute("AdminNoclip") == true
	local fast = attr(admin, "AdminSpeed") > 0
	admin:SetAttribute("AdminMove", fly or clip or fast) -- the anti-cheat leaves this player alone
end
actions.fly = function(admin)
	local on = admin:GetAttribute("AdminFly") ~= true
	admin:SetAttribute("AdminFly", on)
	moveFlag(admin)
	reply(admin, "Fly", on)
	return "Fly " .. (if on then "ON (WASD, Space up, Ctrl down)" else "OFF")
end
actions.noclip = function(admin)
	local on = admin:GetAttribute("AdminNoclip") ~= true
	admin:SetAttribute("AdminNoclip", on)
	moveFlag(admin)
	reply(admin, "Noclip", on)
	return "Noclip " .. (if on then "ON" else "OFF")
end
actions.speed = function(admin, _t, a)
	local n = math.clamp(num(a, 50), 0, 300)
	admin:SetAttribute("AdminSpeed", if n == Config.WalkSpeed or n == 0 then 0 else n)
	moveFlag(admin)
	local ch = admin.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = if n == 0 then Config.WalkSpeed else n end
	return "Walk speed " .. (if n == 0 then "normal" else tostring(n))
end
actions.jump = function(admin, _t, a)
	local n = math.clamp(num(a, 30), 0, 200)
	local ch = admin.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then hum.JumpHeight = if n == 0 then Config.JumpHeight else n end
	return "Jump height " .. (if n == 0 then "normal" else tostring(n))
end
actions.unstuck = function(admin)
	local ch = admin.Character
	if not ch then return "No character" end
	MovementService.Allow(admin, 2)
	MatchService.ToLobby(ch)
	return "Back in the lobby"
end

------------------------------------------------------------------------------------------------
-- MATCH
------------------------------------------------------------------------------------------------
actions.start = function()
	MatchService.AdminStart()
	return "Match starting now"
end
actions["end"] = function()
	if not MatchService.AdminEnd() then return "No match is being played" end
	return "Match ended"
end
actions.scale = function(_admin, _t, a)
	local n = math.clamp(num(a, 4), 0.25, 20)
	MatchService.AdminScale(n)
	return "Match clock x" .. n
end
actions.skip = function(_admin, _t, a)
	local s = math.max(0, num(a, 60))
	MatchService.AdminSkip(s)
	return "Match clock +" .. s .. " s"
end
actions.zone = function()
	local at = MatchService.AdminNextZone()
	return if at then ("Next zone closing (clock at " .. at .. " s)") else "No match is being played"
end
actions.drop = function()
	if not SupplyDropService.AdminLaunch() then return "No match is being played" end
	return "Supply drop on its way"
end
actions.bots = function(_admin, _t, a, b)
	local n = math.clamp(math.floor(num(a, 4)), 1, 20)
	-- "/a bots 3 good": a skill for these bots (else the BOT SKILL setting, else the mix)
	local skill = if type(b) == "string" and b ~= "" then match({ "Easy", "Decent", "Good" }, b) else nil
	local made = MatchService.AdminBots(n, skill)
	return if made > 0 then ("Added " .. made .. " bots") else "Bots join a running match only"
end
-- BOT SKILL: every bot made from now on has this skill ("easy", "decent", "good"; "mix" = the normal mix)
actions.botskill = function(_admin, _t, a)
	local text = if type(a) == "string" then a else ""
	if text == "" or text:lower() == "mix" then
		BotService.SkillOverride = nil
		return "New bots: the normal skill mix"
	end
	local skill = match({ "Easy", "Decent", "Good" }, text)
	if not skill then return "Type easy, decent, good or mix" end
	BotService.SkillOverride = skill
	return "New bots: all " .. skill
end
-- BOT LOOKS: friends' avatars on bots on / off (off = made-up looks), from the next bodies made
actions.botlooks = function()
	local on = workspace:GetAttribute("BotFriendLooksOff") == true
	workspace:SetAttribute("BotFriendLooksOff", not on)
	BotService.SetFriendLooks(on)
	return if on then "Bots wear friends' avatars" else "Bots wear made-up looks"
end
-- BOT LIST: every bot's skill, personality, health, weapon and what it is doing
actions.botlist = function()
	return BotService.Describe()
end
actions.clearbots = function()
	return "Removed " .. MatchService.AdminClearBots() .. " bots"
end
actions.freezebots = function()
	local folder = workspace:FindFirstChild("Bots")
	if not folder then return "No bots" end
	local on = folder:GetAttribute("Frozen") ~= true
	folder:SetAttribute("Frozen", on)
	for _, b in folder:GetChildren() do
		local r = b:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") then r.Anchored = on end
	end
	return "Bots " .. (if on then "frozen" else "free")
end

------------------------------------------------------------------------------------------------
-- SERVER
------------------------------------------------------------------------------------------------
local function announceHere(text: string)
	notify:FireAllClients("Announce", text)
end
actions.announce = function(_admin, _t, a)
	local text = tostring(a or "")
	if text == "" then return "Type the message in the text box" end
	announceHere(text:sub(1, 120))
	return "Announced here"
end
actions.global = function(_admin, _t, a)
	local text = tostring(a or "")
	if text == "" then return "Type the message in the text box" end
	local ok = pcall(function() MessagingService:PublishAsync(TOPIC, { kind = "announce", text = text:sub(1, 120) }) end)
	if not ok then announceHere(text:sub(1, 120)) end
	return if ok then "Announced in every server" else "Announced here (other servers need a live game)"
end
actions.logs = function(admin)
	flushLog()
	local rows = log
	if logStore then
		local ok, saved = pcall(function() return logStore:GetAsync("Log") end)
		if ok and type(saved) == "table" and #saved >= #rows then rows = saved end
	end
	reply(admin, "Logs", rows)
	return #rows .. " log lines"
end
actions.servers = function(admin)
	local rows = {}
	if serverMap then
		local ok, items = pcall(function() return serverMap:GetRangeAsync(Enum.SortDirection.Ascending, 50) end)
		if ok and items then
			for _, it in items do
				local v = it.value
				if type(v) == "table" then
					table.insert(rows, { id = it.key, players = v.players or 0, state = v.state or "?", here = it.key == game.JobId })
				end
			end
		end
	end
	if #rows == 0 then
		table.insert(rows, { id = game.JobId, players = #Players:GetPlayers(), state = tostring(ReplicatedStorage.Match:GetAttribute("State")), here = true })
	end
	reply(admin, "Servers", rows)
	return #rows .. " servers"
end
actions.join = function(admin, _t, a)
	local id = tostring(a or "")
	if id == "" or id == game.JobId then return "You are already here" end
	local ok, err = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, id, admin) end)
	return if ok then "Joining..." else ("Join failed: " .. tostring(err))
end
actions.shutdown = function(_admin, _t, a)
	if tostring(a or ""):upper() ~= "SHUTDOWN" then return "Type SHUTDOWN in the text box to confirm" end
	announceHere("This server is closing. Please rejoin!")
	task.delay(3, function()
		for _, p in Players:GetPlayers() do p:Kick("This server was closed by the game owner. Please rejoin!") end
	end)
	return "Closing the server in 3 s"
end

------------------------------------------------------------------------------------------------
local function run(admin: Player, action: string, targetId: any, a: any, b: any)
	local fn = actions[action]
	if not fn then
		reply(admin, "Done", "Unknown command: " .. action)
		return
	end
	local target = if type(targetId) == "number" then Players:GetPlayerByUserId(targetId) else admin
	if target == nil and type(targetId) == "number" and targetId == admin.UserId then target = admin end
	local ok, text = pcall(fn, admin, target, a, b)
	local out = if ok then (text or "Done") else ("Failed: " .. tostring(text))
	if not ok then warn("[Admin]", action, text) end
	if not QUIET[action] then
		admin:SetAttribute("AdminTouched", true)
		if target then target:SetAttribute("AdminTouched", true) end
		note(admin, action .. (if target and target ~= admin then " -> " .. target.Name else "") .. ": " .. out)
	end
	reply(admin, if action == "info" then "Info" else "Done", out)
end

function AdminService.Init()
	dataRemote = Remotes.Get("AdminData")
	notify = Remotes.Get("Notify")
	pcall(function() logStore = DataStoreService:GetDataStore("MLS_AdminLog") end)
	pcall(function() serverMap = MemoryStoreService:GetSortedMap("MLS_Servers") end)
end

function AdminService.Start()
	local function join(p: Player)
		if isAdmin(p) then p:SetAttribute("IsAdmin", true) end
	end
	Players.PlayerAdded:Connect(join)
	for _, p in Players:GetPlayers() do join(p) end
	-- god mode, admin walk speed: keep them through respawns
	Players.PlayerAdded:Connect(function(p)
		p.CharacterAdded:Connect(function(ch)
			local hum = ch:WaitForChild("Humanoid", 10)
			local speed = attr(p, "AdminSpeed")
			if hum and hum:IsA("Humanoid") and speed > 0 then hum.WalkSpeed = speed end
		end)
	end)
	RemoteGuard.Bind(Remotes.Get("Admin"), {
		perSecond = 8, burst = 8,
		validate = function(player: Player, action: any)
			-- the user id is checked here on every call: the IsAdmin attribute alone proves nothing
			return isAdmin(player) and RemoteGuard.IsString(action, 20)
		end,
		handler = function(player: Player, action: string, targetId: any, a: any, b: any)
			run(player, action, targetId, a, b)
		end,
	})
	-- other servers' global announcements
	task.spawn(function()
		pcall(function()
			MessagingService:SubscribeAsync(TOPIC, function(message)
				local d = message.Data
				if type(d) == "table" and d.kind == "announce" and type(d.text) == "string" then announceHere(d.text) end
			end)
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(20)
			flushLog()
		end
	end)
	game:BindToClose(flushLog)
	-- this server on the server list (for SERVERS / JOIN), every 45 s
	task.spawn(function()
		while true do
			if serverMap and game.JobId ~= "" then
				pcall(function()
					serverMap:SetAsync(game.JobId, { players = #Players:GetPlayers(), state = tostring(ReplicatedStorage.Match:GetAttribute("State")) }, 120)
				end)
			end
			task.wait(45)
		end
	end)
end

return AdminService
