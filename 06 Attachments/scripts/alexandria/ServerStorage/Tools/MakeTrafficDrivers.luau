--!strict
-- MakeTrafficDrivers (edit-time tool): drivers for the traffic cars, in the passengers' look (plain R15 avatars with a
-- random skin, shirt and trouser colour, see TaxiService). A driver is only seen through the windows, so it is a
-- light figure: no legs, arms reaching forward to the wheel, every part welded to HumanoidRootPart, no Humanoid and
-- no animation. Templates go to ReplicatedStorage.TrafficDrivers. It also stores on each ReplicatedStorage.
-- TrafficModels car where its driver sits (attribute DriverAt, a CFrame from the car's Root), read from the rigged
-- car's DriveSeat in ServerStorage.TestVehicles, and makes those cars' glass clearer (0.75) so the driver shows.
-- TrafficController seats one in every traffic car.
-- Command bar: require(game.ServerStorage.Tools.MakeTrafficDrivers:Clone())(game.ServerStorage.TestVehicles, 6)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local SKINS = { Color3.fromRGB(234, 184, 146), Color3.fromRGB(200, 150, 110), Color3.fromRGB(160, 110, 75), Color3.fromRGB(110, 75, 50) }
local SHIRTS = { Color3.fromRGB(220, 60, 60), Color3.fromRGB(60, 120, 220), Color3.fromRGB(70, 170, 90), Color3.fromRGB(240, 170, 40),
	Color3.fromRGB(150, 80, 200), Color3.fromRGB(240, 240, 240), Color3.fromRGB(0, 160, 170) }
local LEGS = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
local ARM_FORWARD = math.rad(70) -- upper arms swung forward toward the wheel
local SEAT_TO_ROOT = 1.55 -- HumanoidRootPart above the seat top when sitting (as TaxiService seats passengers)

-- hair, glasses, ties and caps for driver i (ServerStorage.CityKit D0i, Checkpoint art), welded to the head so the car and
-- the licence photo show them. Skipped when the template is missing (the plain Roblox head stays).
local function addArt(m: Model, i: number)
	local head = m:FindFirstChild("Head") :: BasePart?
	local kit = ServerStorage:FindFirstChild("CityKit")
	local t = kit and kit:FindFirstChild(string.format("D%02d_Driver%d", i, i))
	local root = t and (t :: Model).PrimaryPart
	if not head or not t or not root then return end
	for _, src in t:GetChildren() do
		if src:IsA("MeshPart") then
			local p = src:Clone()
			p.CFrame = head.CFrame * root.CFrame:ToObjectSpace(src.CFrame)
			p.Anchored = false; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true; p.CastShadow = false
			p.Name = "Art" .. src.Name
			local w = Instance.new("WeldConstraint")
			w.Part0 = head; w.Part1 = p; w.Parent = p
			p.Parent = m
		end
	end
end

local function driver(i: number): Model?
	local skin = SKINS[(i - 1) % #SKINS + 1]
	local shirt = SHIRTS[(i * 3 - 1) % #SHIRTS + 1]
	local d = Instance.new("HumanoidDescription")
	d.HeadColor = skin; d.LeftArmColor = skin; d.RightArmColor = skin; d.TorsoColor = shirt
	local ok, m = pcall(function() return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15) end)
	if not ok or not m then return nil end
	m.Name = "Driver" .. i
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
	m:PivotTo(CFrame.new(0, 10, 0))
	-- free every part first, so moving the arms moves only the arms
	for _, x in m:GetDescendants() do
		if x:IsA("JointInstance") or x:IsA("Constraint") or x:IsA("Humanoid") or x:IsA("BodyColors") or x:IsA("LuaSourceContainer") then x:Destroy() end
	end
	for _, n in LEGS do
		local p = m:FindFirstChild(n)
		if p then p:Destroy() end
	end
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p ~= root then
			local n = p.Name
			p.Color = if n:find("Torso") then shirt else skin
		end
	end
	-- arms forward: turn upper arm, lower arm and hand together about the shoulder
	for _, side in { "Left", "Right" } do
		local upper = m:FindFirstChild(side .. "UpperArm") :: BasePart?
		if upper then
			local pivot = upper.Position + upper.CFrame.UpVector * (upper.Size.Y / 2 - 0.15)
			local turn = CFrame.new(pivot) * root.CFrame.Rotation * CFrame.Angles(ARM_FORWARD, 0, 0) * root.CFrame.Rotation:Inverse() * CFrame.new(-pivot)
			for _, n in { "UpperArm", "LowerArm", "Hand" } do
				local p = m:FindFirstChild(side .. n) :: BasePart?
				if p then p.CFrame = turn * p.CFrame end
			end
		end
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true
			p.CastShadow = false
			if p ~= root then
				local w = Instance.new("WeldConstraint")
				w.Part0 = root; w.Part1 = p; w.Parent = p
			end
		end
	end
	root.Transparency = 1
	-- the standard Roblox face (a description made in Edit mode leaves the head blank)
	local head = m:FindFirstChild("Head")
	if head and not head:FindFirstChildWhichIsA("Decal") then
		local face = Instance.new("Decal")
		face.Name = "face"; face.Face = Enum.NormalId.Front; face.Texture = "rbxasset://textures/face.png"
		face.Parent = head
	end
	addArt(m, i)
	m.PrimaryPart = root
	m:PivotTo(CFrame.new())
	return m
end

return function(rigged: Instance, count: number): string
	-- where each traffic car's driver sits, from the rigged car's DriveSeat (same Root as MakeTrafficModels)
	local models = ReplicatedStorage:FindFirstChild("TrafficModels")
	assert(models, "run MakeTrafficModels first")
	local seats = 0
	for _, car in models:GetChildren() do
		local src = rigged:FindFirstChild(car.Name)
		local hull = src and src:IsA("Model") and src.PrimaryPart
		local seat = src and src:FindFirstChild("DriveSeat")
		if hull and seat and seat:IsA("BasePart") then
			local ground = math.huge
			for _, p in src:GetChildren() do
				if p:IsA("BasePart") and p.Name:match("^Tyre") then ground = math.min(ground, p.Position.Y - p.Size.Y / 2) end
			end
			local _, yaw = hull.CFrame:ToOrientation()
			local rootCf = CFrame.new(hull.Position.X, ground, hull.Position.Z) * CFrame.Angles(0, yaw, 0)
			local at = seat.CFrame * CFrame.new(0, seat.Size.Y / 2 + SEAT_TO_ROOT, 0)
			-- upright, facing the way the car faces (a bike-style lean on the seat is not wanted here)
			local rel = rootCf:ToObjectSpace(at)
			car:SetAttribute("DriverAt", CFrame.new(rel.Position))
			seats += 1
			-- clearer glass, so the driver shows (the vault's export note: about 0.8 where people must be seen inside)
			local glass = car:FindFirstChild("Glass")
			if glass and glass:IsA("BasePart") then glass.Transparency = 0.75 end
		end
	end
	local folder = ReplicatedStorage:FindFirstChild("TrafficDrivers")
	if folder then folder:Destroy() end
	folder = Instance.new("Folder")
	folder.Name = "TrafficDrivers"
	local made = 0
	for i = 1, count do
		local m = driver(i)
		if m then
			m.Parent = folder
			made += 1
		end
	end
	folder.Parent = ReplicatedStorage
	return string.format("%d drivers made, seats found in %d cars", made, seats)
end
