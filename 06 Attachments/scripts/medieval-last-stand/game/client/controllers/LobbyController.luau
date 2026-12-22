--!strict
-- LobbyController (CLIENT): the Sky Lobby stations. LobbyService puts a prompt on each station; using it here
-- opens that station's screen (attribute OpenScreen: Shop, Loadout, Locker, Mastery) or, at the campfire
-- (attribute Action = "AFK"), turns AFK mode on or off with a short note.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UI = script.Parent.Parent:WaitForChild("UI")
local Screens = require(UI:WaitForChild("Screens"))
local Popups = require(UI:WaitForChild("Popups"))
local HudController = require(script.Parent:WaitForChild("HudController"))

local LobbyController = {}

local player = Players.LocalPlayer

function LobbyController.Start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if player:GetAttribute("InMatch") == true then return end
		local screen = prompt:GetAttribute("OpenScreen")
		if type(screen) == "string" then
			-- still watching the match from the balcony: stop watching so the lobby screens show
			if Screens.IsOpen("Spectate") then HudController.SpectateAction:Fire("Stop") end
			if Screens.Current() ~= screen then Screens.Open(screen) end
		elseif prompt:GetAttribute("Action") == "AFK" then
			local on = player:GetAttribute("AFK") ~= true
			Remotes.Get("Afk"):FireServer(on)
			Popups.Note("CAMPFIRE", if on then "Resting: you skip the next match. Use the campfire again to play." else "Back in! You join the next match.")
		end
	end)
end

return LobbyController
