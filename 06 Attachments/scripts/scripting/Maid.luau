--!strict
-- Maid: collects things to clean up later (connections, instances, functions, objects with Destroy/Disconnect).
local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _tasks = {} :: { any } }, Maid)
end

function Maid.Give(self: any, item: any): any
	table.insert(self._tasks, item)
	return item
end

local function clean(item: any)
	local t = typeof(item)
	if t == "function" then
		item()
	elseif t == "RBXScriptConnection" then
		item:Disconnect()
	elseif t == "Instance" then
		item:Destroy()
	elseif t == "thread" then
		pcall(task.cancel, item)
	elseif t == "table" then
		if type(item.Destroy) == "function" then item:Destroy()
		elseif type(item.Disconnect) == "function" then item:Disconnect() end
	end
end

function Maid.Clean(self: any)
	local tasks = self._tasks
	self._tasks = {}
	for i = #tasks, 1, -1 do -- reverse order: last given is cleaned first
		clean(tasks[i])
	end
end

Maid.Destroy = Maid.Clean
return Maid
