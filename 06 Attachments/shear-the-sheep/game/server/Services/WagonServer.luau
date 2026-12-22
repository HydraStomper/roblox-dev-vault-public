--!strict
-- WagonServer: one wagon per player, spawned outside the Barn of the newest field. The driver's client steers it through constraints (network ownership),
-- which keeps driving smooth; the server checks speed. Wagon parts stay welded to one invisible Chassis, so wheels stay separate.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))
local RunManager = require(script.Parent.RunManager)
local Progression = require(script.Parent.ProgressionServer)
local Looks = require(script.Parent.LooksServer)

local Wagon = {}

export type W = { id: string, def: any, model: Model, root: BasePart, seat: VehicleSeat, capacity: number, load: number, bags: { [string]: number }, owner: Player }

local byOwner: { [Player]: W } = {}
local WHEEL_DROP = 1.845 -- the FarmTractor's wheel bottoms sit this far below its pivot (measured in Studio)
local CLEARANCE = 1.2 -- the body box's bottom stays this high above the wheel bottoms
local FOOT = 2 -- the round feet under the wheels, studs across

function Wagon.Of(player: Player): W?
	local w = byOwner[player]
	if w and w.seat.Occupant then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if w.seat.Occupant == hum then return w end
	end
	return nil
end

-- The wagon a player has out, driven or parked. It adds its room to what they can carry, so the wool you cut fills your basket, then the wagon.
function Wagon.Owned(player: Player): W?
	return byOwner[player]
end

-- Wagon Paints: everything but the wheels and the pony
local function paint(w: W)
	local parts = {}
	for _, d in w.model:GetChildren() do
		if d:IsA("MeshPart") then
			local keep = false
			for _, skip in Config.PaintSkips do
				if string.sub(d.Name, 1, #skip) == skip then keep = true end
			end
			if not keep then table.insert(parts, d) end
		end
	end
	Looks.Paint(parts, w.def.model, Looks.Pick(w.owner, "WagonPaints").color or w.def.skin)
end

local function build(player: Player, id: string): W
	local def = Config.Wagons[Config.WagonIndex[id]]
	local src = ReplicatedStorage.Assets.Wagons:FindFirstChild(def.model) :: Model
	local model = src:Clone()
	-- out of the Gear Shed's door (owner, Update 4), or out of the Barn's if the shed is missing
	local shed = workspace:FindFirstChild("GearShed") :: Model?
	local door = shed and shed.PrimaryPart and shed.PrimaryPart:FindFirstChild("WagonSpawn") :: Attachment?
	local at: CFrame
	if door then
		at = door.WorldCFrame
	else
		local field = RunManager.Current()
		local work = workspace.Farm:FindFirstChild(Config.Pastures[field].folder):FindFirstChild("Working") :: Folder
		at = (work:FindFirstChild("Barn" .. field) :: Model):GetPivot() * CFrame.new(0, 0, -34)
	end
	-- wheels on the ground: the lowest wheel point is WHEEL_DROP below the asset's pivot
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Farm.Ground }
	local hit = workspace:Raycast(at.Position + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), params)
	local groundY = if hit then hit.Position.Y else at.Position.Y - 3
	model:PivotTo(CFrame.new(at.X, groundY + WHEEL_DROP + 0.4, at.Z) * at.Rotation)
	model.Name = "Wagon_" .. player.UserId
	local e = model:GetExtentsSize()
	-- The body box rides above the wheels' bottoms, so it never scrapes the ground. Round feet under each wheel carry it: balls slide over bumps
	-- and seams where a box catches, and they sit exactly where the wheels touch, so the wheels never sink in (owner, Update 4: "it clips with the floor").
	local piv = model:GetPivot()
	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = Vector3.new(e.X - 1, 2, e.Z - 1)
	chassis.CFrame = piv * CFrame.new(0, -WHEEL_DROP + CLEARANCE + 1, 0)
	chassis.Transparency = 1
	chassis.CustomPhysicalProperties = PhysicalProperties.new(1.5, 0, 0, 100, 1)
	chassis.Parent = model
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 5) == "Wheel" then
			local r = math.min(d.Size.Y, d.Size.Z) / 2
			local foot = Instance.new("Part")
			foot.Name = "Foot" .. string.sub(d.Name, 6)
			foot.Shape = Enum.PartType.Ball
			foot.Size = Vector3.one * FOOT
			foot.Transparency = 1
			foot.CustomPhysicalProperties = PhysicalProperties.new(0.5, 0, 0, 100, 1)
			-- under the wheel's middle, its bottom level with the wheel's bottom
			foot.CFrame = CFrame.new(d.Position.X, d.Position.Y - r + FOOT / 2, d.Position.Z)
			foot.Parent = model
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = chassis, foot
			w.Parent = foot
		end
	end
	local seat: VehicleSeat? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= chassis and string.sub(d.Name, 1, 4) ~= "Foot" then
			d.Anchored = false
			d.Massless = true
			d.CanCollide = false
			if string.sub(d.Name, 1, 5) == "Wheel" then
				local m = Instance.new("Motor6D")
				m.Name = "Spin"
				m.Part0, m.Part1 = chassis, d
				m.C0 = chassis.CFrame:ToObjectSpace(d.CFrame)
				m.Parent = chassis
			else
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = chassis, d
				w.Parent = chassis
			end
			if d:IsA("VehicleSeat") then
				seat = d
				d.MaxSpeed = def.speed
			end
		end
	end
	local a = Instance.new("Attachment")
	a.Name = "Drive"
	a.Parent = chassis
	local lv = Instance.new("LinearVelocity")
	lv.Name = "Move"
	lv.Attachment0 = a
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.ForceLimitMode = Enum.ForceLimitMode.Magnitude
	lv.MaxForce = 60000
	lv.VectorVelocity = Vector3.zero
	lv.PlaneVelocity = Vector2.zero
	lv.Parent = chassis
	local ao = Instance.new("AlignOrientation")
	ao.Name = "Turn"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = a
	ao.MaxTorque = 400000
	ao.Responsiveness = 30
	ao.CFrame = chassis.CFrame.Rotation
	ao.Parent = chassis
	model:SetAttribute("Wagon", id)
	model:SetAttribute("Speed", def.speed)
	model:SetAttribute("Capacity", def.capacity)
	model:SetAttribute("Load", 0)
	model:SetAttribute("Owner", player.UserId)
	model.PrimaryPart = chassis
	local f = workspace:FindFirstChild("Wagons") or Instance.new("Folder")
	f.Name = "Wagons"
	f.Parent = workspace
	model.Parent = f
	assert(seat, "wagon has no driver seat")
	-- Owner, Update 5: no Roblox speed read-out, and E (a prompt on the driver's seat) gets you in
	seat.HeadsUpDisplay = false
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "DrivePrompt"
	pr.ActionText = "Drive"
	pr.MaxActivationDistance = 14
	pr.RequiresLineOfSight = false
	pr.Parent = seat
	return { id = id, def = def, model = model, root = chassis, seat = seat, capacity = def.capacity, load = 0, bags = {}, owner = player }
end

local function owned(player: Player, id: string): boolean
	local rp = RunManager.RP(player)
	local def = Config.Wagons[Config.WagonIndex[id]]
	if not rp or not def then return false end
	if def.cur == "coin" then return rp.wagons[id] == true end
	return (Progression.Passes[player.UserId] or {}).CloudBlimp == true
end

function Wagon.Init() end

function Wagon.Start()
	RemoteGuard.Bind(Remotes.Get("SpawnWagon"), {
		minInterval = 1,
		validate = function(_, id) return type(id) == "string" and Config.WagonIndex[id] ~= nil end,
		handler = function(player, id)
			if not owned(player, id) then return end
			local old = byOwner[player]
			if old then
				old.model:Destroy()
				byOwner[player] = nil
			end
			local w = build(player, id)
			byOwner[player] = w
			paint(w)
			RunManager.Refresh(player)
			RunManager.CarryChanged(player)
			w.seat:GetPropertyChangedSignal("Occupant"):Connect(function()
				local occ = w.seat.Occupant
				local who = occ and Players:GetPlayerFromCharacter(occ.Parent)
				if who then
					w.root:SetNetworkOwner(who)
				elseif w.root.Parent then
					w.root:SetNetworkOwner(nil)
				end
				w.model:SetAttribute("Driver", who and who.UserId or 0)
				local pr = w.seat:FindFirstChild("DrivePrompt") :: ProximityPrompt?
				if pr then pr.Enabled = occ == nil end
			end)
			-- only the tractor's owner drives it (other players' screens hide the prompt too: WagonClient)
			local drive = w.seat:FindFirstChild("DrivePrompt") :: ProximityPrompt?
			if drive then
				drive.Triggered:Connect(function(who: Player)
					local hum = who.Character and who.Character:FindFirstChildOfClass("Humanoid")
					if who == player and hum and hum.Health > 0 and not w.seat.Occupant then w.seat:Sit(hum) end
				end)
			end
			Remotes.Get("Spent"):FireClient(player, "spawn", id)
		end,
	})
	Looks.Changed:Connect(function(player: Player, cat: string)
		local w = byOwner[player]
		if w and cat == "WagonPaints" then paint(w) end
	end)
	Players.PlayerRemoving:Connect(function(p)
		local w = byOwner[p]
		if w then
			w.model:Destroy()
			byOwner[p] = nil
		end
	end)
end

return Wagon
