--!strict
-- Remotes: the server creates every RemoteEvent once at startup; the client fetches them by name (vault module).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}
local cached: Instance? = nil

-- Client -> server: Attack(name), Block(on), Move(sprint, crouch), Loadout(primary, secondary), Switch(slot?), Afk(on),
--   UseItem("Potion" | "Bandage"), Shoot(direction, charge)
-- Server -> client: Fx(kind, ...), Notify(kind, ...)
-- Admin(action, targetUserId, a, b) / AdminData(kind, data): the owner's admin commands (AdminService)
Remotes.Names = { "Attack", "Block", "Move", "Loadout", "Switch", "Afk", "UseItem", "Shoot", "Fx", "Notify", "Shop", "Admin", "AdminData" }

-- SERVER, call once in Main before anything else.
function Remotes.Init(names: { string }, parent: Instance?): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in names do
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	folder.Parent = parent or ReplicatedStorage
	cached = folder
	return folder
end

-- SERVER or CLIENT. The client waits (max 10 s) for the folder, then the remote.
function Remotes.Get(name: string, parent: Instance?): RemoteEvent
	local folder = cached or (parent or ReplicatedStorage):WaitForChild("Remotes", 10)
	assert(folder, "Remotes folder missing; did the server call Remotes.Init?")
	cached = folder
	local r = folder:WaitForChild(name, 10)
	assert(r and r:IsA("RemoteEvent"), "Remote missing: " .. name)
	return r :: RemoteEvent
end

return Remotes
