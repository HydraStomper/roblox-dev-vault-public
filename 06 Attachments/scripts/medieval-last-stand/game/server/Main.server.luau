--!strict
-- Main (SERVER): the only server Script. Creates the remotes and the replicated Match folder, then loads
-- every module in Services: Init() on all, then Start() on all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
Remotes.Init(Remotes.Names)

-- Match state the clients read (attributes replicate on their own, late joiners included).
local match = Instance.new("Folder")
match.Name = "Match"
match:SetAttribute("State", "Lobby") -- Lobby | Intermission | Countdown | Playing | Results
match:SetAttribute("Countdown", 0)
match:SetAttribute("Elapsed", 0)
match:SetAttribute("Alive", 0)
match:SetAttribute("Total", 0)
match:SetAttribute("Ready", 0)
match:SetAttribute("Winner", "")
match.Parent = ReplicatedStorage

local services: { [string]: any } = {}
for _, mod in ServerScriptService.Services:GetChildren() do
	if mod:IsA("ModuleScript") then
		local ok, result = pcall(require, mod)
		if ok then services[mod.Name] = result else warn("[Main] failed to load", mod.Name, result) end
	end
end
for name, svc in services do
	if svc.Init then
		local ok, err = pcall(svc.Init)
		if not ok then warn("[Main] Init failed:", name, err) end
	end
end
for _, svc in services do
	if svc.Start then task.spawn(svc.Start) end
end
