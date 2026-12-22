--!strict
-- Remotes: the server creates every RemoteEvent once at startup; the client fetches them by name.
-- One list of names is the whole client/server surface. C = client asks, S = server tells.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

Remotes.Names = {
	-- run, client to server
	"Shear", "RequestTufts", "Equip", "ThrowBomb", "Buy", "SpawnWagon", "Drive", "FindSheep", "PlayAgain", "LeaveRun", "UseLift", "LiftMove", "IntroDone",
	-- both places, client to server
	"SpinClass", "StoreClass", "EquipClass", "BuyPerk", "AdminAsk", "ClaimDaily", "ClaimGroup", "Setting", "PromptBuy", "PickLook", "PartyCreate", "PartyLeave", "TutorialDone",
	-- server to client
	"TuftOff", "TuftState", "SheepDone", "SellFx", "GateOpened", "Toast", "ProfileSync", "RunSync",
	"SheepPing", "MegaEvent", "Ending", "Countdown", "Boards", "Spent", "Ready", "SpinResult", "Objectives", "ObjectiveDone", "AdminData",
}

local cached: Instance? = nil

function Remotes.Init(): Folder
	local old = ReplicatedStorage:FindFirstChild("Remotes")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in Remotes.Names do
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	folder.Parent = ReplicatedStorage
	cached = folder
	return folder
end

function Remotes.Get(name: string): RemoteEvent
	local folder = cached or ReplicatedStorage:WaitForChild("Remotes", 20)
	assert(folder, "Remotes folder missing")
	cached = folder
	local r = (folder :: Instance):WaitForChild(name, 10)
	assert(r and r:IsA("RemoteEvent"), "Remote missing: " .. name)
	return r :: RemoteEvent
end

return Remotes
