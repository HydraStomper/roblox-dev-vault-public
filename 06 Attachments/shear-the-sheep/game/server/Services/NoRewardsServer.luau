--!strict
-- NoRewardsServer: Task A, Phase 0. A Studio-only test of the game with every reward taken away, to see if the play itself is fun
-- (owner, 2026-11-08: "keep the real game's coins, badges and rewards, and use No Rewards only as a Studio test mode").
-- Turn it on by setting workspace attribute DevNoRewards = true in Studio before pressing Play. It never runs in a live game.
-- While on: no gems, badges or goals (ProgressionServer and ObjectiveServer ask NoRewards.On), coins are hidden on screen (RunState NoRewards),
-- each gate opens by itself after Config.NoRewards.gateSheep sheep in the field, and each new field hands over that field's tool and basket.
-- It also counts what players do (snips, sheep, sells, throws) and prints a line a minute, so a test run can be measured. The counts run
-- in every Studio test; the printing only with DevNoRewards or DevMetrics on.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local NoRewards = {}
NoRewards.On = false

local counts: { [string]: number } = {}
local firsts: { [string]: number } = {}
local started = 0

function NoRewards.Count(_player: Player, key: string)
	counts[key] = (counts[key] or 0) + 1
	if not firsts[key] and started > 0 then firsts[key] = math.floor(os.clock() - started) end
end

local function line(): string
	local mins = math.max((os.clock() - started) / 60, 0.01)
	local parts = { string.format("%.1f min", mins) }
	for _, k in { "snips", "sheep", "sparkles", "sells", "stomps" } do
		local n = counts[k] or 0
		table.insert(parts, string.format("%s %d (%.1f/min, first at %ss)", k, n, n / mins, tostring(firsts[k] or "-")))
	end
	return table.concat(parts, " | ")
end

function NoRewards.Report(): string
	return line()
end

function NoRewards.Init()
	NoRewards.On = RunService:IsStudio() and workspace:GetAttribute("DevNoRewards") == true
end

function NoRewards.Start()
	if not RunService:IsStudio() then return end
	local RunManager = require(script.Parent.RunManager)
	local state = ReplicatedStorage:WaitForChild("RunState")
	state:SetAttribute("NoRewards", NoRewards.On)
	local function go()
		started = os.clock()
		-- prints a line a minute while measuring
		task.spawn(function()
			while true do
				task.wait(60)
				if NoRewards.On or workspace:GetAttribute("DevMetrics") == true then print("[Metrics] " .. line()) end
			end
		end)
		if not NoRewards.On then return end
		print("[NoRewards] on: no coins, gems, badges or goals; gates open after " .. Config.NoRewards.gateSheep .. " sheep")
		local Shear = require(script.Parent.ShearServer)
		local function gear(p: number)
			for _, plr in Players:GetPlayers() do
				local rp = RunManager.RP(plr)
				if rp then
					local t = Config.Tools[Config.NoRewards.gear[p]]
					local c = Config.Carriers[Config.NoRewards.basket[p]]
					if (Config.ToolIndex[rp.tool] or 1) < Config.NoRewards.gear[p] then rp.tool = t.id end
					if (Config.CarrierIndex[rp.carrier] or 1) < Config.NoRewards.basket[p] then rp.carrier = c.id end
					Shear.GiveTools(plr)
					RunManager.Refresh(plr)
				end
			end
		end
		task.spawn(function()
			while true do
				task.wait(0.5)
				local p = RunManager.Current()
				local count = (Config.Pastures[p] :: any).count
				if p < 8 and count - RunManager.Run.left[p] >= Config.NoRewards.gateSheep then
					RunManager.OpenTo(p + 1)
					local Remotes = require(Shared:WaitForChild("Remotes"))
					Remotes.Get("GateOpened"):FireAllClients(p, p + 1, 0)
					print(string.format("[NoRewards] gate %d opened at %ds | %s", p + 1, math.floor(os.clock() - started), line()))
					gear(p + 1)
				end
			end
		end)
	end
	if RunManager.Run.begun then go() else RunManager.Started:Connect(go) end
	-- gear for whoever joins
	RunManager.PlayerReady:Connect(function(player)
		if not NoRewards.On then return end
		task.wait(0.5)
		local rp = RunManager.RP(player)
		local p = RunManager.Current()
		if rp then
			rp.tool = Config.Tools[math.max(Config.ToolIndex[rp.tool] or 1, Config.NoRewards.gear[p])].id
			rp.carrier = Config.Carriers[math.max(Config.CarrierIndex[rp.carrier] or 1, Config.NoRewards.basket[p])].id
			require(script.Parent.ShearServer).GiveTools(player)
			RunManager.Refresh(player)
		end
	end)
end

return NoRewards
