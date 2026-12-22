--!strict
-- Main: the only client script. Waits for the server to say this server's mode (Workspace attribute "Mode"), then
-- loads the modules in Controllers that run in that mode (Shared.PlaceConfig), then Init, then Start.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local PlaceConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlaceConfig"))
while Workspace:GetAttribute("Mode") == nil do
	Workspace:GetAttributeChangedSignal("Mode"):Wait()
end
local container = script.Parent:WaitForChild("Controllers")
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
