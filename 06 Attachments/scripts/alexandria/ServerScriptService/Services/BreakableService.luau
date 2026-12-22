--!strict
-- BreakableService (server): street furniture tagged "Breakable" (lamp posts, benches) is knocked over when a vehicle
-- drives into it, vanishes in a puff of dust and stands up again later. The driver's client sees the hit first and
-- plays it at once (Controllers.BreakableController); the server checks the claim, then sets the model's "Broken"
-- attribute so every player sees the fall. Vehicles pass through breakables (collision groups); people on foot do not.
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)

local TAG = "Breakable"
local RESPAWN = 25 -- seconds before a knocked-over piece stands up again
local CLEAR_RADIUS = 6 -- ...and only when no vehicle or person is this close to it
local REACH = 12 -- studs of lag allowed between the vehicle and the piece
local MIN_SPEED = 2 -- studs per second the server must see the vehicle move
local HIDE_AFTER = 1.2 -- the server hides the parts once every client has played the fall
local BUCKET = 8 -- breaks per second one player may claim (several pieces can be hit in one frame)

local BreakableService = {}
local tokens: { [Player]: number } = {}
local lastFill: { [Player]: number } = {}

local function vehicleOf(player: Player): Model?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local model = seat and seat.Parent
	if model and model:IsA("Model") and CollectionService:HasTag(model, "Vehicle") then return model end
	return nil
end

-- distance from a point to the model's bounding box (0 inside it)
local function distanceToBox(model: Model, p: Vector3): number
	local cf, size = model:GetBoundingBox()
	local l = cf:PointToObjectSpace(p)
	local h = size / 2
	local c = Vector3.new(math.clamp(l.X, -h.X, h.X), math.clamp(l.Y, -h.Y, h.Y), math.clamp(l.Z, -h.Z, h.Z))
	return (l - c).Magnitude
end

local function setup(inst: Instance)
	if not inst:IsA("Model") or not inst:IsDescendantOf(Workspace) then return end
	for _, p in inst:GetDescendants() do
		if p:IsA("BasePart") then
			if p:GetAttribute("BaseTransparency") == nil then
				p:SetAttribute("BaseTransparency", p.Transparency)
				p:SetAttribute("BaseCollide", p.CanCollide)
			end
			if p:GetAttribute("BaseCollide") then p.CollisionGroup = "Breakable" end
		end
	end
	if inst:GetAttribute("Broken") == nil then inst:SetAttribute("Broken", false) end
end

local function setParts(model: Model, broken: boolean, hide: boolean)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local collide = p:GetAttribute("BaseCollide") == true
			p.CanCollide = collide and not broken
			p.CanQuery = collide and not broken
			if hide or not broken then
				local base = p:GetAttribute("BaseTransparency")
				p.Transparency = if broken then 1 else (if typeof(base) == "number" then base else 0)
			end
		end
	end
end

local function clear(model: Model): boolean
	for _, v in CollectionService:GetTagged("Vehicle") do
		if v:IsA("Model") and v.PrimaryPart and distanceToBox(model, v.PrimaryPart.Position) < CLEAR_RADIUS + v.PrimaryPart.Size.Magnitude / 2 then return false end
	end
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and distanceToBox(model, root.Position) < CLEAR_RADIUS then return false end
	end
	return true
end

local function restore(model: Model)
	while model.Parent and not clear(model) do task.wait(2) end
	if not model.Parent then return end
	setParts(model, false, true)
	model:SetAttribute("Broken", false)
end

local function knock(model: Model, dir: Vector3)
	model:SetAttribute("FallDir", dir)
	model:SetAttribute("Broken", true)
	setParts(model, true, false) -- passable at once, still visible while clients play the fall
	task.delay(HIDE_AFTER, function()
		if model:GetAttribute("Broken") then setParts(model, true, true) end
	end)
	task.delay(RESPAWN, restore, model)
end

function BreakableService.Init()
	for _, g in { "Vehicle", "Breakable" } do
		if not PhysicsService:IsCollisionGroupRegistered(g) then PhysicsService:RegisterCollisionGroup(g) end
	end
	PhysicsService:CollisionGroupSetCollidable("Vehicle", "Breakable", false)
	Remotes.Init({ "BreakHit" })
end

function BreakableService.Start()
	-- every part of a vehicle is in the Vehicle group, so cars drive through breakables instead of stopping dead
	local function vehicle(inst: Instance)
		for _, p in inst:GetDescendants() do
			if p:IsA("BasePart") then p.CollisionGroup = "Vehicle" end
		end
	end
	for _, v in CollectionService:GetTagged("Vehicle") do vehicle(v) end
	CollectionService:GetInstanceAddedSignal("Vehicle"):Connect(vehicle)
	for _, m in CollectionService:GetTagged(TAG) do setup(m) end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(setup)
	Players.PlayerRemoving:Connect(function(p)
		tokens[p] = nil
		lastFill[p] = nil
	end)

	RemoteGuard.Bind(Remotes.Get("BreakHit"), {
		minInterval = 0, -- the token bucket below limits the rate instead
		validate = function(_player: Player, model: any, dir: any): boolean
			return RemoteGuard.IsInstance(model, "Model") and RemoteGuard.IsVector3(dir)
		end,
		handler = function(player: Player, model: Model, dir: Vector3)
			local now = os.clock()
			local t = math.min(BUCKET, (tokens[player] or BUCKET) + (now - (lastFill[player] or now)) * BUCKET)
			lastFill[player] = now
			if t < 1 then
				tokens[player] = t
				return
			end
			tokens[player] = t - 1
			if not CollectionService:HasTag(model, TAG) or not model:IsDescendantOf(Workspace) or model:GetAttribute("Broken") then return end
			local v = vehicleOf(player)
			local hull = v and v.PrimaryPart
			if not hull then return end
			if hull.AssemblyLinearVelocity.Magnitude < MIN_SPEED then return end
			if distanceToBox(model, hull.Position) > hull.Size.Magnitude / 2 + REACH then return end
			local flat = Vector3.new(dir.X, 0, dir.Z)
			if flat.Magnitude < 0.1 then flat = hull.CFrame.LookVector * Vector3.new(1, 0, 1) end
			knock(model, flat.Unit)
		end,
	})
end

return BreakableService
