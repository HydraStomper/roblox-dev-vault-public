--!strict
-- ObjectiveServer: short goals in a row, two at a time on the HUD, each with a small gem reward. Counts come from the real run numbers, so nothing can be missed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RunManager = require(script.Parent.RunManager)
local Progression = require(script.Parent.ProgressionServer)

local Objective = {}

local SHOWN = 2

local function have(rp: any, o: any): number
	if o.kind == "sheep" then return rp.sheep or 0 end
	if o.kind == "sold" then return rp.sold end
	if o.kind == "field" then return RunManager.Current() end
	if o.kind == "tool" then return Config.ToolIndex[rp.tool] or 1 end
	if o.kind == "basket" then return Config.CarrierIndex[rp.carrier] or 1 end
	return 0
end

local function send(player: Player, rp: any)
	local list = {}
	local i = rp.goal or 1
	while #list < SHOWN and Config.Objectives[i] do
		local o = Config.Objectives[i]
		table.insert(list, { text = o.text, have = math.min(have(rp, o), o.need), need = o.need, kind = o.kind })
		i += 1
	end
	Remotes.Get("Objectives"):FireClient(player, list)
end

local function check(player: Player)
	local rp = RunManager.RP(player) :: any
	if not rp or require(script.Parent.NoRewardsServer).On then return end -- the No Rewards test has no goals
	rp.goal = rp.goal or 1
	-- the two showing can finish in any order: the first one done moves the list on
	local changed = false
	local o = Config.Objectives[rp.goal]
	while o and have(rp, o) >= o.need do
		Progression.AddGems(player, o.gems)
		rp.gems += o.gems
		Remotes.Get("ObjectiveDone"):FireClient(player, o.text, o.gems)
		rp.goal += 1
		o = Config.Objectives[rp.goal]
		changed = true
	end
	local stamp = rp.goalStamp
	local now = {}
	for i = rp.goal, rp.goal + SHOWN - 1 do
		local q = Config.Objectives[i]
		if q then table.insert(now, tostring(math.min(have(rp, q), q.need))) end
	end
	local text = table.concat(now, ",")
	if changed or text ~= stamp then
		rp.goalStamp = text
		send(player, rp)
	end
end

function Objective.Init() end

function Objective.Start()
	RunManager.PlayerReady:Connect(function(player)
		local rp = RunManager.RP(player) :: any
		rp.goalStamp = nil
		check(player)
	end)
	task.spawn(function()
		while true do
			task.wait(0.6)
			for _, player in Players:GetPlayers() do check(player) end
		end
	end)
end

return Objective
