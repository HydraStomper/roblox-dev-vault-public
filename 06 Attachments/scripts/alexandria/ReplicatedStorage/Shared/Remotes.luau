--!strict
-- Remotes: the server creates every RemoteEvent once at startup; the client fetches them by name.
-- One list of names = one place to see the whole client/server surface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}
local cached: Instance? = nil

-- SERVER. Each service calls it with its own names in Init; the folder is made once and missing remotes are added,
-- so the order services load in never matters. Returns the Remotes folder.
function Remotes.Init(names: { string }, parent: Instance?): Folder
	local host = parent or ReplicatedStorage
	local folder = host:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = host
	end
	for _, name in names do
		if not folder:FindFirstChild(name) then
			local r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = folder
		end
	end
	cached = folder
	return folder :: Folder
end

-- SERVER or CLIENT. Client waits (max 10 s) for the folder, then the remote.
function Remotes.Get(name: string, parent: Instance?): RemoteEvent
	local folder = cached or (parent or ReplicatedStorage):WaitForChild("Remotes", 10)
	assert(folder, "Remotes folder missing; did the server call Remotes.Init?")
	cached = folder
	local r = folder:WaitForChild(name, 10)
	assert(r and r:IsA("RemoteEvent"), "Remote missing: " .. name)
	return r :: RemoteEvent
end

return Remotes
