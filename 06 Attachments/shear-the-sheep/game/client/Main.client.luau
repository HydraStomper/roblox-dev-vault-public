--!strict
-- The only client script. Requires every module in Controllers, then Init on all, then Start on all.
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Controllers = script.Parent:WaitForChild("Controllers")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Store = require(Shared:WaitForChild("Store"))

task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
		if ok then break end
		task.wait(0.5)
	end
end)

Store.Start()

local order = { "Fx", "FlockClient", "WoolClient" }
local mods: { [string]: any } = {}
local function load(mod: Instance)
	if not mod:IsA("ModuleScript") or mods[mod.Name] then return end
	local ok, m = pcall(require, mod)
	if ok then mods[mod.Name] = m else warn("[Client] failed to load " .. mod.Name .. ": " .. tostring(m)) end
end
for _, name in order do
	local mod = Controllers:FindFirstChild(name)
	if mod then load(mod) end
end
for _, mod in Controllers:GetChildren() do load(mod) end
for name, m in mods do
	if m.Init then
		local ok, err = pcall(m.Init)
		if not ok then warn("[Client] Init failed " .. name .. ": " .. tostring(err)) end
	end
end
for name, m in mods do
	if m.Start then
		task.spawn(function()
			local ok, err = pcall(m.Start)
			if not ok then warn("[Client] Start failed " .. name .. ": " .. tostring(err)) end
		end)
	end
end
_G.StsClient = mods
