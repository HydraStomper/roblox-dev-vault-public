--!strict
-- Signal: a small local event for modules on the same side.
local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ _fns = {} :: { (...any) -> () } }, Signal)
end

function Signal.Connect(self: any, fn: (...any) -> ())
	table.insert(self._fns, fn)
	return {
		Disconnect = function()
			local i = table.find(self._fns, fn)
			if i then table.remove(self._fns, i) end
		end,
	}
end

function Signal.Fire(self: any, ...: any)
	for _, fn in table.clone(self._fns) do task.spawn(fn, ...) end
end

return Signal
