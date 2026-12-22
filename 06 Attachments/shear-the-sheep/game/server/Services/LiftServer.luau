--!strict
-- LiftServer: one lift (owner, Update 4). Slot 3 sets the deck down under the player, level with the ground. Holding Space (phone: Up) makes it rise, holding
-- Left Shift (phone: Down) makes it sink, and letting go stops it where it is. It tops out at Config.Lifts[1].height or under a roof. Slot 3 again folds it away.
-- The deck belongs to the player's physics, so the ride is smooth on their screen; the server sets the same target so it is the same for everyone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local PhysicsService = game:GetService("PhysicsService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))
local RunManager = require(script.Parent.RunManager)

local Lift = {}

local WALK_OFF = 16 -- further than this from the deck for a moment and it folds away
local HEADROOM = 7 -- room kept between the deck and a roof

type Active = { model: Model, deck: BasePart, align: AlignPosition, ground: number, folding: boolean }
local active: { [Player]: Active } = {}

local function remove(player: Player)
	local a = active[player]
	if a then
		active[player] = nil
		a.model:Destroy()
		player:SetAttribute("LiftUp", false)
	end
end

-- the highest the deck may go here: the lift's own top, or just under whatever is overhead
local function topOf(player: Player, a: Active): number
	local def = Config.Lifts[1]
	local top = a.ground + def.height
	local up = RaycastParams.new()
	up.FilterDescendantsInstances = { a.model, player.Character :: Model }
	up.RespectCanCollide = true
	local from = Vector3.new(a.deck.Position.X, a.deck.Position.Y + 1, a.deck.Position.Z)
	local hit = workspace:Raycast(from, Vector3.new(0, top - from.Y + HEADROOM, 0), up)
	if hit then top = math.min(top, hit.Position.Y - HEADROOM) end
	return math.max(top, a.ground)
end

local function fold(player: Player)
	local a = active[player]
	if not a or a.folding then return end
	a.folding = true
	a.align.Position = Vector3.new(a.deck.Position.X, a.ground, a.deck.Position.Z)
	task.delay((a.deck.Position.Y - a.ground) / Config.LiftSpeed + 0.4, function()
		if active[player] == a then remove(player) end
	end)
end

local function place(player: Player)
	local rp = RunManager.RP(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rp or not Config.LiftIndex[rp.lift] or not root then return end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Farm.Ground }
	local hit = workspace:Raycast(root.Position + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), params)
	local y = if hit then hit.Position.Y else root.Position.Y - 4
	local src = ReplicatedStorage.Assets.Gear:FindFirstChild("FarmLift") :: Model
	local model = src:Clone()
	model.Name = "Lift_" .. player.UserId
	local at = Vector3.new(root.Position.X, y, root.Position.Z)
	local deck = model:FindFirstChild("Deck") :: BasePart
	-- the column hangs below the deck, so at rest it is all underground and the deck's top is level with the ground
	model:PivotTo(CFrame.new(at))
	model:PivotTo(model:GetPivot() + Vector3.new(0, at.Y - (deck.Position.Y + deck.Size.Y / 2), 0))
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = d ~= deck
			d.CanCollide = d == deck
			d.CollisionGroup = "Lift" -- the deck starts level with the ground, and must rise out of it without catching
			if d ~= deck then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = deck, d
				w.Parent = d
			end
		end
	end
	local att = Instance.new("Attachment")
	att.Name = "Lift"
	att.Parent = deck
	local align = Instance.new("AlignPosition")
	align.Name = "Rise"
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.MaxVelocity = Config.LiftSpeed
	align.MaxForce = math.huge
	align.Responsiveness = 60
	align.Position = deck.Position
	align.Parent = deck
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = att
	turn.CFrame = CFrame.identity
	turn.MaxTorque = math.huge
	turn.Responsiveness = 60
	turn.Parent = deck
	local folder = workspace:FindFirstChild("Lifts") or Instance.new("Folder")
	folder.Name = "Lifts"
	folder.Parent = workspace
	model:SetAttribute("Ground", deck.Position.Y)
	model:SetAttribute("Owner", player.UserId)
	model.Parent = folder
	deck:SetNetworkOwner(player)
	active[player] = { model = model, deck = deck, align = align, ground = deck.Position.Y, folding = false }
	player:SetAttribute("LiftUp", true)
end

-- dir 1 rises, -1 sinks, 0 stops at the height the player's screen shows (clamped)
local function move(player: Player, dir: number, y: number?)
	local a = active[player]
	if not a or a.folding then return end
	local top = topOf(player, a)
	local target: number
	if dir > 0 then
		target = top
	elseif dir < 0 then
		target = a.ground
	else
		target = math.clamp(y or a.deck.Position.Y, a.ground, top)
	end
	a.model:SetAttribute("Top", top)
	a.align.Position = Vector3.new(a.deck.Position.X, target, a.deck.Position.Z)
end

function Lift.Init()
	pcall(function() PhysicsService:RegisterCollisionGroup("Lift") end)
	pcall(function() PhysicsService:RegisterCollisionGroup("Ground") end)
	PhysicsService:CollisionGroupSetCollidable("Lift", "Ground", false)
	for _, d in workspace:WaitForChild("Farm"):WaitForChild("Ground"):GetDescendants() do
		if d:IsA("BasePart") then d.CollisionGroup = "Ground" end
	end
end

function Lift.Start()
	RemoteGuard.Bind(Remotes.Get("UseLift"), {
		minInterval = 0.4,
		handler = function(player)
			if active[player] then fold(player) else place(player) end
		end,
	})
	-- press and release arrive close together, so no minimum gap: a dropped release would leave the lift running. A small bucket stops spam instead.
	local bucket: { [Player]: { n: number, t: number } } = {}
	Players.PlayerRemoving:Connect(function(p) bucket[p] = nil end)
	RemoteGuard.Bind(Remotes.Get("LiftMove"), {
		minInterval = 0,
		validate = function(_, dir, y)
			return type(dir) == "number" and (dir == 1 or dir == 0 or dir == -1) and (y == nil or RemoteGuard.IsNumber(y, -1e5, 1e5))
		end,
		handler = function(player, dir, y)
			local now = os.clock()
			local b = bucket[player] or { n = 12, t = now }
			b.n = math.min(12, b.n + (now - b.t) * 12)
			b.t = now
			bucket[player] = b
			if b.n < 1 and dir ~= 0 then return end -- a stop always gets through
			b.n = math.max(b.n - 1, 0)
			move(player, dir, y)
		end,
	})
	Players.PlayerRemoving:Connect(remove)
	task.spawn(function()
		while true do
			task.wait(1)
			for player, a in active do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not root or not a.deck.Parent then
					remove(player)
				else
					local d = Vector3.new(root.Position.X - a.deck.Position.X, 0, root.Position.Z - a.deck.Position.Z)
					if d.Magnitude > WALK_OFF then remove(player) end
				end
			end
		end
	end)
end

return Lift
