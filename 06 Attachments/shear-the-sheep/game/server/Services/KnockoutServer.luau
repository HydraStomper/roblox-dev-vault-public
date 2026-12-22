--!strict
-- KnockoutServer (owner, 2026-11-09): a run can be lost. Every ram hit counts: a charging sheep, the Mega Ram's charge, its stomp wave.
-- Config.Knockout.hits hits inside Config.Knockout.window seconds knock the player out. They revive for Robux (product "Revive") within
-- Config.Knockout.decide seconds, or the run is lost for them and they go back to the lobby.
-- A hit is seen on the player's own screen, where the sheep is drawn, and sent here with "Rammed". The server checks that the sheep really was
-- charging near them, and counts each charge once per player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))

local Knockout = {}

type Down = { untilT: number, buying: boolean, buyEnd: number }
local charges: { [number]: { n: number, untilT: number } } = {} -- sheep id -> its latest charge. Id 0 is the Mega Ram's stomp wave.
local hits: { [Player]: { number } } = {}
local counted: { [Player]: { [number]: number } } = {} -- sheep id -> the charge already counted for this player
local landed: { [number]: number } = {} -- sheep id -> its last charge that hit somebody
local down: { [Player]: Down } = {}
local safeUntil: { [Player]: number } = {}

-- A sheep started a charge (or the Mega Ram stomped) that lasts until untilT. Hits are reported over the network, so they get a little slack.
function Knockout.Charging(id: number, untilT: number)
	local c = charges[id]
	charges[id] = { n = (if c then c.n else 0) + 1, untilT = untilT + 1.5 }
end

local function root(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function setHits(player: Player, n: number)
	if player:GetAttribute("Hits") ~= n then player:SetAttribute("Hits", n) end
end

local function knockOut(player: Player)
	hits[player] = nil
	setHits(player, 0)
	down[player] = { untilT = os.clock() + Config.Knockout.decide, buying = false, buyEnd = 0 }
	player:SetAttribute("KnockedOut", true)
	local r = root(player)
	if r then r.Anchored = true end
	Remotes.Get("Knockout"):FireClient(player, "down", Config.Knockout.decide)
	local RunManager = require(script.Parent.RunManager) :: any
	require(script.Parent.AnalyticsServer).Funnel(player, "Knockout", 1, "Field " .. RunManager.Current())
end

-- what is "giveup" when they pressed Give up, nil when the countdown ran out
local function lose(player: Player, what: string?)
	if not down[player] then return end
	down[player] = nil
	player:SetAttribute("KnockedOut", nil)
	local RunManager = require(script.Parent.RunManager) :: any
	local Analytics = require(script.Parent.AnalyticsServer)
	local p = RunManager.Current()
	Analytics.Event(player, "Run End", math.floor(RunManager.Run.elapsed / 60), "Lost: knocked out", "Field " .. p, if what == "giveup" then "Gave up" else "Time ran out")
	Analytics.Field(player, "fail", p)
	Analytics.Leaving(player, "Lost the run (knocked out)")
	require(script.Parent.ProgressionServer).DropRun(player, RunManager.Run.id)
	RunManager.Members[player.UserId] = nil
	-- nobody else carries the run on: the saved run is gone for good
	if #Players:GetPlayers() <= 1 then RunManager.Lost() end
	Remotes.Get("Knockout"):FireClient(player, "lost")
	task.delay(Config.Knockout.lostScreen, function()
		if player.Parent == nil then return end
		local ok, err = pcall(function() TeleportService:TeleportAsync(Config.Places.Lobby, { player }) end)
		if not ok then warn("[Knockout] back to lobby: " .. tostring(err)) end
	end)
end

-- Did this sheep's latest charge hit anybody? (MegaServer: a miss is a dodge)
function Knockout.Landed(id: number): boolean
	local c = charges[id]
	return c ~= nil and landed[id] == c.n
end

function Knockout.IsDown(player: Player): boolean
	return down[player] ~= nil
end

-- The Revive product went through (MonetizationServer). False if there was nothing to revive.
function Knockout.Revive(player: Player): boolean
	if not down[player] then return false end
	down[player] = nil
	player:SetAttribute("KnockedOut", nil)
	local r = root(player)
	if r then r.Anchored = false end
	safeUntil[player] = os.clock() + Config.Knockout.safe
	Remotes.Get("Knockout"):FireClient(player, "revived")
	require(script.Parent.AnalyticsServer).Funnel(player, "Knockout", 3)
	return true
end

-- The Robux prompt is open: the countdown waits (up to a minute), so nobody pays for a run that already ended.
function Knockout.Buying(player: Player, on: boolean)
	local d = down[player]
	if not d then return end
	d.buying = on
	if on then
		d.buyEnd = os.clock() + 60
		require(script.Parent.AnalyticsServer).Funnel(player, "Knockout", 2)
	else
		d.untilT = math.max(d.untilT, os.clock() + 3)
	end
end

local function hit(player: Player, id: number)
	if down[player] or os.clock() < (safeUntil[player] or 0) then return end
	local c = charges[id]
	if not c or os.clock() > c.untilT then return end
	local mine = counted[player] or {}
	counted[player] = mine
	if mine[id] == c.n then return end
	local Flock = require(script.Parent.FlockServer) :: any
	local s = Flock.Sheep[if id == 0 then Config.MegaId else id]
	local r = root(player)
	if not s or not r then return end
	local at = Flock.PosV(s)
	local reach = if id == 0 then Config.Boss.waveRange + 25 else s.radius + 30
	if Vector3.new(r.Position.X - at.X, 0, r.Position.Z - at.Z).Magnitude > reach then return end
	mine[id] = c.n
	landed[id] = c.n
	local now = os.clock()
	local list = hits[player] or {}
	table.insert(list, now)
	hits[player] = list
	setHits(player, #list)
	if #list >= Config.Knockout.hits then knockOut(player) end
end

function Knockout.Init() end

function Knockout.Start()
	RemoteGuard.Bind(Remotes.Get("Rammed"), {
		minInterval = 0, -- each charge counts once, so the handler limits itself
		validate = function(_, id) return RemoteGuard.IsNumber(id, 0, 100000) end,
		handler = hit,
	})
	RemoteGuard.Bind(Remotes.Get("Knockout"), {
		minInterval = 1,
		validate = function(_, what) return what == "giveup" end,
		handler = lose,
	})
	Players.PlayerRemoving:Connect(function(p)
		hits[p], counted[p], safeUntil[p] = nil, nil, nil
		if down[p] then
			-- leaving while knocked out loses the run (RunManager's OnLeave drops it from their list)
			down[p] = nil
			local RunManager = require(script.Parent.RunManager) :: any
			RunManager.Members[p.UserId] = nil
			if #Players:GetPlayers() <= 1 then RunManager.Lost() end
		end
	end)
	-- old hits wear off; a countdown that ran out loses the run
	task.spawn(function()
		while true do
			task.wait(0.5)
			local now = os.clock()
			for plr, list in hits do
				while list[1] and now - list[1] >= Config.Knockout.window do table.remove(list, 1) end
				setHits(plr, #list)
				if #list == 0 then hits[plr] = nil end
			end
			for plr, d in down do
				if (not d.buying and now >= d.untilT) or (d.buying and now >= d.buyEnd) then lose(plr) end
			end
		end
	end)
end

return Knockout
