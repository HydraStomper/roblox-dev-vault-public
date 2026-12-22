--!strict
-- MusicDirector (client, Lobby / Checkpoint / Racing): the one place that decides which music plays outside the car
-- radio. Lobby: a bouncy menu loop. Checkpoint: a playful shift loop for the whole mode. Racing: a driving loop from
-- GO until the run or the race ends. While a loop is on, the player attribute MusicLock is set so the car radio
-- (RadioController) stays quiet, and it comes back when the lock is cleared. Free Roam and Bike keep the radio only.
-- Everything goes through SoundKit.PlayMusic (1.5 s crossfade, Music group, duck under rewards, Music slider).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))

local MusicDirector = {}
local player = Players.LocalPlayer

local function loop(name: string?)
	player:SetAttribute("MusicLock", name ~= nil)
	UIKit.sounds:PlayMusic(name)
end

function MusicDirector.Start()
	local mode = PlaceConfig.mode()
	if mode == "Lobby" then
		UIKit.sounds:PlayMusic("MusicLobby")
	elseif mode == "Checkpoint" then
		loop("MusicCheckpoint")
	elseif mode == "Racing" then
		Remotes.Get("Race").OnClientEvent:Connect(function(msg: any)
			if type(msg) ~= "table" then return end
			if msg.type == "Go" then
				loop("MusicRace")
			elseif msg.type == "Finish" or msg.type == "Ended" then
				loop(nil)
			end
		end)
	end
end

return MusicDirector
