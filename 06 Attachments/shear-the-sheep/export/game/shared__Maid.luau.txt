--!strict
-- Maid: holds things to clean up and cleans them all at once.
local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _t = {} :: { any } }, Maid)
end

function Maid.Give(self: any, item: any): any
	table.insert(self._t, item)
	return item
end

function Maid.Clean(self: any)
	for _, item in self._t do
		local kind = typeof(item)
		if kind == "RBXScriptConnection" then
			item:Disconnect()
		elseif kind == "Instance" then
			item:Destroy()
		elseif kind == "function" then
			item()
		elseif kind == "thread" then
			task.cancel(item)
		end
	end
	table.clear(self._t)
end

return Maid
