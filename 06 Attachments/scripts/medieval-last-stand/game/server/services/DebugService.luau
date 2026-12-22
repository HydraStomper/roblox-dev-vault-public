--!strict
-- DebugService (SERVER, Studio only): extra test commands on ServerStorage.MLS_Debug (made by MatchService).
--   ("Item", "Potion" | "Bandage")  every player gets one in the bag
--   ("Drop", "Potion" | "Bandage" | weaponType)  puts that drop on the ground 5 studs in front of every player
--   ("BotShoot", weaponType)  the nearest bot takes that ranged weapon and shoots at player 1 once
--   ("Teleport", Vector3)  player 1 jumps there (with anti-cheat grace)
-- Does nothing in a live game.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local FighterService = require(script.Parent.FighterService)
local LootService = require(script.Parent.LootService)
local RangedService = require(script.Parent.RangedService)
local MovementService = require(script.Parent.MovementService)

local DebugService = {}

local function nearestBot(to: Vector3): FighterService.Fighter?
	local best: FighterService.Fighter? = nil
	local bestDistance = math.huge
	for _, f in FighterService.All() do
		if not f.player and f.alive and f.inMatch then
			local d = (f.root.Position - to).Magnitude
			if d < bestDistance then best, bestDistance = f, d end
		end
	end
	return best
end

function DebugService.Start()
	if not RunService:IsStudio() then return end
	local event = ServerStorage:WaitForChild("MLS_Debug", 30)
	if not event or not event:IsA("BindableEvent") then return end
	event.Event:Connect(function(command: string, value: any)
		if command == "Item" then
			for _, player in Players:GetPlayers() do
				local f = FighterService.FromPlayer(player)
				if f then FighterService.AddItem(f, value) end
			end
		elseif command == "Drop" then
			for _, player in Players:GetPlayers() do
				local f = FighterService.FromPlayer(player)
				if f then
					local at = f.root.Position + f.root.CFrame.LookVector * 5 - Vector3.new(0, 3, 0)
					if value == "Potion" or value == "Bandage" then
						LootService.Drop(value, at, nil)
					else
						LootService.Drop("Weapon", at, value)
					end
				end
			end
		elseif command == "Teleport" and typeof(value) == "Vector3" then
			local player = Players:GetPlayers()[1]
			if player and player.Character then
				MovementService.Allow(player, 3)
				player.Character:PivotTo(CFrame.new(value))
			end
		elseif command == "BotShoot" then
			local player = Players:GetPlayers()[1]
			local target = player and FighterService.FromPlayer(player)
			local bot = target and nearestBot(target.root.Position)
			if target and bot then
				FighterService.GiveFloorWeapon(bot, value)
				bot.lockedUntil = 0
				local from = bot.root.Position + Vector3.new(0, 1.4, 0) + bot.root.CFrame.LookVector * 1.6
				RangedService.Shoot(bot, (target.root.Position + Vector3.new(0, 0.5, 0) - from).Unit, 1)
			end
		end
	end)
end

return DebugService
