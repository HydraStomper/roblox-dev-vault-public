--!strict
-- MatchService (SERVER): the match loop.
--   Lobby -> Intermission -> Countdown (5, 4, 3, 2, 1 on the spawn pads) -> Playing -> Results -> Lobby
-- Everyone in the lobby goes in unless their AFK switch is on. No respawns: a knocked-out player goes back
-- to the lobby deck above the map and can watch. The last fighter standing wins.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local MapInfo = require(Shared.MapInfo)
local RemoteGuard = require(ServerScriptService.Lib.RemoteGuard)
local FighterService = require(script.Parent.FighterService)
local AvatarService = require(script.Parent.AvatarService)
local ZoneService = require(script.Parent.ZoneService)
local BotService = require(script.Parent.BotService)

type Fighter = FighterService.Fighter

local MatchService = {}

local folder: Instance
local notify: RemoteEvent
local fxRemote: RemoteEvent
local lobbySpawn: BasePart
local balcony: BasePart? = nil -- the Sky Lobby's viewing balcony (knocked-out players watch from here)
local pads: { BasePart } = {}
local roster: { Fighter } = {} -- everyone who started the current match
local kills: { [Fighter]: number } = {}
local total = 0
local elapsed = 0
local playing = false
local timeScale = 1 -- Studio debug only
local forceStart = false -- Studio debug only (and the admin START NOW)
local endNow = false -- the admin END NOW
local rng = Random.new()

local function setState(state: string)
	folder:SetAttribute("State", state)
end

local function readyPlayers(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		local f = FighterService.FromPlayer(player)
		if f and f.alive and player:GetAttribute("AFK") ~= true then table.insert(list, player) end
	end
	return list
end

local function aliveFighters(): { Fighter }
	local list = {}
	for _, f in roster do
		if f.alive and f.inMatch then table.insert(list, f) end
	end
	return list
end

local function toLobby(character: Model)
	local state = folder:GetAttribute("State")
	if balcony and (state == "Playing" or state == "Countdown") then
		-- a match is on: stand on the balcony, facing the arena below
		local half = balcony.Size / 2
		local at = balcony.Position + Vector3.new(rng:NextNumber(-half.X + 4, half.X - 4), 2, rng:NextNumber(-half.Z + 3, half.Z - 3))
		local origin = MapInfo.Origin()
		character:PivotTo(CFrame.lookAt(at, Vector3.new(origin.X, at.Y, origin.Z)))
		return
	end
	local offset = Vector3.new(rng:NextNumber(-8, 8), 4, rng:NextNumber(-8, 8))
	character:PivotTo(CFrame.new(lobbySpawn.Position + offset))
end

local function addNumber(player: Player, name: string, amount: number)
	player:SetAttribute(name, ((player:GetAttribute(name) :: number?) or 0) + amount)
end

local function reward(f: Fighter, place: number, won: boolean)
	local player = f.player
	if not player or not player.Parent then return end
	local xp, coins = Config.RewardFor(place, total, elapsed, won)
	if player:GetAttribute("Pass2xCoins") == true then coins *= 2 end -- the 2x Coins pass (EconomyService)
	addNumber(player, "XP", xp)
	addNumber(player, "Coins", coins)
	addNumber(player, "Kills", kills[f] or 0)
	addNumber(player, "Matches", 1)
	if place <= 3 and total >= 4 then addNumber(player, "Top3", 1) end
	if won then addNumber(player, "Wins", 1) end
	notify:FireClient(player, "Results", place, total, xp, coins, won, kills[f] or 0)
end

local function onDied(f: Fighter, killer: Fighter?)
	if not playing or not f.inMatch then return end
	FighterService.SetInMatch(f, false)
	local place = #aliveFighters() + 1
	if killer and killer ~= f then kills[killer] = (kills[killer] or 0) + 1 end
	notify:FireAllClients("Eliminated", f.name, if killer and killer ~= f then killer.name else "", place)
	reward(f, place, false)
end

-- Wait in the lobby until enough players are ready, then count down. False = start over.
local function lobbyPhase(): boolean
	setState("Lobby")
	while true do
		local ready = #readyPlayers()
		folder:SetAttribute("Ready", ready)
		if ready >= 1 and (ready >= Config.MinPlayers or forceStart) then break end
		task.wait(1)
	end
	setState("Intermission")
	-- bots: who the real players are (skill mix) and their bodies made ahead (friends' avatars take a moment)
	BotService.Prepare(readyPlayers())
	for t = Config.Intermission, 1, -1 do
		folder:SetAttribute("Countdown", t)
		if forceStart then break end
		task.wait(1)
		local ready = #readyPlayers()
		folder:SetAttribute("Ready", ready)
		if ready < Config.MinPlayers then return false end
	end
	return #readyPlayers() >= 1
end

local function startMatch()
	local origin = MapInfo.Origin()
	local free = table.clone(pads)
	rng:Shuffle(free)
	table.clear(roster)
	table.clear(kills)
	forceStart = false

	local function padCFrame(index: number): CFrame
		local pad = free[index]
		local position = pad.Position + Vector3.new(0, 3.6, 0)
		return CFrame.lookAt(position, Vector3.new(origin.X, position.Y, origin.Z))
	end

	local used = 0
	for _, player in readyPlayers() do
		local f = FighterService.FromPlayer(player)
		if f and used < #free then
			used += 1
			f.root.Anchored = true -- frozen on the pad until the countdown ends
			f.model:PivotTo(padCFrame(used))
			table.insert(roster, f)
		end
	end
	-- bots fill the match up to Config.BotFill fighters (owner 2026-11-21: live servers too; one player is enough)
	local botNumber = 0
	while used < math.min(Config.BotFill, #free) do
		used += 1
		botNumber += 1
		local bot = BotService.Spawn(padCFrame(used), botNumber)
		if bot then table.insert(roster, bot) end
	end
	for _, f in roster do
		f.humanoid.Health = f.humanoid.MaxHealth
		FighterService.SetInMatch(f, true)
	end
	total = #roster
	elapsed = 0
	playing = true
	folder:SetAttribute("Total", total)
	folder:SetAttribute("Alive", total)
	folder:SetAttribute("Elapsed", 0)
	folder:SetAttribute("Winner", "")
	ZoneService.Reset()

	setState("Countdown")
	for t = Config.Countdown, 1, -1 do
		folder:SetAttribute("Countdown", t)
		task.wait(1)
	end
	folder:SetAttribute("Countdown", 0)
	for _, f in roster do
		if f.player and f.root.Parent then f.root.Anchored = false end
	end
	FighterService.CombatEnabled = true
	setState("Playing")
end

-- Runs the match. Returns the winner (nil when nobody is left).
local function playPhase(): Fighter?
	local last = os.clock()
	while true do
		task.wait(0.25)
		local now = os.clock()
		local dt = now - last
		last = now
		elapsed += dt * timeScale
		folder:SetAttribute("Elapsed", math.floor(elapsed))
		ZoneService.Step(elapsed, dt)
		local alive = aliveFighters()
		folder:SetAttribute("Alive", #alive)
		if #alive <= 1 then return alive[1] end
		if endNow then
			endNow = false
			return nil -- ended by the admin: no winner
		end
	end
end

local function resultsPhase(winner: Fighter?)
	FighterService.CombatEnabled = false
	playing = false
	folder:SetAttribute("Winner", if winner then winner.name else "")
	setState("Results")
	if winner then
		reward(winner, 1, true)
		notify:FireAllClients("Winner", winner.name)
		FighterService.Reacted:Fire(winner, "Victory")
		fxRemote:FireAllClients("React", winner.model, "Victory")
	end
	task.wait(Config.ResultsTime)
	for _, f in roster do
		local player = f.player
		if f.inMatch then FighterService.SetInMatch(f, false) end
		if player and player.Parent and f.alive and f.model.Parent then
			task.spawn(AvatarService.Spawn, player) -- the blocky R15 body with the player's look
		end
	end
	BotService.Clear()
	ZoneService.Reset()
	table.clear(roster)
	timeScale = 1
end

local function onPlayer(player: Player)
	-- the Sky Lobby's spawn is a plain part, not a SpawnLocation: placed() below moves every fresh character there
	if lobbySpawn:IsA("SpawnLocation") then player.RespawnLocation = lobbySpawn end
	for _, name in { "XP", "Coins", "Wins", "Kills", "Matches" } do
		if player:GetAttribute(name) == nil then player:SetAttribute(name, 0) end
	end
	player:SetAttribute("AFK", false)
	player:SetAttribute("InMatch", false)
	local function placed(character: Model)
		-- every fresh character goes to the lobby plaza (or the balcony while a match is on)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.15)
		if root and root:IsA("BasePart") and character.Parent and not player:GetAttribute("InMatch") then
			toLobby(character)
		end
	end
	player.CharacterAdded:Connect(placed)
	if player.Character then task.spawn(placed, player.Character) end
end

-- ADMIN (AdminService checks the owner before calling any of these; they work on live servers)
function MatchService.ToLobby(character: Model)
	toLobby(character)
end
function MatchService.AdminStart()
	forceStart = true
end
function MatchService.AdminEnd(): boolean
	if not playing then return false end
	endNow = true
	return true
end
function MatchService.AdminScale(n: number)
	timeScale = n
end
function MatchService.AdminSkip(seconds: number)
	if playing then elapsed += seconds end
end
-- jump the match clock to the next zone stage; returns the new clock
function MatchService.AdminNextZone(): number?
	if not playing then return nil end
	for _, t in Config.ZoneStages do
		if t > elapsed + 1 then
			elapsed = t
			return t
		end
	end
	elapsed = math.max(elapsed, Config.HardCap)
	return elapsed
end
-- bots that join the running match on random spawn pads; returns how many
function MatchService.AdminBots(n: number, skill: string?): number
	if not playing then return 0 end
	local made = 0
	for i = 1, n do
		local pad = pads[rng:NextInteger(1, #pads)]
		local at = pad.Position + Vector3.new(rng:NextNumber(-3, 3), 3.6, rng:NextNumber(-3, 3))
		local bot = BotService.Spawn(CFrame.new(at), 100 + #roster + i, skill)
		if bot then
			bot.humanoid.Health = bot.humanoid.MaxHealth
			FighterService.SetInMatch(bot, true)
			table.insert(roster, bot)
			made += 1
		end
	end
	total += made
	folder:SetAttribute("Total", total)
	return made
end
-- knock out every bot still standing; returns how many
function MatchService.AdminClearBots(): number
	local n = 0
	for _, f in table.clone(roster) do
		if not f.player and f.alive then
			FighterService.Eliminate(f, nil)
			n += 1
		end
	end
	return n
end

function MatchService.Init()
	folder = ReplicatedStorage:WaitForChild("Match")
	notify = Remotes.Get("Notify")
	fxRemote = Remotes.Get("Fx")
	Players.RespawnTime = Config.RespawnTime
	local map = MapInfo.Map()
	local spawn = CollectionService:GetTagged("LobbySpawn")[1]
	assert(spawn and spawn:IsA("BasePart") and spawn:IsDescendantOf(map), "[MatchService] the map has no LobbySpawn")
	lobbySpawn = spawn
	local b = map:FindFirstChild("LobbyBalcony", true)
	if b and b:IsA("BasePart") then balcony = b end
	for _, pad in CollectionService:GetTagged("SpawnPad") do
		if pad:IsA("BasePart") and pad:IsDescendantOf(map) then table.insert(pads, pad) end
	end
	table.sort(pads, function(a, b)
		return ((a:GetAttribute("Index") :: number?) or 0) < ((b:GetAttribute("Index") :: number?) or 0)
	end)
	assert(#pads > 0, "[MatchService] the map has no SpawnPad")
end

function MatchService.Start()
	FighterService.Died:Connect(onDied)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do onPlayer(player) end

	RemoteGuard.Bind(Remotes.Get("Afk"), {
		perSecond = 3, burst = 3,
		validate = function(_player, on) return RemoteGuard.IsBoolean(on) end,
		handler = function(player, on) player:SetAttribute("AFK", on) end,
	})

	if RunService:IsStudio() then
		-- Studio test hook: ServerStorage.MLS_Debug:Fire("Start") | ("Scale", n) | ("Skip", seconds) | ("Hurt", amount)
		--   | ("Give", weaponType): every player gets that weapon in slot 3
		local debugEvent = Instance.new("BindableEvent")
		debugEvent.Name = "MLS_Debug"
		debugEvent.Parent = ServerStorage
		debugEvent.Event:Connect(function(command: string, value: any)
			if command == "Start" then
				forceStart = true
			elseif command == "Scale" then
				timeScale = value
			elseif command == "Skip" then
				elapsed = value
			elseif command == "Give" then
				for _, player in Players:GetPlayers() do
					local f = FighterService.FromPlayer(player)
					if f then FighterService.GiveFloorWeapon(f, value) end
				end
			elseif command == "Hurt" then
				for _, player in Players:GetPlayers() do
					local f = FighterService.FromPlayer(player)
					if f then FighterService.Damage(f, value, nil) end
				end
			end
		end)
	end

	while true do
		if lobbyPhase() then
			startMatch()
			resultsPhase(playPhase())
		end
	end
end

return MatchService
