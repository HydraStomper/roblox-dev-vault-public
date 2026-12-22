--!strict
-- MovementService (SERVER): stops speed and teleport cheats. Players move their own characters, so the server
-- checks every Config.MoveCheckEvery seconds how far each one went sideways (Lib/MovementCheck).
--   A little too fast Config.MoveStrikes checks in a row (lag can cause one), or far too fast even once (over
--   Config.MoveHardSpeed studs/s: a teleport or a speed hack): put back on the last spot reached at a fair speed.
--   Config.MoveKickAfter put-backs within a minute: kicked with a friendly message, and logged.
-- The game's own teleports (spawn pads, the lobby, respawns) get Config.MoveGrace seconds of grace, and a
-- frozen (anchored) character is not checked.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local MovementCheck = require(ServerScriptService.Lib.MovementCheck)

local MovementService = {}

local check = MovementCheck.new({ maxSpeed = Config.SprintSpeed, tolerance = Config.MoveTolerance, strikesToFlag = Config.MoveStrikes })
local graceUntil: { [Player]: number } = {}
local lastGood: { [Player]: CFrame } = {}
local lastSeen: { [Player]: { pos: Vector3, t: number } } = {}
local corrections: { [Player]: { number } } = {}

-- Call after the game itself moves a player far (or let the state / respawn hooks below do it).
function MovementService.Allow(player: Player, seconds: number?)
	graceUntil[player] = os.clock() + (seconds or Config.MoveGrace)
	check:Reset(player)
	lastGood[player] = nil
	lastSeen[player] = nil
end

local function correct(player: Player, root: BasePart)
	local now = os.clock()
	local list = corrections[player] or {}
	corrections[player] = list
	table.insert(list, now)
	while list[1] and now - list[1] > 60 do table.remove(list, 1) end
	warn(string.format("[MovementService] %s moved too fast; put back (%d in the last minute)", player.Name, #list))
	local good = lastGood[player]
	if good then
		-- the player's computer moves its own character: take that over for a moment so the put-back sticks
		pcall(function() root:SetNetworkOwner(nil) end)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = good
		task.delay(0.4, function()
			if root.Parent and player.Parent and not root.Anchored then
				pcall(function() root:SetNetworkOwner(player) end)
			end
		end)
	end
	check:Reset(player)
	-- measure the next step from the spot we put them on
	lastSeen[player] = if good then { pos = good.Position, t = now } else nil
	if #list >= Config.MoveKickAfter then
		warn("[MovementService] kicked " .. player.Name .. " for repeated speed / teleport")
		player:Kick("You were moving too fast. Please rejoin and play fair!")
	end
end

local function step()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then continue end
		-- the owner flying, noclipping or running fast through the admin panel is left alone
		if root.Anchored or now < (graceUntil[player] or 0) or player:GetAttribute("AdminMove") == true then
			check:Reset(player)
			lastGood[player] = nil
			lastSeen[player] = nil
			continue
		end
		local position = root.Position
		local seen = lastSeen[player]
		lastSeen[player] = { pos = position, t = now }
		local speed = 0
		if seen and now > seen.t then
			speed = Vector3.new(position.X - seen.pos.X, 0, position.Z - seen.pos.Z).Magnitude / (now - seen.t)
		end
		local limit = math.max(Config.SprintSpeed, humanoid.WalkSpeed)
		local flagged = check:Check(player, position, now, limit)
		if flagged or speed > Config.MoveHardSpeed then
			correct(player, root)
		elseif seen and (check._strikes[player] or 0) == 0 then
			lastGood[player] = root.CFrame -- only a spot reached at a fair speed counts as good
		end
	end
end

function MovementService.Start()
	local function watch(player: Player)
		player.CharacterAdded:Connect(function() MovementService.Allow(player) end)
		player:GetAttributeChangedSignal("InMatch"):Connect(function() MovementService.Allow(player) end)
		MovementService.Allow(player)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do watch(player) end
	Players.PlayerRemoving:Connect(function(player)
		graceUntil[player], lastGood[player], lastSeen[player], corrections[player] = nil, nil, nil, nil
		check:Reset(player)
	end)
	-- every match step moves people (pads, lobby, results): everyone gets the grace
	local match = ReplicatedStorage:WaitForChild("Match")
	match:GetAttributeChangedSignal("State"):Connect(function()
		for _, player in Players:GetPlayers() do MovementService.Allow(player) end
	end)
	while true do
		task.wait(Config.MoveCheckEvery)
		step()
	end
end

return MovementService
