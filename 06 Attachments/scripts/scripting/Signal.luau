--!strict
-- Signal: lightweight custom event. Handlers run in their own thread (task.spawn).
export type Connection = { Connected: boolean, Disconnect: (self: Connection) -> () }
type Handler = (...any) -> ()
type Node = { fn: Handler, connected: boolean, signal: any }

local Signal = {}
Signal.__index = Signal

local ConnMethods = {}
ConnMethods.__index = ConnMethods
function ConnMethods.Disconnect(self: any)
	if not self.Connected then return end
	self.Connected = false
	local list = self._signal._handlers
	local i = table.find(list, self)
	if i then table.remove(list, i) end
end

function Signal.new()
	return setmetatable({ _handlers = {} :: { any }, _destroyed = false }, Signal)
end

function Signal.Connect(self: any, fn: Handler): Connection
	local conn = setmetatable({ Connected = true, _fn = fn, _signal = self }, ConnMethods)
	table.insert(self._handlers, conn)
	return conn :: any
end

function Signal.Once(self: any, fn: Handler): Connection
	local conn: any
	conn = self:Connect(function(...)
		conn:Disconnect()
		fn(...)
	end)
	return conn
end

function Signal.Fire(self: any, ...: any)
	for _, conn in table.clone(self._handlers) do
		if conn.Connected then task.spawn(conn._fn, ...) end
	end
end

function Signal.Wait(self: any): ...any
	local co = coroutine.running()
	self:Once(function(...) task.spawn(co, ...) end)
	return coroutine.yield()
end

function Signal.Destroy(self: any)
	for _, conn in table.clone(self._handlers) do conn:Disconnect() end
	self._destroyed = true
end

return Signal
