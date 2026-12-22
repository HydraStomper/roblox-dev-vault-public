--!strict
-- WagonClient: drives a wagon the local player sits in (E on the seat's Drive prompt gets you in). WASD or the thumbstick arrive through the VehicleSeat.
-- The driver owns the physics.
-- Also spins every wagon's wheels and grows the wool mound as the load rises.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WagonClient = {}

local player = Players.LocalPlayer
local mounds: { [Model]: BasePart } = {}
local yaw = 0
local sitting: Model? = nil
local spin: { [Model]: number } = {}

local function driving(): (Model?, VehicleSeat?)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if seat and seat:IsA("VehicleSeat") and seat.Parent and seat.Parent:GetAttribute("Wagon") then
		return seat.Parent :: Model, seat
	end
	return nil, nil
end

-- First person sits inside the tractor's hood, so the driver gets a camera behind it. On foot it locks back to first person.
local function chase(on: boolean)
	if on then
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMaxZoomDistance = 36
		player.CameraMinZoomDistance = 24
	else
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 0.5
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	end
end

-- Owner, Update 4: the tractor leans with the ground under it, so on a slope its wheels stay on the grass instead of one end digging in.
-- The ground is sampled under the front and back axles and both sides; the lean is eased so bumps don't shake the camera.
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
local tiltUp = Vector3.yAxis
local function groundTilt(model: Model, ch: BasePart, flat: CFrame): CFrame
	local farm = workspace:FindFirstChild("Farm")
	local ground = farm and farm:FindFirstChild("Ground")
	if not ground then return flat end
	groundParams.FilterDescendantsInstances = { ground }
	local half = ch.Size.Z / 2 - 1
	local side = ch.Size.X / 2 - 0.5
	local function at(x: number, z: number): Vector3?
		local p = ch.Position + flat:VectorToWorldSpace(Vector3.new(x, 0, z))
		local hit = workspace:Raycast(p + Vector3.new(0, 12, 0), Vector3.new(0, -30, 0), groundParams)
		return hit and hit.Position
	end
	local f, b, l, r = at(0, -half), at(0, half), at(-side, 0), at(side, 0)
	local up = Vector3.yAxis
	if f and b and l and r then
		local n = (b - f):Cross(r - l)
		if n.Magnitude > 0.01 then
			n = n.Unit
			if n.Y < 0 then n = -n end
			if n.Y > 0.6 then up = n end -- steeper than this is a wall, not a slope
		end
	end
	tiltUp = tiltUp:Lerp(up, 0.2).Unit
	local look = flat.LookVector
	local fwd = (look - tiltUp * look:Dot(tiltUp)).Unit
	local _ = model
	return CFrame.fromMatrix(Vector3.zero, fwd:Cross(tiltUp), tiltUp, -fwd)
end

local function drive(dt: number)
	local model, seat = driving()
	if not model or not seat then
		if sitting then chase(false) end
		sitting = nil
		return
	end
	local ch = model:FindFirstChild("Chassis") :: BasePart
	if sitting ~= model then
		sitting = model
		chase(true)
		local look = ch.CFrame.LookVector
		yaw = math.atan2(-look.X, -look.Z)
	end
	local move = ch:FindFirstChild("Move") :: LinearVelocity
	local turn = ch:FindFirstChild("Turn") :: AlignOrientation
	local speed = model:GetAttribute("Speed") :: number
	local throttle = seat.ThrottleFloat
	if throttle ~= 0 or seat.SteerFloat ~= 0 then
		yaw -= seat.SteerFloat * dt * 1.9 * (if throttle < 0 then -1 else 1)
	end
	local cf = CFrame.Angles(0, yaw, 0)
	local dir = cf.LookVector
	turn.CFrame = groundTilt(model, ch, cf)
	local v = dir * throttle * speed * (if throttle < 0 then 0.5 else 1)
	move.PlaneVelocity = Vector2.new(v.X, v.Z)
end

-- The wool heap lies in the front half of the trailer bed (the riders sit in the back half), turned with the trailer and resting on its floor, so it
-- never pokes through the wooden sides or the bottom (owner, Update 4). Sizes are in the tractor's own frame, measured in Studio: the bed floor is
-- 1.35 above the asset's pivot and the sides stand 3.25 out from the middle.
local MOUND_FULL = Vector3.new(6.0, 3.4, 5.4)
local MOUND_AT = Vector3.new(0, 1.35, 2.6) -- the middle of the heap's foot, from the Root part
local MOUND_SINK = 0.5 -- the foot sits this far into the floor, hidden, so no gap shows under it
local function showLoad(model: Model)
	local load = (model:GetAttribute("Load") or 0) :: number
	local cap = (model:GetAttribute("Capacity") or 1) :: number
	local m = mounds[model]
	local root = model:FindFirstChild("Root") :: BasePart?
	if not root then return end -- still arriving on this client
	local weld: Weld
	if not m then
		local src = (ReplicatedStorage.Assets.Wool:FindFirstChild("WagonMound") :: Model):FindFirstChild("WagonMound") :: BasePart
		local made = src:Clone()
		made.Anchored = false
		made.CanCollide = false
		made.CanQuery = false
		made.CanTouch = false
		made.Massless = true
		weld = Instance.new("Weld")
		weld.Name = "Sit"
		weld.Part0, weld.Part1 = root, made
		weld.Parent = made
		made.Parent = model
		mounds[model] = made
		m = made
	else
		weld = m:FindFirstChild("Sit") :: Weld
	end
	local k = math.clamp(load / cap, 0, 1)
	local size = MOUND_FULL * (0.4 + 0.6 * k)
	m.Transparency = if load == 0 then 1 else 0
	m.Size = size
	weld.C0 = CFrame.new(MOUND_AT + Vector3.new(0, size.Y / 2 - MOUND_SINK, 0))
end

local function wheels(dt: number)
	local f = workspace:FindFirstChild("Wagons")
	if not f then return end
	for _, model in f:GetChildren() do
		local ch = model:FindFirstChild("Chassis") :: BasePart?
		if ch then
			local v = ch.AssemblyLinearVelocity
			local a = (spin[model] or 0) + Vector3.new(v.X, 0, v.Z).Magnitude * dt * 0.8
			spin[model] = a
			for _, j in ch:GetChildren() do
				if j:IsA("Motor6D") then j.Transform = CFrame.Angles(-a, 0, 0) end
			end
		end
	end
end

function WagonClient.Init() end

function WagonClient.Start()
	RunService.Heartbeat:Connect(drive)
	RunService.PreSimulation:Connect(wheels)
	local function watch(model: Instance)
		if not model:IsA("Model") then return end
		model:GetAttributeChangedSignal("Load"):Connect(function() showLoad(model) end)
		task.defer(showLoad, model)
		-- the E "Drive" prompt only shows for the tractor's owner (owner, Update 5); the server agrees
		if model:GetAttribute("Owner") ~= player.UserId then
			task.spawn(function()
				local seat = model:FindFirstChildWhichIsA("VehicleSeat", true)
				local pr = seat and seat:WaitForChild("DrivePrompt", 10) :: ProximityPrompt?
				if not pr then return end
				pr.Enabled = false
				pr:GetPropertyChangedSignal("Enabled"):Connect(function()
					if pr.Enabled then pr.Enabled = false end
				end)
			end)
		end
	end
	local f = workspace:WaitForChild("Wagons", 1000000)
	if f then
		for _, m in f:GetChildren() do watch(m) end
		f.ChildAdded:Connect(watch)
	end
end

function WagonClient.SetYaw(y: number)
	yaw = y
end

return WagonClient
