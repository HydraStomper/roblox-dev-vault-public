--!strict
-- RunManager: one finite job on one reserved server. Field state, party members, coins, gates, autosave, the ending.
-- Coins, coin tools, coin upgrades and coin wagons belong to the run. Gems and the rest are permanent (ProgressionServer).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Stats = require(Shared:WaitForChild("Stats"))
local Signal = require(Shared:WaitForChild("Signal"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))

local RunManager = {}

export type RunPlayer = {
	coins: number, tool: string, carrier: string, helpers: { [string]: boolean }, upgrades: { [string]: number },
	wagons: { [string]: boolean }, bags: { [string]: number }, carry: number, equipped: number,
	sold: number, earned: number, bought: number, gems: number, sheep: number, lift: string, pos: { number }?,
}

RunManager.Members = {} :: { [number]: RunPlayer } -- by UserId, so a friend who rejoins gets their run back
RunManager.Started = Signal.new()
RunManager.PlayerReady = Signal.new()
RunManager.GateOpened = Signal.new()

local state: Configuration
local run = {
	id = "", seed = 0, leader = 0, party = 1, begun = false, finished = false, elapsed = 0, megaDown = false, code = "",
	open = { true, false, false, false, false, false, false, false } :: { boolean },
	left = {} :: { number },
	masks = {} :: { [string]: string }, -- sheep id -> removed tuft mask
}
for p, def in Config.Pastures do run.left[p] = (def :: any).count end
RunManager.Run = run

local saveStore: any = nil
local memorySave: { [string]: any } = {}

local function storeGet(key: string): any
	if not saveStore then return memorySave[key] end
	local ok, v = pcall(function() return saveStore:GetAsync(key) end)
	return if ok then v else nil
end
local function storeSet(key: string, v: any)
	if not saveStore then
		memorySave[key] = v
		return
	end
	pcall(function() saveStore:SetAsync(key, v) end)
end

function RunManager.RP(player: Player): RunPlayer?
	return RunManager.Members[player.UserId]
end

local function newMember(player: Player): RunPlayer
	local Progression = require(script.Parent.ProgressionServer)
	local d = Progression.Data(player)
	local view = Progression.View(player)
	local rp: RunPlayer = {
		coins = (d.perks.HeadStart or 0) * 250, tool = "RustyScissors", carrier = "Hands", helpers = {}, upgrades = {},
		wagons = {}, bags = {}, carry = 0, equipped = 1, sold = 0, earned = 0, bought = 0, gems = 0, sheep = 0, lift = "",
	}
	if view.passes.ElectricForever then rp.tool = "ElectricClipper" end
	if view.passes.BigBasketForever then rp.carrier = "WoolSack" end
	return rp
end

-- Everything the character shows and the HUD reads
function RunManager.Refresh(player: Player)
	local rp = RunManager.RP(player)
	if not rp then return end
	local Progression = require(script.Parent.ProgressionServer)
	local view = Progression.View(player)
	player:SetAttribute("Coins", rp.coins)
	player:SetAttribute("Carry", rp.carry)
	local wagon = require(script.Parent.WagonServer).Owned(player)
	player:SetAttribute("CarryMax", Stats.Carry(view, rp) + (if wagon then wagon.capacity else 0))
	player:SetAttribute("CarryBack", Stats.Carry(view, rp))
	player:SetAttribute("Reach", Stats.Reach(view, rp))
	player:SetAttribute("Tool", rp.tool)
	player:SetAttribute("Carrier", rp.carrier)
	Remotes.Get("RunSync"):FireClient(player, { coins = rp.coins, tool = rp.tool, carrier = rp.carrier, helpers = rp.helpers, upgrades = rp.upgrades, wagons = rp.wagons, equipped = rp.equipped, lift = rp.lift })
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and not player:GetAttribute("AdminFly") then hum.WalkSpeed = if player:GetAttribute("AdminFast") then Config.AdminWalk else Stats.Walk(view, rp) end
end

-- What is carried shows on the player, and past their own back it shows in the wagon.
function RunManager.CarryChanged(player: Player)
	local rp = RunManager.RP(player)
	if not rp then return end
	player:SetAttribute("Carry", rp.carry)
	local wagon = require(script.Parent.WagonServer).Owned(player)
	if wagon then wagon.model:SetAttribute("Load", math.max(rp.carry - ((player:GetAttribute("CarryBack") or 0) :: number), 0)) end
end

function RunManager.AddCoins(player: Player, n: number)
	local rp = RunManager.RP(player)
	if not rp then return end
	rp.coins += n
	rp.earned += n
	player:SetAttribute("Coins", rp.coins)
end

function RunManager.Spend(player: Player, n: number): boolean
	local rp = RunManager.RP(player)
	if not rp or rp.coins < n then return false end
	rp.coins -= n
	player:SetAttribute("Coins", rp.coins)
	return true
end

function RunManager.IsOpen(p: number): boolean
	return run.open[p] == true
end

-- The highest open pasture is the current one.
function RunManager.Current(): number
	local c = 1
	for i = 1, 8 do
		if run.open[i] then c = i end
	end
	return c
end

local function publish()
	state:SetAttribute("Pasture", RunManager.Current())
	for i = 1, 8 do
		state:SetAttribute("Left" .. i, run.left[i])
		state:SetAttribute("Open" .. i, run.open[i])
	end
	state:SetAttribute("Begun", run.begun)
	state:SetAttribute("MegaDown", run.megaDown)
end

function RunManager.SheepDone(p: number, _player: Player?)
	run.left[p] = math.max(run.left[p] - 1, 0)
	state:SetAttribute("Left" .. p, run.left[p])
end

-- A gate opens for coins: anyone in the party pays from their own, and it opens for everybody.
function RunManager.OpenGate(player: Player, p: number): boolean
	if p < 1 or p > 7 or not run.open[p] or run.open[p + 1] then return false end
	local price = Config.Pastures[p].gate
	local rp = RunManager.RP(player)
	if not rp then return false end
	if not RunManager.Spend(player, price) then
		Remotes.Get("Toast"):FireClient(player, "You need " .. (price - rp.coins) .. " more coins!", "warn")
		return false
	end
	run.open[p + 1] = true
	state:SetAttribute("Open" .. (p + 1), true)
	state:SetAttribute("Pasture", RunManager.Current())
	local gems = Config.Pastures[p].gems
	local Progression = require(script.Parent.ProgressionServer)
	for _, plr in Players:GetPlayers() do
		Progression.AddGems(plr, gems)
		local other = RunManager.RP(plr)
		if other then other.gems += gems end
	end
	Remotes.Get("GateOpened"):FireAllClients(p, p + 1, gems)
	RunManager.GateOpened:Fire(p + 1)
	if p == 1 then
		-- GDD: like and favorite reminder, once, after the first gate
		task.delay(5, function() Remotes.Get("Toast"):FireAllClients("Having fun? Like and favorite the game!", "info") end)
	end
	return true
end

-- An empty field with a shut gate would leave a kid with no way to earn: its sheep grow back. Only the newest field does this.
local emptyAt = 0
local function regrowCheck()
	local p = RunManager.Current()
	if not run.begun or run.finished or p >= 8 or run.left[p] > 0 then
		emptyAt = 0
	elseif emptyAt == 0 then
		emptyAt = os.clock()
	elseif os.clock() - emptyAt >= Config.RegrowWait then
		emptyAt = 0
		run.left[p] = (Config.Pastures[p] :: any).count
		require(script.Parent.FlockServer).Regrow(p)
		state:SetAttribute("Left" .. p, run.left[p])
		Remotes.Get("Toast"):FireAllClients("The sheep grew their wool back!", "win")
	end
end

-- How far a run has come: fields done, plus how much of the newest one is sheared.
function RunManager.Progress(): (number, number)
	local p = RunManager.Current()
	local total = (Config.Pastures[p] :: any).count
	local pct = ((p - 1) + (total - run.left[p]) / total) / 8
	return p, math.floor(pct * 100)
end

local function entry(): any
	local field, pct = RunManager.Progress()
	return { id = run.id, field = field, pct = pct, at = os.time(), code = run.code, leader = run.leader }
end

-- Each player's profile lists the run, so any of them can continue it from the lobby, even without the leader.
function RunManager.Save()
	if run.id == "" or run.finished then return end
	require(script.Parent.FlockServer).SaveMasks()
	local members: { [string]: any } = {}
	for uid, rp in RunManager.Members do
		-- where each player stands, so Continue puts them straight back there
		local plr = Players:GetPlayerByUserId(uid)
		local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then rp.pos = { root.Position.X, root.Position.Y, root.Position.Z } end
		members[tostring(uid)] = rp
	end
	local data = {
		seed = run.seed, luck = run.luck, open = run.open, left = run.left, masks = run.masks, elapsed = run.elapsed, megaDown = run.megaDown,
		members = members, v = Config.RunSaveVersion, leader = run.leader, code = run.code, at = os.time(),
	}
	local Progression = require(script.Parent.ProgressionServer)
	for _, plr in Players:GetPlayers() do Progression.NoteRun(plr, entry()) end
	storeSet("Run" .. run.id, data)
end

function RunManager.Clear()
	storeSet("Run" .. run.id, nil)
end

-- Studio has no saves between tests, so this reads back what Save just wrote.
function RunManager.ReadSave(): any
	return storeGet("Run" .. run.id)
end

local function begin(player: Player)
	if run.begun then return end
	run.begun = true
	local Progression = require(script.Parent.ProgressionServer)
	local join = player:GetJoinData()
	local data = (join and join.TeleportData) or {}
	run.leader = (type(data) == "table" and tonumber(data.leader)) or player.UserId
	run.party = (type(data) == "table" and tonumber(data.size)) or 1
	run.code = (type(data) == "table" and type(data.code) == "string" and data.code) or ""
	run.id = (type(data) == "table" and type(data.runId) == "string" and data.runId) or string.sub(HttpService:GenerateGUID(false), 1, 8)
	local saved = if type(data) == "table" and data.mode == "continue" then storeGet("Run" .. run.id) else nil
	if saved and saved.v == Config.RunSaveVersion then
		run.seed, run.luck = saved.seed, saved.luck
		run.open, run.left, run.masks = saved.open, saved.left, saved.masks or {}
		run.elapsed, run.megaDown = saved.elapsed or 0, saved.megaDown == true
		run.continued = true
		for uid, rp in saved.members or {} do RunManager.Members[tonumber(uid) :: number] = rp end
	else
		run.seed = math.random(1, 2 ^ 30)
		run.luck = Stats.Luck(Progression.View(player))
	end
	publish()
	RunManager.Started:Fire()
end

local function join(player: Player)
	begin(player)
	if not RunManager.Members[player.UserId] then RunManager.Members[player.UserId] = newMember(player) end
	local rp = RunManager.RP(player) :: RunPlayer
	rp.carry = rp.carry or 0
	rp.lift = rp.lift or ""
	if rp.lift ~= "" and not Config.LiftIndex[rp.lift] then rp.lift = Config.Lifts[1].id end -- a run saved with one of the four old lifts keeps a lift
	rp.sheep = rp.sheep or 0
	-- a first run opens with the story. A continued run loads straight in where they left off.
	player:SetAttribute("Continued", run.continued == true)
	local back = rp.pos
	if run.continued and back then
		local function place(char: Model)
			char:PivotTo(CFrame.new(back[1], back[2] + 2, back[3]))
		end
		if player.Character then place(player.Character) end
		player.CharacterAdded:Once(place)
	end
	RunManager.Refresh(player)
	RunManager.PlayerReady:Fire(player)
	Remotes.Get("Ready"):FireClient(player)
	if #Players:GetPlayers() >= 4 then state:SetAttribute("FullParty", true) end
end

-- Everyone here to a brand new run on a new server.
function RunManager.NewRun(list: { Player })
	local code = TeleportService:ReserveServer(Config.Places.Run)
	local opts = Instance.new("TeleportOptions")
	opts.ReservedServerAccessCode = code
	opts:SetTeleportData({ runId = string.sub(HttpService:GenerateGUID(false), 1, 8), mode = "new", leader = list[1].UserId, size = #list, code = code })
	TeleportService:TeleportAsync(Config.Places.Run, list, opts)
end

-- Opens every gate up to and including field p. Admin panel.
function RunManager.OpenTo(p: number)
	for i = 2, math.clamp(p, 1, 8) do
		if not run.open[i] then
			run.open[i] = true
			state:SetAttribute("Open" .. i, true)
			RunManager.GateOpened:Fire(i)
		end
	end
	state:SetAttribute("Pasture", RunManager.Current())
end

function RunManager.Finish(player: Player): any
	if run.finished then return nil end
	run.finished = true
	local Progression = require(script.Parent.ProgressionServer)
	for _, plr in Players:GetPlayers() do
		local rp = RunManager.RP(plr)
		local d = Progression.Data(plr)
		if rp and d then
			Progression.AddGems(plr, Config.VaultGems)
			rp.gems += Config.VaultGems
			d.stats.wins += 1
			d.stats.coins += rp.earned
			d.stats.wool += rp.sold
			if not run.admin and (d.stats.best == 0 or run.elapsed < d.stats.best) then d.stats.best = math.floor(run.elapsed) end -- a run the admin panel touched never counts
			Progression.DropRun(plr, run.id)
			Progression.Award(plr, "FarmSheared")
			if run.elapsed < 60 * 60 then Progression.Award(plr, "QuickClippers") end
			if run.elapsed < 40 * 60 then Progression.Award(plr, "SpeedShearer") end
			if #Players:GetPlayers() >= 4 or state:GetAttribute("FullParty") then Progression.Award(plr, "TeamFluff") end
			Progression.Save(plr)
			local badges = {}
			for k in d.badges do table.insert(badges, k) end
			Remotes.Get("Ending"):FireClient(plr, {
				sheep = rp.sheep or 0, wool = rp.sold, coins = rp.earned, upgrades = rp.bought, gems = rp.gems, time = math.floor(run.elapsed), badges = badges,
			})
		end
	end
	RunManager.Clear()
	return true
end

function RunManager.Init()
	state = Instance.new("Configuration")
	state.Name = "RunState"
	state.Parent = ReplicatedStorage
	if not RunService:IsStudio() then
		saveStore = DataStoreService:GetDataStore("Runs_v" .. Config.RunSaveVersion)
	end
end

function RunManager.Start()
	local Progression = require(script.Parent.ProgressionServer)
	Progression.Loaded:Connect(join)
	Progression.OnLeave = function(player: Player)
		if run.id ~= "" and not run.finished then Progression.NoteRun(player, entry()) end
	end
	Progression.ClassChanged:Connect(function(player) RunManager.Refresh(player) end)
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			task.wait(0.1)
			RunManager.Refresh(player)
		end)
	end)
	for _, player in Players:GetPlayers() do
		player.CharacterAdded:Connect(function()
			task.wait(0.1)
			RunManager.Refresh(player)
		end)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			if run.begun and not run.finished and #Players:GetPlayers() > 0 then
				run.elapsed += 1
				state:SetAttribute("Elapsed", run.elapsed)
			end
			regrowCheck()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.AutosaveEvery)
			RunManager.Save()
		end
	end)
	Players.PlayerRemoving:Connect(function() RunManager.Save() end)
	game:BindToClose(RunManager.Save)
	-- Owner, Update 3: Play Again makes a brand new run, Leave goes back to the lobby. Teleports now work in Studio tests too.
	RemoteGuard.Bind(Remotes.Get("PlayAgain"), {
		minInterval = 2,
		handler = function(player)
			local ok, err = pcall(RunManager.NewRun, Players:GetPlayers())
			if not ok then
				warn("[Run] play again: " .. tostring(err))
				Remotes.Get("Toast"):FireClient(player, "Could not start. Try again!", "warn")
			end
		end,
	})
	RemoteGuard.Bind(Remotes.Get("LeaveRun"), {
		minInterval = 2,
		handler = function(player)
			local ok, err = pcall(function() TeleportService:TeleportAsync(Config.Places.Lobby, { player }) end)
			if not ok then
				warn("[Run] leave: " .. tostring(err))
				Remotes.Get("Toast"):FireClient(player, "Could not leave. Try again!", "warn")
			end
		end,
	})
end

return RunManager
