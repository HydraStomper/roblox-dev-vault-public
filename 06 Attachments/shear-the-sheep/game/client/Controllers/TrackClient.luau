--!strict
-- TrackClient (owner, 2026-11-10: funnels): tells AnalyticsServer which screen opened, and when every screen is closed again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Kit = require(Shared:WaitForChild("UI"):WaitForChild("Kit"))

local TrackClient = {}

function TrackClient.Start()
	local track = Remotes.Get("Track")
	Kit.Opened:Connect(function(name: string) track:FireServer("open", name) end)
	Kit.Changed:Connect(function()
		if not Kit.AnyOpen() then track:FireServer("close", "") end
	end)
end

return TrackClient
