--!strict
-- Main: the only server script. Decides this server's mode (Shared.PlaceConfig.pick) and publishes it as the
-- Workspace attribute "Mode", then loads the modules in Services that run in that mode, then Init, then Start.
-- In a reserved server the mode comes with the first player, who arrived before the mode's spawn existed: they are
-- respawned once the mode is running.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local PlaceConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlaceConfig"))
local waited = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
Workspace:SetAttribute("Mode", PlaceConfig.pick())
local container = game:GetService("ServerScriptService"):WaitForChild("Services")
local modules: { [string]: any } = {}
for _, mod in container:GetChildren() do
	if mod:IsA("ModuleScript") and PlaceConfig.runs(mod.Name) then
		local ok, result = pcall(require, mod)
		if ok then modules[mod.Name] = result else warn("Failed to load", mod.Name, result) end
	end
end
for _, m in modules do
	if m.Init then m.Init() end
end
for _, m in modules do
	if m.Start then task.spawn(m.Start) end
end
if waited then
	task.wait(1)
	for _, p in Players:GetPlayers() do
		if p.Character then p:LoadCharacter() end
	end
end
