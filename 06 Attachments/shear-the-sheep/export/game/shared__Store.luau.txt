--!strict
-- Store: the client's copy of what the server last said. Screens read it and redraw on Changed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(Shared:WaitForChild("Signal"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Store = {}
Store.Profile = {} :: any
Store.Run = {} :: any
Store.Changed = Signal.new()

function Store.Start()
	Remotes.Get("ProfileSync").OnClientEvent:Connect(function(p)
		Store.Profile = p
		Store.Changed:Fire()
	end)
	Remotes.Get("RunSync").OnClientEvent:Connect(function(r)
		Store.Run = r
		Store.Changed:Fire()
	end)
end

return Store
