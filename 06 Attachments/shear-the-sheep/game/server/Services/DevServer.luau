--!strict
-- DevServer: Studio only. A BindableFunction for play tests, so a test can jump ahead through the game's real functions.
-- It does nothing online: no remote reaches it and it is only created in Studio.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Dev = {}

function Dev.Init() end

function Dev.Start()
	if not RunService:IsStudio() then return end
	local Progression = require(script.Parent.ProgressionServer)
	if not script.Parent:FindFirstChild("RunManager") then
		-- the lobby only needs gems for its screens
		local lobby = Instance.new("BindableFunction")
		lobby.Name = "Dev"
		lobby.OnInvoke = function(cmd: string, a: any, b: any): any
			local player = Players:GetPlayers()[1]
			if cmd == "gems" then
				Progression.AddGems(player, a)
				Progression.Sync(player)
			elseif cmd == "testsave" then
				require(script.Parent.LobbyServer).TestSave(player, a, b)
			elseif cmd == "group" then
				Progression.TestGroup = a
			elseif cmd == "groupreset" then
				(Progression.Data(player) :: any).groupClaimed = false
			elseif cmd == "intro" then
				-- test a brand-new player's lobby (the guide to the pads shows only before the first run)
				(Progression.Data(player) :: any).introStarted = a == true
				Progression.Sync(player)
			elseif cmd == "data" then
				return Progression.Data(player)
			end
			return true
		end
		lobby.Parent = ServerStorage
		return
	end
	local RunManager = require(script.Parent.RunManager)
	local Flock = require(script.Parent.FlockServer)
	local Shear = require(script.Parent.ShearServer)
	local bf = Instance.new("BindableFunction")
	bf.Name = "Dev"
	bf.OnInvoke = function(cmd: string, a: any, b: any): any
		local player = Players:GetPlayers()[1]
		if cmd == "coins" then
			RunManager.AddCoins(player, a)
		elseif cmd == "newbie" then
			local d = Progression.Data(player) :: any
			d.tutorial = false
			player:SetAttribute("CanSkipTutorial", a == true)
			Progression.Sync(player)
		elseif cmd == "gems" then
			Progression.AddGems(player, a)
			Progression.Sync(player)
		elseif cmd == "clear" then
			-- shear pasture a down to b sheep left, through the real damage code
			local keep = b or 0
			local list = Flock.ByPasture[a]
			local left = 0
			for _, s in list do if s.left > 0 then left += 1 end end
			for _, s in list do
				if left <= keep then break end
				if s.left > 0 then
					for i = 1, s.tufts do
						(RunManager.RP(player) :: any).carry = 0
						Shear.Hit(s, i, 255, player)
					end
					left -= 1
				end
			end
		elseif cmd == "mega" then
			local s = Flock.Sheep[801]
			local n = 0
			for i = 1, s.tufts do
				if s.left <= a then break end
				if buffer.readu8(s.hp, i - 1) > 0 then
					Shear.Hit(s, i, 255, player)
					n += 1
				end
			end
			return n
		elseif cmd == "tp" then
			player.Character:PivotTo(CFrame.new(a))
		elseif cmd == "masktest" then
			-- saved tuft masks must read back exactly, or Continue would change the flock
			local bad, tested = 0, 0
			for _, s in Flock.Sheep do
				local m = Flock.MaskOf(s)
				if m then
					tested += 1
					for i = 1, s.tufts do
						if Flock.MaskGet(m, i) ~= (buffer.readu8(s.hp, i - 1) == 0) then bad += 1 end
					end
				end
			end
			return { tested = tested, bad = bad }
		elseif cmd == "save" then
			RunManager.Save()
			return RunManager.ReadSave()
		elseif cmd == "data" then
			return Progression.Data(player)
		elseif cmd == "gate" then
			return RunManager.OpenGate(player, a)
		elseif cmd == "state" then
			local rp = RunManager.RP(player) :: any
			return { coins = rp.coins, carry = rp.carry, tool = rp.tool, carrier = rp.carrier, gems = player:GetAttribute("Gems"), left = RunManager.Run.left, open = RunManager.Run.open, megaDown = RunManager.Run.megaDown, finished = RunManager.Run.finished, elapsed = RunManager.Run.elapsed, sold = rp.sold, slot = rp.equipped }
		end
		return true
	end
	bf.Parent = ServerStorage
end

return Dev
