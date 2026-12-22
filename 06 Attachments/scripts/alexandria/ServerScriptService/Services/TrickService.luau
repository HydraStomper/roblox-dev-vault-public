--!strict
-- TrickService (server): pays the drift combo. It watches every driven taxi's own velocity (as the server sees it),
-- counts drifts with Shared.DriftScore and, when a combo ends, adds the coins and tells the driver ("Trick" remote:
-- { type = "DriftPaid", coins, total }). The client never sends a score, so it cannot be faked.
-- Close passes and air time are later additions to this service.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DriftScore = require(ReplicatedStorage.Shared.DriftScore)

local TrickService = {}
-- QuestService sets this: called when a drift combo was paid (player, coins)
TrickService.onDrift = nil :: ((player: Player, coins: number) -> ())?
local remote: RemoteEvent
local states: { [Player]: DriftScore.State } = {}
local TICK = 1 / 20

local function driving(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local model = seat and seat.Parent
	if seat and seat.Name == "DriveSeat" and model and model:IsA("Model") and CollectionService:HasTag(model, "Vehicle") then
		return model.PrimaryPart
	end
	return nil
end

local function pay(player: Player, s: DriftScore.State)
	local n = DriftScore.payout(s)
	DriftScore.reset(s)
	if n <= 0 then return end
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("Coins")
	if c and c:IsA("IntValue") then
		c.Value += n -- PlayerData copies leaderstats.Coins into the saved profile
		remote:FireClient(player, { type = "DriftPaid", coins = n, total = c.Value })
		local hook = TrickService.onDrift
		if hook then hook(player, n) end
	end
end

function TrickService.Init()
	remote = Remotes.Init({ "Trick" }):FindFirstChild("Trick") :: RemoteEvent
end

function TrickService.Start()
	Players.PlayerRemoving:Connect(function(p) states[p] = nil end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < TICK then return end
		local step = acc
		acc = 0
		for _, player in Players:GetPlayers() do
			local s = states[player]
			local hull = driving(player)
			if not hull then
				if s and s.active then
					if DriftScore.finish(s) == "bank" then pay(player, s) else DriftScore.reset(s) end
				end
				continue
			end
			if not s then
				s = DriftScore.new()
				states[player] = s
			end
			local st = s :: DriftScore.State
			local event = DriftScore.step(st, step, DriftScore.sliding(hull.AssemblyLinearVelocity, hull.CFrame.LookVector))
			if event == "bank" then
				pay(player, st)
			elseif event == "drop" then
				DriftScore.reset(st)
			end
		end
	end)
end

return TrickService
