--!strict
-- MakeTrafficModels (edit-time tool): makes display-only traffic cars in ReplicatedStorage.TrafficModels from rigged
-- cars (ServerStorage.TestVehicles). Each copy keeps only its visible mesh parts in their own colours (the taxi
-- livery parts are dropped: traffic is not a taxi), welded to an invisible anchored Root on the road under the car's
-- middle, facing -Z. Moving Root moves the car. Attributes HalfW and HalfL give its footprint for bumps and close passes.
-- Command bar: require(game.ServerStorage.Tools.MakeTrafficModels:Clone())(game.ServerStorage.TestVehicles,
--   { "CityHatch", "FamilyWagon", "ModernSaloon", "Desert4x4", "Pickup", "Minibus", "PatrolCar" })
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DROP = { Hull = true, DriveSeat = true, LiveryBand = true, LiveryAccent = true, LiverySignBase = true }

return function(source: Instance, names: { string }): { string }
	local folder = ReplicatedStorage:FindFirstChild("TrafficModels")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "TrafficModels"
		folder.Parent = ReplicatedStorage
	end
	local done = {}
	for _, name in names do
		local src = source:FindFirstChild(name)
		if not src or not src:IsA("Model") or not src.PrimaryPart then continue end
		local hull = src.PrimaryPart :: BasePart
		local m = src:Clone()
		m.Name = name
		for k in m:GetAttributes() do m:SetAttribute(k, nil) end
		for _, tag in m:GetTags() do m:RemoveTag(tag) end
		-- the road under the middle of the car: lowest tyre bottom
		local ground = math.huge
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p.Name:match("^Tyre") then ground = math.min(ground, p.Position.Y - p.Size.Y / 2) end
		end
		local _, yaw = hull.CFrame:ToOrientation()
		local root = Instance.new("Part")
		root.Name = "Root"
		root.Size = Vector3.new(1, 1, 1)
		root.CFrame = CFrame.new(hull.Position.X, ground, hull.Position.Z) * CFrame.Angles(0, yaw, 0)
		root.Transparency = 1; root.Anchored = true; root.CanCollide = false; root.CanQuery = false; root.CanTouch = false
		root.CastShadow = false
		root.Parent = m
		for _, d in m:GetDescendants() do
			if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") or d:IsA("Attachment")
				or d:IsA("VectorForce") or d:IsA("ParticleEmitter") or d:IsA("Sound") or d:IsA("IKControl") then
				d:Destroy()
			end
		end
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p ~= root then
				if DROP[p.Name] or p:IsA("Seat") or p:IsA("VehicleSeat") then
					p:Destroy()
				else
					p.Anchored = false; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true
					local w = Instance.new("WeldConstraint")
					w.Part0 = root; w.Part1 = p; w.Parent = p
				end
			elseif not p:IsA("BasePart") then
				p:Destroy()
			end
		end
		m.PrimaryPart = root
		m:SetAttribute("HalfW", hull.Size.X / 0.96 / 2)
		m:SetAttribute("HalfL", hull.Size.Z / 0.95 / 2)
		m:PivotTo(CFrame.new())
		local old = folder:FindFirstChild(name)
		if old then old:Destroy() end
		m.Parent = folder
		table.insert(done, name)
	end
	return done
end
