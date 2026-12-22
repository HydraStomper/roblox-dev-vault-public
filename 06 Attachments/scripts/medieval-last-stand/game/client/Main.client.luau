--!strict
-- Main (CLIENT): the only client script. Loads every module in Controllers: Init() on all, then Start() on all.
local folder = script.Parent:WaitForChild("Controllers")

local controllers: { [string]: any } = {}
for _, mod in folder:GetChildren() do
	if mod:IsA("ModuleScript") then
		local ok, result = pcall(require, mod)
		if ok then controllers[mod.Name] = result else warn("[Main] failed to load", mod.Name, result) end
	end
end
for name, controller in controllers do
	if controller.Init then
		local ok, err = pcall(controller.Init)
		if not ok then warn("[Main] Init failed:", name, err) end
	end
end
for _, controller in controllers do
	if controller.Start then task.spawn(controller.Start) end
end
