--!strict
-- AdminServer: the owner's panel, in both places. Every action is checked here against Config.Admins, so the panel on the client gives nobody anything.
-- Run actions go through the game's real functions. A run touched by the panel never counts for Fastest Clears. Every action goes in the log.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TextService = game:GetService("TextService")
local TeleportService = game:GetService("TeleportService")
local MessagingService = game:GetService("MessagingService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))
local Progression = require(script.Parent.ProgressionServer)
local Looks = require(script.Parent.LooksServer)

local Admin = {}

type Action = (Player, Player?, any, any) -> ()
local actions: { [string]: Action } = {}
local inRun = false
local LOG_MAX = 120
local SAMPLE = 0.25 -- seconds between replay samples
local TOPIC = "StsAdmin"
local SERVER_TTL = 120
local log: { { at: number, text: string } } = {}
local globalStore: any = nil
local logStore: any = nil
local QUIET = { servers = true, logs = true, info = true, spectate = true, unspectate = true, replay = true } -- these change nothing in the run

local function say(player: Player, text: string, kind: string?)
	Remotes.Get("Toast"):FireClient(player, text, kind or "win")
end

local function reply(player: Player, key: string, data: any)
	Remotes.Get("AdminData"):FireClient(player, key, data)
end

local function note(admin: Player, text: string)
	local row = { at = os.time(), text = admin.Name .. ": " .. text }
	table.insert(log, 1, row)
	if #log > LOG_MAX then table.remove(log) end
	print("[Admin] " .. row.text)
	if logStore then
		task.spawn(function()
			pcall(function()
				logStore:UpdateAsync("Log", function(old: any)
					local list = old or {}
					table.insert(list, 1, row)
					while #list > LOG_MAX do table.remove(list) end
					return list
				end)
			end)
		end)
	end
end

-- the panel needs someone in this server for this one
local function online(fn: (Player, Player, any, any) -> ()): Action
	return function(admin, target, a, b)
		if not target then
			say(admin, "That player left", "warn")
			return
		end
		fn(admin, target, a, b)
	end
end

local function amount(v: any): number
	return math.clamp(math.floor(tonumber(v) or 0), -1e9, 1e9)
end

-- ---- what a player did: where they were four times a second, and what changed
local tracks: { [number]: { name: string, s: { any }, ev: { any }, last: { any } } } = {}

local function sample()
	local now = os.clock()
	local cut = now - Config.ReplayMinutes * 60
	for _, plr in Players:GetPlayers() do
		local tr = tracks[plr.UserId]
		if not tr then
			tr = { name = plr.Name, s = {}, ev = {}, last = {} }
			tracks[plr.UserId] = tr
		end
		local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			local look = r.CFrame.LookVector
			table.insert(tr.s, { now, math.round(r.Position.X * 10) / 10, math.round(r.Position.Y * 10) / 10, math.round(r.Position.Z * 10) / 10, math.round(math.atan2(-look.X, -look.Z) * 100) / 100 })
		end
		for _, key in { "Carry", "Coins", "Tool", "Carrier" } do
			local v = plr:GetAttribute(key)
			if v ~= tr.last[key] then
				if tr.last[key] ~= nil then table.insert(tr.ev, { now, key .. " " .. tostring(tr.last[key]) .. " to " .. tostring(v) }) end
				tr.last[key] = v
			end
		end
		while tr.s[1] and tr.s[1][1] < cut do table.remove(tr.s, 1) end
		while tr.ev[1] and tr.ev[1][1] < cut do table.remove(tr.ev, 1) end
	end
end

-- ---- both places
actions.info = online(function(admin, target)
	local d = Progression.Data(target)
	local line = target.Name .. " (" .. target.UserId .. ")"
	if d then line ..= "  Gems " .. d.gems .. "  Class " .. tostring(d.class) .. "  Wins " .. tostring(d.stats.wins) end
	local coins = target:GetAttribute("Coins")
	if coins then line ..= "  Coins " .. tostring(coins) .. "  Tool " .. tostring(target:GetAttribute("Tool")) end
	reply(admin, "info", line)
end)

actions.gems = online(function(admin, target, a)
	local n = amount(a)
	local d = Progression.Data(target)
	if not d then return end
	d.gems = math.max(d.gems + n, 0)
	Progression.Sync(target)
	note(admin, n .. " gems for " .. target.Name)
	say(admin, n .. " Gems for " .. target.Name)
end)

actions.class = online(function(admin, target, a)
	local d = Progression.Data(target)
	if not d then return end
	local id = tostring(a or "")
	local i = Config.ClassIndex[id]
	if id == "" then i = (Config.ClassIndex[d.class] or 0) % #Config.Classes + 1 end
	if not i then
		say(admin, "No class called " .. id, "warn")
		return
	end
	d.class = Config.Classes[i].id
	Progression.Sync(target)
	Progression.ClassChanged:Fire(target)
	note(admin, target.Name .. " class " .. d.class)
	say(admin, target.Name .. " is now " .. Config.Classes[i].name)
end)

actions.cosmetics = online(function(admin, target)
	local d = Progression.Data(target)
	if not d then return end
	-- every Cosmetic Shop item (the owner's admin panel)
	d.owned = d.owned or {}
	for _, key in Config.ShopItems do d.owned[key] = true end
	Progression.Sync(target)
	Looks.Refresh(target)
	note(admin, "all cosmetics for " .. target.Name)
	say(admin, "All cosmetics for " .. target.Name)
end)

actions.passes = online(function(admin, target)
	local have = Progression.Passes[target.UserId] or {}
	for _, p in Config.Passes do have[p.id] = true end
	Progression.Passes[target.UserId] = have
	Progression.Sync(target)
	Looks.Refresh(target)
	note(admin, "all passes for " .. target.Name)
	say(admin, "All passes for " .. target.Name .. ", until they leave")
end)

actions.tutorial = online(function(admin, target)
	local d = Progression.Data(target)
	if not d then return end
	d.tutorial, d.tutorialStarted, d.introSeen = false, false, false
	Progression.Sync(target)
	note(admin, "tutorial and intro reset for " .. target.Name)
	say(admin, "Tutorial and intro play again on the next run")
end)

actions.rewards = online(function(admin, target)
	local d = Progression.Data(target)
	if not d then return end
	d.groupClaimed = false
	d.daily = { day = 0, last = 0 }
	Progression.Sync(target)
	note(admin, "rewards reset for " .. target.Name)
	say(admin, "Daily and Group rewards reset")
end)

-- Reset: one player, or everyone. Everyone needs the word typed in, and it reaches every save through a number that each save compares when it loads.
local function wipe(plr: Player)
	local d = Progression.Data(plr)
	if d then
		Progression.Wipe(d)
		if d.class == "" then d.class = Config.Classes[1].id end
		Progression.Sync(plr)
	end
end

actions.reset = online(function(admin, target)
	wipe(target)
	note(admin, "RESET stats of " .. target.Name)
	say(admin, "Reset " .. target.Name)
end)

actions.resetAll = function(admin, _, a)
	if a ~= "RESET" then
		say(admin, "Type RESET in the box first", "warn")
		return
	end
	local epoch = Progression.Epoch + 1
	if globalStore then
		local ok, v = pcall(function()
			return globalStore:UpdateAsync("Epoch", function(old: any) return (old or 0) + 1 end)
		end)
		if not ok then
			say(admin, "Could not save the reset: nothing changed", "warn")
			return
		end
		epoch = v
	end
	Progression.Epoch = epoch
	for _, plr in Players:GetPlayers() do
		local d = Progression.Data(plr)
		if d then d.epoch = epoch end
		wipe(plr)
	end
	pcall(function() MessagingService:PublishAsync(TOPIC, { kind = "epoch", epoch = epoch }) end)
	note(admin, "RESET EVERYONE, epoch " .. epoch)
	say(admin, "Everyone reset")
end

local function idOf(target: Player?, name: any): number?
	local text = tostring(name or "")
	if text == "" then return target and target.UserId end
	local n = tonumber(text)
	if n then return n end
	local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(text) end)
	return if ok then id else nil
end

-- a = name or id, typed or the chosen player. b = "minutes|reason"; 0 minutes means for good.
actions.ban = function(admin, target, a, b)
	local id = idOf(target, a)
	if not id or id == admin.UserId or Config.Admins[id] then
		say(admin, "Pick another player first", "warn")
		return
	end
	local mins, reason = string.match(tostring(b or ""), "^(%-?%d*)|(.*)$")
	local minutes = tonumber(mins) or 0
	local why = if reason and reason ~= "" then reason else "Breaking the rules"
	local ok, err = pcall(function()
		Players:BanAsync({ UserIds = { id }, ApplyToUniverse = true, Duration = if minutes > 0 then minutes * 60 else -1, DisplayReason = why, PrivateReason = "Admin panel: " .. admin.Name })
	end)
	if ok then
		note(admin, "banned " .. id .. " for " .. (if minutes > 0 then minutes .. " minutes" else "good") .. ": " .. why)
		say(admin, "Banned " .. id)
	else
		warn("[Admin] ban failed: " .. tostring(err))
		say(admin, "Ban failed: " .. string.sub(tostring(err), 1, 60), "warn")
	end
end

actions.unban = function(admin, target, a)
	local id = idOf(target, a)
	if not id then
		say(admin, "Who? Type a name or id", "warn")
		return
	end
	local ok, err = pcall(function() Players:UnbanAsync({ UserIds = { id }, ApplyToUniverse = true }) end)
	if ok then
		note(admin, "unbanned " .. id)
		say(admin, "Unbanned " .. id)
	else
		warn("[Admin] unban failed: " .. tostring(err))
		say(admin, "Unban failed: " .. string.sub(tostring(err), 1, 60), "warn")
	end
end

actions.kick = online(function(admin, target, a)
	if target == admin then
		say(admin, "Pick another player first", "warn")
		return
	end
	local why = tostring(a or "")
	target:Kick(if why ~= "" then why else "The game's owner removed you from this server.")
	note(admin, "kicked " .. target.Name)
	say(admin, "Removed " .. target.Name)
end)

actions.tpTo = online(function(admin, target)
	local r = target.Character and target.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r and admin.Character then
		admin.Character:PivotTo(r.CFrame * CFrame.new(0, 0, 6))
		note(admin, "went to " .. target.Name)
	end
end)

actions.bring = online(function(admin, target)
	local r = admin.Character and admin.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r and target.Character then
		target.Character:PivotTo(r.CFrame * CFrame.new(0, 0, -6))
		note(admin, "brought " .. target.Name)
	end
end)

actions.fly = function(admin)
	local on = not admin:GetAttribute("AdminFly")
	admin:SetAttribute("AdminFly", on or nil)
	note(admin, if on then "fly on" else "fly off")
end

actions.noclip = function(admin)
	local on = not admin:GetAttribute("AdminNoclip")
	admin:SetAttribute("AdminNoclip", on or nil)
	note(admin, if on then "noclip on" else "noclip off")
end

-- the server sends the admin's world along with the player they watch
actions.spectate = online(function(admin, target)
	local r = target.Character and target.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	admin.ReplicationFocus = r
	reply(admin, "spectate", target.UserId)
end)

actions.unspectate = function(admin)
	admin.ReplicationFocus = nil
	reply(admin, "spectate", 0)
end

actions.replay = function(admin, target, a)
	local id = (target and target.UserId) or 0
	local tr = tracks[id]
	if not tr or #tr.s < 2 then
		say(admin, "Nothing saved for that player yet", "warn")
		return
	end
	local mins = math.clamp(tonumber(a) or 2, 0.25, Config.ReplayMinutes)
	local from = os.clock() - mins * 60
	local list = {}
	for _, s in tr.s do
		if s[1] >= from then table.insert(list, s) end
	end
	-- a long stretch goes down the wire thinned out
	local step = math.max(math.ceil(#list / 1200), 1)
	local out = {}
	for i = 1, #list, step do table.insert(out, list[i]) end
	local ev = {}
	for _, e in tr.ev do
		if e[1] >= from then table.insert(ev, e) end
	end
	reply(admin, "replay", { name = tr.name, id = id, s = out, ev = ev })
end

actions.time = function(admin, _, a)
	local t = tonumber(a)
	if not t then
		workspace:SetAttribute("AdminTime", nil)
		say(admin, "Time back to normal")
		return
	end
	t = math.clamp(t, 0, 24)
	workspace:SetAttribute("AdminTime", t)
	Lighting.ClockTime = t
	note(admin, "time " .. t)
end

actions.announce = function(admin, _, a, b)
	local raw = string.sub(tostring(a or ""), 1, 160)
	if raw == "" then
		say(admin, "Type something first", "warn")
		return
	end
	local ok, text = pcall(function()
		return TextService:FilterStringAsync(raw, admin.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		say(admin, "The filter did not answer. Try again.", "warn")
		return
	end
	Remotes.Get("Toast"):FireAllClients(text, "info")
	if b == "all" then pcall(function() MessagingService:PublishAsync(TOPIC, { kind = "say", text = text, job = game.JobId }) end) end
	note(admin, "announced: " .. text)
end

actions.logs = function(admin)
	local list = log
	if logStore then
		local ok, v = pcall(function() return logStore:GetAsync("Log") end)
		if ok and v then list = v end
	end
	reply(admin, "logs", list)
end

-- ---- every run server, so the admin can walk into any of them
local function serversMap(): any
	return MemoryStoreService:GetSortedMap("StsServers")
end

actions.servers = function(admin)
	local ok, rows = pcall(function() return serversMap():GetRangeAsync(Enum.SortDirection.Descending, 40) end)
	if not ok then
		say(admin, "The server list did not answer", "warn")
		return
	end
	local list = {}
	for _, r in rows do table.insert(list, r.value) end
	reply(admin, "servers", list)
end

actions.join = function(admin, _, a)
	local code = tostring(a or "")
	if code == "" then return end
	local opts = Instance.new("TeleportOptions")
	opts.ReservedServerAccessCode = code
	opts:SetTeleportData({ admin = true, code = code, mode = "visit" })
	note(admin, "joined a run server")
	local ok, err = pcall(function() TeleportService:TeleportAsync(Config.Places.Run, { admin }, opts) end)
	if not ok then say(admin, "Could not join: " .. string.sub(tostring(err), 1, 60), "warn") end
end

-- ---- run only
local function runActions()
	local RunManager = require(script.Parent.RunManager)
	local Flock = require(script.Parent.FlockServer)
	local Shear = require(script.Parent.ShearServer)

	actions.coins = online(function(admin, target, a)
		local n = amount(a)
		local rp = RunManager.RP(target)
		if not rp then return end
		if n >= 0 then RunManager.AddCoins(target, n) else RunManager.Spend(target, math.min(-n, rp.coins)) end
		note(admin, n .. " coins for " .. target.Name)
		say(admin, n .. " Coins for " .. target.Name)
	end)

	actions.gate = online(function(admin, target)
		local p = RunManager.Current()
		if p >= 8 then
			say(admin, "Every field is open", "warn")
			return
		end
		-- gates now need every sheep sheared first (owner, 2026-11-09), so the panel opens the next field directly
		RunManager.OpenTo(p + 1)
		note(admin, "opened gate " .. p)
		say(admin, "Fields open to " .. (p + 1))
	end)

	actions.setField = function(admin, _, a)
		local p = math.clamp(math.floor(tonumber(a) or 1), 1, 8)
		RunManager.OpenTo(p)
		note(admin, "fields open to " .. p)
		say(admin, "Fields open to " .. p)
	end

	-- step between the fields that are open
	actions.field = online(function(_admin, target, step)
		local now = (target:GetAttribute("AdminField") or RunManager.Current()) :: number
		local p = math.clamp(now + (tonumber(step) or 0), 1, RunManager.Current())
		target:SetAttribute("AdminField", p)
		local at = (ReplicatedStorage:FindFirstChild("RunState") :: Configuration):GetAttribute("Press" .. p) :: Vector3
		if target.Character then target.Character:PivotTo(CFrame.new(at + Vector3.new(0, 7, 18))) end
	end)

	-- through the real shearing code, so counts, gems and the Index all fill. The wool goes nowhere: it would only overflow the basket.
	actions.clear = online(function(admin, target)
		local p = RunManager.Current()
		local rp = RunManager.RP(target)
		if not rp then return end
		local n = 0
		for _, s in Flock.ByPasture[p] do
			if s.left > 0 then
				for i = 1, s.tufts do
					rp.carry = 0
					Shear.Hit(s, i, 255, target)
				end
				n += 1
				task.wait()
			end
		end
		rp.carry, rp.bags = 0, {}
		RunManager.CarryChanged(target)
		note(admin, "sheared field " .. p)
		say(admin, "Sheared " .. n .. " sheep")
	end)

	actions.gear = online(function(admin, target)
		local rp = RunManager.RP(target)
		if not rp then return end
		rp.tool = Config.Tools[#Config.Tools].id
		rp.carrier = Config.Carriers[#Config.Carriers].id
		rp.lift = Config.Lifts[#Config.Lifts].id
		rp.helpers.FluffBomb = true
		rp.wagons.FarmTractor = true
		for _, u in Config.Upgrades do rp.upgrades[u.id] = u.levels end
		Shear.GiveTools(target)
		RunManager.Refresh(target)
		note(admin, "best gear for " .. target.Name)
		say(admin, "Best gear for " .. target.Name)
	end)

	-- an item by its id: a tool, basket, lift, wagon, helper or upgrade
	local function setItem(admin: Player, target: Player, id: string, give: boolean)
		local rp = RunManager.RP(target)
		if not rp then return end
		if Config.ToolIndex[id] then
			rp.tool = if give then id else Config.Tools[1].id
			Shear.GiveTools(target)
		elseif Config.CarrierIndex[id] then
			rp.carrier = if give then id else Config.Carriers[1].id
			Shear.Dress(target, target:GetAttribute("Class") or "Farmhand")
		elseif Config.LiftIndex[id] then
			rp.lift = if give then id else ""
		elseif Config.WagonIndex[id] then
			rp.wagons[id] = if give then true else nil
		elseif Config.Helpers[id] then
			rp.helpers[id] = if give then true else nil
			Shear.GiveTools(target)
		else
			local found = false
			for _, u in Config.Upgrades do
				if u.id == id then
					rp.upgrades[id] = if give then u.levels else 0
					found = true
				end
			end
			if not found then
				say(admin, "No item called " .. id, "warn")
				return
			end
		end
		RunManager.Refresh(target)
		note(admin, (if give then "gave " else "took ") .. id .. " for " .. target.Name)
		say(admin, (if give then "Gave " else "Took ") .. id)
	end

	actions.give = online(function(admin, target, a) setItem(admin, target, tostring(a or ""), true) end)
	actions.take = online(function(admin, target, a) setItem(admin, target, tostring(a or ""), false) end)

	actions.speed = online(function(admin, target)
		local on = not target:GetAttribute("AdminFast")
		target:SetAttribute("AdminFast", on or nil)
		RunManager.Refresh(target)
		say(admin, if on then "Fast walk on" else "Fast walk off")
	end)

	local function shearMega(target: Player, keep: number)
		local s = Flock.Sheep[Config.MegaId]
		if not s then return end
		for i = 1, s.tufts do
			if s.left <= keep then break end
			if buffer.readu8(s.hp, i - 1) > 0 then
				Shear.Hit(s, i, 255, target)
				if s.left % 40 == 0 then task.wait() end
			end
		end
	end

	actions.mega = online(function(admin, target)
		shearMega(target, 10)
		note(admin, "mega ram to 10 tufts")
		say(admin, "The Mega Ram has 10 tufts left")
	end)

	actions.finish = online(function(admin, target)
		note(admin, "finished the run")
		shearMega(target, 0)
	end)

	-- no rewards: the run is dropped and everyone goes back to the lobby
	actions.forceEnd = function(admin)
		note(admin, "force-ended the run")
		RunManager.Run.finished = true
		for _, plr in Players:GetPlayers() do Progression.DropRun(plr, RunManager.Run.id) end
		RunManager.Clear()
		Remotes.Get("Toast"):FireAllClients("The owner ended this run", "info")
		task.delay(2, function()
			local ok, err = pcall(function() TeleportService:TeleportAsync(Config.Places.Lobby, Players:GetPlayers()) end)
			if not ok then say(admin, "Teleport failed: " .. string.sub(tostring(err), 1, 60), "warn") end
		end)
	end

	actions.restart = function(admin)
		note(admin, "restarted the run")
		local ok, err = pcall(RunManager.NewRun, Players:GetPlayers())
		if not ok then say(admin, "Restart failed: " .. string.sub(tostring(err), 1, 60), "warn") end
	end

	local function sheepAt(admin: Player): Vector3
		local r = admin.Character and admin.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if r then r.Position + r.CFrame.LookVector * 16 else Vector3.zero
	end

	local function typeOf(v: any): number
		return Config.SheepByName[tostring(v)] or math.clamp(math.floor(tonumber(v) or 2), 1, 9)
	end

	local function mutationOf(v: any): number
		for i, m in Config.Mutations do
			if string.lower(m.id) == string.lower(tostring(v)) then return i end
		end
		return math.clamp(math.floor(tonumber(v) or 1), 1, #Config.Mutations)
	end

	actions.spawnSheep = function(admin, _, a, b)
		local t, m = typeOf(a), mutationOf(b)
		local p = RunManager.Current()
		Flock.Spawn(p, t, m, sheepAt(admin))
		local state = ReplicatedStorage:FindFirstChild("RunState") :: Configuration
		state:SetAttribute("Left" .. p, RunManager.Run.left[p])
		note(admin, "spawned " .. Config.Sheep[t].id .. " " .. Config.Mutations[m].id)
		say(admin, "Spawned " .. Config.Sheep[t].name)
	end

	actions.mutate = function(admin, _, a)
		local m = mutationOf(a)
		local at = sheepAt(admin)
		local best, bd = nil, math.huge
		for _, s in Flock.ByPasture[RunManager.Current()] do
			local d = (Vector3.new(s.x, s.y, s.z) - at).Magnitude
			if d < bd and s.left > 0 then best, bd = s, d end
		end
		if best then
			Flock.Mutate(best, m)
			note(admin, "mutated a sheep to " .. Config.Mutations[m].id)
			say(admin, "Now " .. Config.Mutations[m].name)
		end
	end

	-- this server on the list, so the panel in any other server can find it
	task.spawn(function()
		while true do
			local run = RunManager.Run
			if run.begun and run.code ~= "" and not run.finished then
				local field, pct = RunManager.Progress()
				pcall(function()
					serversMap():SetAsync(run.id, { code = run.code, id = run.id, field = field, pct = pct, players = #Players:GetPlayers(), at = os.time() }, SERVER_TTL)
				end)
			end
			task.wait(45)
		end
	end)
end

function Admin.Init()
	if RunService:IsStudio() then return end
	globalStore = DataStoreService:GetDataStore("AdminGlobal")
	logStore = DataStoreService:GetDataStore("AdminLog")
	local ok, v = pcall(function() return globalStore:GetAsync("Epoch") end)
	if ok and v then Progression.Epoch = v end
end

function Admin.Start()
	inRun = script.Parent:FindFirstChild("RunManager") ~= nil
	if inRun then runActions() end
	RemoteGuard.Bind(Remotes.Get("AdminAsk"), {
		minInterval = 0.1,
		validate = function(player, action, userId, a, b)
			local function arg(v: any): boolean
				return v == nil or RemoteGuard.IsNumber(v, -1e9, 1e9) or RemoteGuard.IsString(v, 240)
			end
			return Config.Admins[player.UserId] == true and type(action) == "string" and actions[action] ~= nil and RemoteGuard.IsNumber(userId) and arg(a) and arg(b)
		end,
		handler = function(player, action, userId, a, b)
			if inRun and not QUIET[action] then require(script.Parent.RunManager).Run.admin = true end
			actions[action](player, Players:GetPlayerByUserId(userId), a, b)
		end,
	})
	task.spawn(function()
		while true do
			task.wait(SAMPLE)
			sample()
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		-- a replay of someone who just left still works for as long as the server runs, but only the last player to leave keeps it
		if #Players:GetPlayers() > 8 then tracks[p.UserId] = nil end
	end)
	if not RunService:IsStudio() then
		pcall(function()
			MessagingService:SubscribeAsync(TOPIC, function(m)
				local d = m.Data
				if d.kind == "say" and d.job ~= game.JobId then
					Remotes.Get("Toast"):FireAllClients(d.text, "info")
				elseif d.kind == "epoch" and d.epoch > Progression.Epoch then
					Progression.Epoch = d.epoch
					for _, plr in Players:GetPlayers() do
						local data = Progression.Data(plr)
						if data then data.epoch = d.epoch end
						wipe(plr)
					end
				end
			end)
		end)
	end
end

return Admin
