--!strict
-- ProgressionServer: gems, perks, the class roll, badges, daily and group rewards, the run list, settings. Runs in both places.
-- Profiles use DataService (session locked). Studio has no API access here, so it falls back to a memory store.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local BadgeService = game:GetService("BadgeService")
local DataStoreService = game:GetService("DataStoreService")
local GroupService = game:GetService("GroupService")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Stats = require(Shared:WaitForChild("Stats"))
local Lib = ServerScriptService:WaitForChild("Lib")
local DataService = require(Lib:WaitForChild("DataService"))
local RemoteGuard = require(Lib:WaitForChild("RemoteGuard"))

local Progression = {}

local TEMPLATE = {
	gems = 0,
	perks = {} :: { [string]: number },
	class = "", -- a new player rolls one free on first load. Always the class in the slot in use.
	pity = 0, -- spins since the last Rare or better
	classStore = "", -- the old copy-style safe slot (retired 2026-11-09: it let one class sit in both places); read once into slots
	slots = {} :: { string }, -- owner, 2026-11-09: slot 1 free, slot 2 with the Extra Class Slot pass; "" is empty
	activeSlot = 1, -- the slot whose class you play with; a spin changes only this slot
	badges = {} :: { [string]: boolean },
	woolBook = {} :: { [string]: boolean },
	sheepBook = {} :: { [string]: boolean },
	runs = {} :: { any }, -- unfinished runs, newest first: { id, field, pct, at, code, leader }
	cosmetics = {} :: { [string]: boolean }, -- the old Robux packs (none were ever sold); kept so old saves load
	owned = {} :: { [string]: boolean }, -- cosmetics bought in the Cosmetic Shop, "Category:Id"
	looks = {} :: { [string]: string },
	luckySpins = 0, -- Lucky Spins bought with Robux: free class spins with extra luck
	wagons = {} :: { [string]: boolean },
	boosts = { CoinBoost = 0, ShearBoost = 0 },
	stats = { sheep = 0, wool = 0, coins = 0, wins = 0, best = 0 },
	daily = { day = 0, last = 0 },
	groupClaimed = false,
	tutorial = false,
	tutorialStarted = false, -- a tutorial was begun once, so later runs may skip it
	introSeen = false, -- the opening cutscene has played to its end
	introStarted = false, -- it began once, so it can be skipped
	epoch = 0, -- bumped by the admin's Reset Everyone
	onboard = 0, -- the last onboarding funnel step logged for this player (AnalyticsServer)
	settings = { music = 0.7, sfx = 0.9, shake = true, low = false },
	receipts = {} :: { string },
}

local memory: { [string]: any } = {}
local MemoryStore = {}
function MemoryStore.UpdateAsync(_: any, key: string, fn: (any) -> any)
	local v = fn(memory[key])
	if v ~= nil then memory[key] = v end
	return v
end

local service: any
local profiles: { [Player]: any } = {}
Progression.Passes = {} :: { [number]: { [string]: boolean } }
Progression.Loaded = require(Shared:WaitForChild("Signal")).new()

function Progression.Data(player: Player): any
	local p = profiles[player]
	return p and p.Data
end

function Progression.View(player: Player): Stats.Profile
	local d = Progression.Data(player)
	return { perks = d.perks, class = d.class, passes = Progression.Passes[player.UserId] or {}, boosts = d.boosts }
end

function Progression.DataByUserId(userId: number): any
	local plr = Players:GetPlayerByUserId(userId)
	return plr and Progression.Data(plr)
end

function Progression.Save(player: Player)
	local p = profiles[player]
	if p then service:Save(p) end
end

-- Class slots stay in step with d.class, and a class is never in both slots (the owner's duplicate bug: the old safe slot copied).
local function ensureSlots(d: any)
	d.slots = d.slots or {}
	local s = d.slots
	if (s[1] or "") == "" then s[1] = d.class or "" end
	if s[2] == nil then
		s[2] = if (d.classStore or "") ~= "" and d.classStore ~= s[1] then d.classStore else ""
	end
	d.classStore = ""
	if d.activeSlot ~= 1 and d.activeSlot ~= 2 then d.activeSlot = 1 end
	if s[d.activeSlot] == "" then d.activeSlot = 1 end
	if (d.class or "") ~= "" then s[d.activeSlot] = d.class end
	d.class = s[d.activeSlot]
	if s[2] ~= "" and s[2] == s[1] then s[if d.activeSlot == 1 then 2 else 1] = "" end
end
Progression.EnsureSlots = ensureSlots

function Progression.Sync(player: Player)
	local d = Progression.Data(player)
	if not d then return end
	ensureSlots(d)
	player:SetAttribute("Gems", d.gems)
	player:SetAttribute("Class", d.class)
	Remotes.Get("ProfileSync"):FireClient(player, {
		gems = d.gems, perks = d.perks, class = d.class, pity = d.pity, classStore = d.classStore, woolBook = d.woolBook, sheepBook = d.sheepBook, badges = d.badges, runs = d.runs,
		daily = d.daily, dayNow = math.floor(os.time() / 86400), groupClaimed = d.groupClaimed, settings = d.settings, stats = d.stats,
		wagons = d.wagons, boosts = d.boosts, passes = Progression.Passes[player.UserId] or {}, cosmetics = d.cosmetics, looks = d.looks, tutorial = d.tutorial, introSeen = d.introSeen, introStarted = d.introStarted,
		owned = d.owned, luckySpins = d.luckySpins, slots = d.slots, activeSlot = d.activeSlot,
	})
end

-- the Studio-only No Rewards test (Task A) gives nothing: no gems, no badges. The lobby has no such module.
local function noRewards(): boolean
	local m = script.Parent:FindFirstChild("NoRewardsServer")
	return m ~= nil and (require(m :: ModuleScript) :: any).On == true
end

-- kind says where the gems came from, for the economy analytics (Daily, Group, Badge, Gate, Vault...)
function Progression.AddGems(player: Player, n: number, say: string?, kind: string?)
	local d = Progression.Data(player)
	if not d or n <= 0 or noRewards() then return end
	d.gems += n
	player:SetAttribute("Gems", d.gems)
	if say then Remotes.Get("Toast"):FireClient(player, say, "gem") end
	require(script.Parent.AnalyticsServer).Gems(player, "in", n, kind or "Reward")
end

function Progression.Award(player: Player, key: string)
	local d = Progression.Data(player)
	local b = Config.Badges[key]
	if not d or not b or d.badges[key] or noRewards() then return end
	d.badges[key] = true
	Progression.AddGems(player, b.gems, nil, "Badge")
	Remotes.Get("Reward"):FireClient(player, "badge", b.name) -- the big celebration (Task B), not a small line
	if b.id ~= 0 then
		task.spawn(function() pcall(function() BadgeService:AwardBadge(player.UserId, b.id) end) end)
	end
end

-- Called when a sheep comes bald. Counts toward the shear badges and fills the Index.
function Progression.CountSheep(player: Player, t: number)
	local d = Progression.Data(player)
	if not d then return end
	d.stats.sheep += 1
	local kind = Config.Sheep[t]
	if not d.sheepBook[kind.id] then
		d.sheepBook[kind.id] = true
		Remotes.Get("Toast"):FireClient(player, "New in the Index: " .. kind.name .. "!", "win")
		Progression.Sync(player)
	end
	local n = d.stats.sheep
	if n >= 1 then Progression.Award(player, "FirstSnip") end
	if n >= 100 then Progression.Award(player, "Shepherd") end
	if n >= 1000 then Progression.Award(player, "FlockMaster") end
	if n >= 10000 then Progression.Award(player, "LegendaryShearer") end
end

-- First find of each mutation fills the Index and pays once.
function Progression.FindMutation(player: Player, index: number)
	local d = Progression.Data(player)
	local m = Config.Mutations[index]
	if not d or index <= 1 or d.woolBook[m.id] then return end
	d.woolBook[m.id] = true
	Progression.AddGems(player, m.first, "New in the Index: " .. m.name .. "!", "Index")
	local all = true
	for i = 2, #Config.Mutations do
		if not d.woolBook[Config.Mutations[i].id] then all = false end
	end
	if all then Progression.Award(player, "WoolCollector") end
	Progression.Sync(player)
end

local function perkDef(id: string): any
	for _, p in Config.Perks do
		if p.id == id then return p end
	end
	return nil
end

-- ---- the class roll, as in Make a Burger
-- luck multiplies the chance of Rare or better (Lucky Spins and the 2X Luck pass)
-- not: a class the spin may not land on (the one in your other slot, so a class is never in both)
local function rollClass(minRarity: number, luck: number?, not_: string?): string
	local function weight(c: any): number
		return Config.ClassOdds(c.id) * (if c.rarity >= 3 then luck or 1 else 1)
	end
	local total = 0
	for _, c in Config.Classes do
		if c.rarity >= minRarity and c.id ~= not_ then total += weight(c) end
	end
	local r = math.random() * total
	local last = ""
	for _, c in Config.Classes do
		if c.rarity >= minRarity and c.id ~= not_ then
			last = c.id
			r -= weight(c)
			if r <= 0 then return c.id end
		end
	end
	return last
end

-- ---- the run list. A run stays here until someone finishes it, newest first, so the lobby can show it under Past Runs.
function Progression.NoteRun(player: Player, entry: any)
	local d = Progression.Data(player)
	if not d then return end
	for i = #d.runs, 1, -1 do
		if d.runs[i].id == entry.id then table.remove(d.runs, i) end
	end
	table.insert(d.runs, 1, entry)
	while #d.runs > Config.PastRunsMax do table.remove(d.runs) end
end

function Progression.DropRun(player: Player, id: string)
	local d = Progression.Data(player)
	if not d then return end
	for i = #d.runs, 1, -1 do
		if d.runs[i].id == id then table.remove(d.runs, i) end
	end
end

-- Group check. Player:IsInGroup keeps its first answer on the server, so a kid who pressed, joined and pressed again was told no for the whole
-- session: that was the owner's bug. GetGroupsAsync asks fresh every time. nil means Roblox did not answer.
Progression.TestGroup = nil :: boolean? -- Studio test only
local function inGroup(player: Player): boolean?
	if Progression.TestGroup ~= nil then return Progression.TestGroup end
	local ok, list = pcall(function() return GroupService:GetGroupsAsync(player.UserId) end)
	if not ok then return nil end
	for _, g in list do
		if g.Id == Config.GroupId then return true end
	end
	return false
end

-- Back to a new player's save. The admin panel's Reset Stats. Bans and purchases made with Robux are not stored here, so they stay.
Progression.Epoch = 0
function Progression.Wipe(d: any)
	local keep = { cosmetics = d.cosmetics, receipts = d.receipts, epoch = d.epoch, luckySpins = d.luckySpins or 0 }
	for k in d do d[k] = nil end
	for k, v in TEMPLATE do
		d[k] = if type(v) == "table" then game:GetService("HttpService"):JSONDecode(game:GetService("HttpService"):JSONEncode(v)) else v
	end
	d.cosmetics, d.receipts, d.epoch, d.luckySpins = keep.cosmetics, keep.receipts, keep.epoch, keep.luckySpins -- Lucky Spins were paid for with Robux
end

local function loadPlayer(player: Player)
	local key = "U" .. player.UserId
	local profile, why = service:Load(key)
	if not profile then
		player:Kick("Could not load your save (" .. tostring(why) .. "). Please rejoin.")
		return
	end
	if not player.Parent then
		service:Release(profile)
		return
	end
	profiles[player] = profile
	local d = profile.Data
	if Progression.Epoch > (d.epoch or 0) then
		local epoch = Progression.Epoch
		Progression.Wipe(d)
		d.epoch = epoch
	end
	if d.class == "" then d.class = rollClass(1) end
	-- the run place: a tutorial started once before can be skipped now
	if script.Parent:FindFirstChild("RunManager") and not d.tutorial then
		player:SetAttribute("CanSkipTutorial", d.tutorialStarted)
		d.tutorialStarted = true
	end
	Progression.Award(player, "Welcome")
	Progression.Sync(player)
	Progression.Loaded:Fire(player)
end

function Progression.Init()
	local store: any
	if RunService:IsStudio() then
		store = MemoryStore
	else
		store = DataStoreService:GetDataStore("Profiles_v" .. Config.SaveVersion)
	end
	service = DataService.new(store, { jobId = if RunService:IsStudio() then "studio" else game.JobId, template = TEMPLATE })
end

function Progression.Start()
	Players.PlayerAdded:Connect(loadPlayer)
	for _, p in Players:GetPlayers() do task.spawn(loadPlayer, p) end
	Players.PlayerRemoving:Connect(function(player)
		local p = profiles[player]
		if p then
			if Progression.OnLeave then Progression.OnLeave(player) end
			profiles[player] = nil
			service:Release(p)
		end
		Progression.Passes[player.UserId] = nil
	end)
	game:BindToClose(function() service:SaveAllAndRelease() end)
	service:StartAutosave(Config.AutosaveEvery)

	if script.Parent:FindFirstChild("LobbyServer") then
		-- Classes change only in the lobby. A spin costs gems (or a Lucky Spin), never Robux directly, and replaces the class in one slot.
		-- Owner, 2026-11-09: slot 1 is free, slot 2 needs the Extra Class Slot pass (checked here, not only on screen), and a class is never in
		-- both slots: nothing copies, and a spin cannot land on the class in your other slot.
		local function hasSlot(player: Player, slot: number): boolean
			if slot == 1 then return true end
			local p = Progression.Passes[player.UserId]
			return slot == 2 and p ~= nil and p.ExtraSlot == true
		end
		local function locked(player: Player)
			Remotes.Get("Toast"):FireClient(player, "Get the Extra Class Slot pass to use slot 2!", "info")
		end
		RemoteGuard.Bind(Remotes.Get("SpinClass"), {
			minInterval = 0.5,
			validate = function(_, slot) return slot == nil or slot == 1 or slot == 2 end,
			handler = function(player, target)
				local d = Progression.Data(player)
				if not d then return end
				ensureSlots(d)
				local slot = (target or d.activeSlot) :: number
				if not hasSlot(player, slot) then
					Remotes.Get("SpinResult"):FireClient(player, nil, d.pity)
					locked(player)
					return
				end
				-- a Lucky Spin is used first: free, with extra luck (owner, 2026-11-09)
				local lucky = (d.luckySpins or 0) > 0
				if not lucky and d.gems < Config.SpinCost then
					Remotes.Get("SpinResult"):FireClient(player, nil, d.pity)
					Remotes.Get("Toast"):FireClient(player, "You need " .. (Config.SpinCost - d.gems) .. " more gems!", "info")
					return
				end
				if lucky then d.luckySpins -= 1 else d.gems -= Config.SpinCost end
				local passes = Progression.Passes[player.UserId]
				local luck = (if lucky then Config.LuckySpinLuck else 1) * (if passes and passes.TwoXLuck then Config.PassLuck else 1)
				local other = d.slots[if slot == 1 then 2 else 1] or ""
				local id = rollClass(if d.pity >= Config.PityAfter then 3 else 1, luck, if other ~= "" then other else nil)
				d.slots[slot] = id
				d.activeSlot = slot
				d.class = id
				local rarity = Config.Classes[Config.ClassIndex[id]].rarity
				local good = rarity >= 3
				d.pity = if good then 0 else d.pity + 1
				local Analytics = require(script.Parent.AnalyticsServer)
				if not lucky then Analytics.Gems(player, "out", Config.SpinCost, "Spin") end
				Analytics.Funnel(player, "Classes", 2, if lucky then "Lucky Spin" else "Gems", "Rarity " .. rarity, "Slot " .. slot)
				Progression.Sync(player)
				Remotes.Get("SpinResult"):FireClient(player, id, d.pity, slot)
				Progression.ClassChanged:Fire(player)
			end,
		})
		-- play with the class in another slot (it must be unlocked and not empty)
		RemoteGuard.Bind(Remotes.Get("EquipClass"), {
			minInterval = 0.3,
			validate = function(_, slot) return slot == 1 or slot == 2 end,
			handler = function(player, slot)
				local d = Progression.Data(player)
				if not d then return end
				ensureSlots(d)
				if not hasSlot(player, slot) then
					locked(player)
					return
				end
				if (d.slots[slot] or "") == "" or d.activeSlot == slot then return end
				d.activeSlot = slot
				d.class = d.slots[slot]
				Progression.Sync(player)
				Progression.ClassChanged:Fire(player)
			end,
		})
	end
	RemoteGuard.Bind(Remotes.Get("BuyPerk"), {
		minInterval = 0.2,
		validate = function(_, id) return type(id) == "string" and perkDef(id) ~= nil end,
		handler = function(player, id)
			local d = Progression.Data(player)
			local p = perkDef(id)
			if not d then return end
			local level = d.perks[id] or 0
			if level >= p.max then return end
			local cost = Config.PerkCost(p, level)
			if d.gems < cost then return end
			d.gems -= cost
			d.perks[id] = level + 1
			require(script.Parent.AnalyticsServer).Gems(player, "out", cost, "Perk", id)
			Remotes.Get("Spent"):FireClient(player, "perk", id)
			Progression.Sync(player)
		end,
	})
	RemoteGuard.Bind(Remotes.Get("ClaimDaily"), {
		minInterval = 0.5,
		handler = function(player)
			local d = Progression.Data(player)
			if not d then return end
			local today = math.floor(os.time() / 86400)
			if d.daily.last == today then return end
			-- gentle reset: a missed day steps back one day, never to day 1
			local gap = today - d.daily.last
			local day = d.daily.day
			if d.daily.last == 0 then
				day = 0
			elseif gap > 1 then
				day = math.max(day - 1, 0)
			end
			day = day % #Config.Daily + 1
			d.daily.day = day
			d.daily.last = today
			Progression.AddGems(player, Config.Daily[day], nil, "Daily")
			require(script.Parent.AnalyticsServer).Event(player, "Daily Claimed", day, "Day " .. day)
			Remotes.Get("Reward"):FireClient(player, "daily", day, Config.Daily[day])
			Progression.Sync(player)
		end,
	})
	RemoteGuard.Bind(Remotes.Get("ClaimGroup"), {
		minInterval = 1,
		handler = function(player)
			local d = Progression.Data(player)
			if not d then return end
			if d.groupClaimed then
				Remotes.Get("Toast"):FireClient(player, "You already claimed this reward!", "info")
				return
			end
			local member = inGroup(player)
			if member == nil then
				Remotes.Get("Toast"):FireClient(player, "Could not check. Try again!", "info")
			elseif not member then
				Remotes.Get("Toast"):FireClient(player, "Join the Sheer games group, then press again!", "warn")
			else
				d.groupClaimed = true
				Progression.AddGems(player, Config.GroupGems, nil, "Group")
				require(script.Parent.AnalyticsServer).Event(player, "Group Reward Claimed")
				Remotes.Get("Reward"):FireClient(player, "group", Config.GroupGems)
				Progression.Sync(player)
			end
		end,
	})
	RemoteGuard.Bind(Remotes.Get("TutorialDone"), {
		minInterval = 1,
		validate = function(_, skipped) return type(skipped) == "boolean" end,
		handler = function(player, skipped)
			local d = Progression.Data(player)
			if not d or d.tutorial then return end
			d.tutorial = true
			if not skipped then Progression.AddGems(player, Config.TutorialGems, "+" .. Config.TutorialGems .. " Gems!", "Tutorial") end
			local Analytics = require(script.Parent.AnalyticsServer)
			if not skipped then Analytics.Onboarding(player, "Tutorial finished") end
			Analytics.Event(player, "Tutorial End", 1, if skipped then "Skipped" else "Finished")
			Progression.Sync(player)
		end,
	})
	RemoteGuard.Bind(Remotes.Get("IntroDone"), {
		minInterval = 0.2,
		validate = function(_, stage) return stage == "started" or stage == "done" end,
		handler = function(player, stage)
			local d = Progression.Data(player)
			if d and stage == "started" then d.introStarted = true end
			if d and stage == "done" then
				d.introSeen = true
				local Analytics = require(script.Parent.AnalyticsServer)
				Analytics.Onboarding(player, "Story finished")
				Analytics.Funnel(player, "Run", 2)
			end
		end,
	})
	RemoteGuard.Bind(Remotes.Get("Setting"), {
		minInterval = 0.05,
		validate = function(_, key, value)
			if key == "music" or key == "sfx" then return RemoteGuard.IsNumber(value, 0, 1) end
			if key == "shake" or key == "low" then return type(value) == "boolean" end
			return false
		end,
		handler = function(player, key, value)
			local d = Progression.Data(player)
			if d then d.settings[key] = value end
		end,
	})
end

Progression.ClassChanged = require(Shared:WaitForChild("Signal")).new()

return Progression
