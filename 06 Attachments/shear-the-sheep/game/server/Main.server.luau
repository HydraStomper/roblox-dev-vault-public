--!strict
-- The only server Script. Requires every module in Services, then Init on all, then Start on all.
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
Remotes.Init()

local services: { [string]: any } = {}
for _, mod in ServerScriptService:WaitForChild("Services"):GetChildren() do
	if mod:IsA("ModuleScript") then
		local ok, result = pcall(require, mod)
		if ok then services[mod.Name] = result else warn("[Main] failed to load " .. mod.Name .. ": " .. tostring(result)) end
	end
end
for name, svc in services do
	if svc.Init then
		local ok, err = pcall(svc.Init)
		if not ok then warn("[Main] Init failed " .. name .. ": " .. tostring(err)) end
	end
end
for name, svc in services do
	if svc.Start then
		task.spawn(function()
			local ok, err = pcall(svc.Start)
			if not ok then warn("[Main] Start failed " .. name .. ": " .. tostring(err)) end
		end)
	end
end
