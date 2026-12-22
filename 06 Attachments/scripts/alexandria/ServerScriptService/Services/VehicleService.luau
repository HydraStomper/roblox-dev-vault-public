--!strict
-- VehicleService (server): parks empty cars, hands physics to the driver, rolls an abandoned car to a stop,
-- and caps the speed a client can claim.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VehicleSim = require(ReplicatedStorage.Shared.VehicleSim)

local PARK_INPUT: VehicleSim.Input = { throttle = 0, steer = 0, handbrake = true }
local SPEED_TOLERANCE = 1.6

local VehicleService = {}
local parking: { [Model]: { sim: VehicleSim.VehicleSim, t: number } } = {}
local driven: { [Model]: number } = {} -- model -> top speed
local drivers: { [Model]: Instance } = {} -- model -> the character at the wheel

-- A seated driver weighs nothing, so every avatar drives the same and the car stays balanced.
local function setMassless(character: Instance?, massless: boolean)
	if not character then return end
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then d.Massless = massless end
	end
end

-- Hands go to the steering wheel or handlebar, feet to the pegs. The points are made by Tools.PosePoints.
local POSE: { { point: string, root: string, tip: string, pole: string? } } = {
	{ point = "GripL", root = "LeftUpperArm", tip = "LeftHand", pole = "ElbowL" },
	{ point = "GripR", root = "RightUpperArm", tip = "RightHand", pole = "ElbowR" },
	{ point = "PegL", root = "LeftUpperLeg", tip = "LeftFoot" },
	{ point = "PegR", root = "RightUpperLeg", tip = "RightFoot" },
}

local function clearPose(character: Instance?)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	for _, c in humanoid:GetChildren() do
		if c:IsA("IKControl") and c:GetAttribute("VehiclePose") then c:Destroy() end
	end
end

local function setPose(model: Model, character: Instance)
	clearPose(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	for _, p in POSE do
		local target = model:FindFirstChild(p.point, true)
		local root, tip = character:FindFirstChild(p.root), character:FindFirstChild(p.tip)
		if target and target:IsA("Attachment") and root and tip and root:IsA("BasePart") and tip:IsA("BasePart") then
			local ik = Instance.new("IKControl")
			ik.Name = "Vehicle" .. p.point
			ik.Type = Enum.IKControlType.Position
			ik.ChainRoot = root
			ik.EndEffector = tip
			ik.Target = target
			local pole = if p.pole then model:FindFirstChild(p.pole, true) else nil
			if pole and pole:IsA("Attachment") then ik.Pole = pole end
			ik.SmoothTime = 0.1
			ik:SetAttribute("VehiclePose", true)
			ik.Parent = humanoid
		end
	end
end

local function setup(inst: Instance)
	if not inst:IsA("Model") then return end
	local model = inst
	local hull = model.PrimaryPart
	local seat = model:FindFirstChild("DriveSeat")
	if not hull or not seat or not seat:IsA("VehicleSeat") then
		warn("Vehicle is not rigged:", model:GetFullName())
		return
	end
	hull.Anchored = true
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if occupant then
			parking[model] = nil
			hull.Anchored = false
			drivers[model] = occupant.Parent :: Instance
			setMassless(occupant.Parent, true)
			setPose(model, occupant.Parent :: Instance)
			local player = Players:GetPlayerFromCharacter(occupant.Parent)
			if player then
				pcall(function() hull:SetNetworkOwner(player) end)
				driven[model] = VehicleSim.new(model).config.topSpeed
			end
		else
			driven[model] = nil
			setMassless(drivers[model], false)
			clearPose(drivers[model])
			drivers[model] = nil
			pcall(function() hull:SetNetworkOwner(nil) end)
			parking[model] = { sim = VehicleSim.new(model), t = 0 }
		end
	end)
end

function VehicleService.Start()
	for _, m in CollectionService:GetTagged("Vehicle") do setup(m) end
	CollectionService:GetInstanceAddedSignal("Vehicle"):Connect(setup)
	RunService.PreSimulation:Connect(function(dt: number)
		for model, p in parking do
			p.t += dt
			local hull = p.sim.hull
			if not model.Parent or not hull.Parent or hull.Anchored then
				parking[model] = nil -- gone, or already frozen by something else
				continue
			end
			-- one broken car must never stop the others from parking
			local ok, err = pcall(p.sim.step, p.sim, math.min(dt, 1 / 30), PARK_INPUT)
			if not ok then warn("Vehicle parking failed:", model.Name, err) end
			local allDown = p.sim.grounded >= math.min(3, #p.sim.wheels) -- bikes only have two wheels
			if not ok or (p.t > 1 and math.abs(p.sim.speed) < 1 and allDown) or p.t > 8 then
				p.sim.hull.AssemblyLinearVelocity = Vector3.zero
				p.sim.hull.AssemblyAngularVelocity = Vector3.zero
				p.sim.hull.Anchored = true
				parking[model] = nil
			end
		end
		for model, top in driven do
			local hull = model.PrimaryPart
			if hull then
				local v = hull.AssemblyLinearVelocity
				local flat = Vector3.new(v.X, 0, v.Z)
				if flat.Magnitude > top * SPEED_TOLERANCE then
					hull.AssemblyLinearVelocity = flat.Unit * top + Vector3.new(0, v.Y, 0)
				end
			end
		end
	end)
end

return VehicleService
