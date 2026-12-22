--!strict
-- SpectateController (CLIENT): after a knockout you are back on the lobby deck; this points your camera at
-- a fighter who is still in the match. Arrows change who you watch, Stop gives your own view back.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local HudController = require(script.Parent.HudController)

local SpectateController = {}

local player = Players.LocalPlayer
local match: Instance
local watching = false
local target: Model? = nil
local wantAfterRespawn = false

local function candidates(): { Model }
	local list: { Model } = {}
	for _, model in CollectionService:GetTagged("Fighter") do
		if model:IsA("Model") and model ~= player.Character and model:GetAttribute("InMatch") == true
			and model:GetAttribute("Down") ~= true and model:FindFirstChildOfClass("Humanoid") then
			table.insert(list, model)
		end
	end
	table.sort(list, function(a, b) return a.Name < b.Name end)
	return list
end

local function stop()
	watching = false
	target = nil
	HudController.SetSpectate(nil)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid then workspace.CurrentCamera.CameraSubject = humanoid end
end

local function step(direction: number)
	local list = candidates()
	if #list == 0 then
		stop()
		return
	end
	local index = if target then (table.find(list, target) or 0) else 0
	index = (index - 1 + direction) % #list + 1
	local model = list[index]
	target = model
	watching = true
	workspace.CurrentCamera.CameraSubject = model:FindFirstChildOfClass("Humanoid")
	HudController.SetSpectate((model:GetAttribute("FighterName") :: string?) or model.Name)
end

function SpectateController.Init()
	match = ReplicatedStorage:WaitForChild("Match")
end

function SpectateController.Start()
	HudController.SpectateAction:Connect(function(name: string)
		if name == "Start" or name == "Next" then
			step(1)
		elseif name == "Prev" then
			step(-1)
		else
			stop()
		end
	end)
	Remotes.Get("Notify").OnClientEvent:Connect(function(kind: string, _place: any, _total: any, _xp: any, _coins: any, won: any)
		if kind == "Results" and not won then wantAfterRespawn = true end
	end)
	player.CharacterAdded:Connect(function()
		if not wantAfterRespawn then return end
		wantAfterRespawn = false
		task.wait(0.6)
		if match:GetAttribute("State") == "Playing" then step(1) end
	end)
	match:GetAttributeChangedSignal("State"):Connect(function()
		if watching and match:GetAttribute("State") ~= "Playing" then stop() end
	end)
	-- keep watching someone who is still in the match
	while true do
		task.wait(0.5)
		if watching then
			local model = target
			if not model or not model.Parent or model:GetAttribute("InMatch") ~= true or model:GetAttribute("Down") == true then
				step(1)
			end
		end
	end
end

return SpectateController
