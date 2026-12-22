--!strict
-- VehicleRigger (edit-time tool): turns an imported car model into a drivable vehicle for Shared.VehicleSim.
-- The model must face -Z, stand on its wheels, and hold TyreFL/FR/RL/RR and RimFL/FR/RL/RR mesh parts.
-- A part named "Body__yellow" is renamed "Body" and painted with PALETTE.yellow.
-- Command bar: require(game.ServerStorage.Tools.VehicleRigger:Clone())(model, { config = "ClassicSaloon", seat = Vector3.new(-1.4, 1.3, -0.4) })
local CollectionService = game:GetService("CollectionService")

type Look = { color: Color3, material: Enum.Material?, transparency: number?, reflectance: number? }
export type Options = { config: string, seat: Vector3, looks: { [string]: string }?, prefix: string? }

local function rgb(r: number, g: number, b: number): Color3 return Color3.new(r, g, b) end
local PALETTE: { [string]: Look } = {
	yellow = { color = rgb(0.968, 0.727, 0.087), reflectance = 0.05 },
	black = { color = rgb(0.087, 0.087, 0.1) },
	glass = { color = rgb(0.388, 0.581, 0.665), transparency = 0.5 },
	chrome = { color = rgb(0.883, 0.89, 0.903), material = Enum.Material.Metal, reflectance = 0.2 },
	tyre = { color = rgb(0.112, 0.112, 0.123), material = Enum.Material.Rubber },
	lens = { color = rgb(0.987, 0.968, 0.87), reflectance = 0.1 },
	red = { color = rgb(0.835, 0.134, 0.112), reflectance = 0.05 },
	orange = { color = rgb(0.968, 0.519, 0.087) },
	teal = { color = rgb(0, 0.648, 0.688), reflectance = 0.05 },
	trim = { color = rgb(0.237, 0.222, 0.214) },
	seat = { color = rgb(0.648, 0.5, 0.342), material = Enum.Material.Fabric },
	white = { color = rgb(0.949, 0.949, 0.936), reflectance = 0.05 },
	blue = { color = rgb(0.16, 0.39, 0.78), reflectance = 0.05 },
	green = { color = rgb(0.2, 0.6, 0.33), reflectance = 0.05 },
	silver = { color = rgb(0.72, 0.74, 0.77), material = Enum.Material.Metal, reflectance = 0.1 },
	navy = { color = rgb(0.1, 0.16, 0.34), reflectance = 0.05 },
	sand = { color = rgb(0.85, 0.75, 0.55) },
	purple = { color = rgb(0.5, 0.25, 0.7), reflectance = 0.05 },
}

local function worldBox(parts: { BasePart }): (Vector3, Vector3)
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, p in parts do
		local cf, s = p.CFrame, p.Size / 2
		local ext = Vector3.new(
			math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z,
			math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z,
			math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y + math.abs(cf.LookVector.Z) * s.Z)
		lo = lo:Min(cf.Position - ext); hi = hi:Max(cf.Position + ext)
	end
	return lo, hi
end

-- Two-wheelers: an upright invisible Hull does the physics; everything visible hangs off Chassis, which leans.
local function rigBike(model: Model, parts: { BasePart }, opts: Options): { [string]: any }
	local tf = model:FindFirstChild("TyreF") :: BasePart
	local tr = model:FindFirstChild("TyreR") :: BasePart
	local lo, hi = worldBox(parts)
	local ground = math.min(tf.Position.Y - tf.Size.Y / 2, tr.Position.Y - tr.Size.Y / 2)
	local cx, cz = (tf.Position.X + tr.Position.X) / 2, (lo.Z + hi.Z) / 2
	local function hidden(name: string, size: Vector3, cf: CFrame, collide: boolean): Part
		local p = Instance.new("Part")
		p.Name = name; p.Size = size; p.CFrame = cf; p.Transparency = 1; p.CastShadow = false
		p.CanCollide = collide; p.CanQuery = false; p.CanTouch = false; p.Anchored = false; p.Massless = not collide
		p.Parent = model
		return p
	end
	local function weld(a: BasePart, b: BasePart)
		local w = Instance.new("WeldConstraint"); w.Part0 = a; w.Part1 = b; w.Parent = a
	end
	local hull = hidden("Hull", Vector3.new(1.6, 1.6, (hi.Z - lo.Z) * 0.9), CFrame.new(cx, ground + 2.4, cz), true)
	hull.Anchored = true
	hull.CustomPhysicalProperties = PhysicalProperties.new(2, 0.3, 0, 1, 1)
	local chassis = hidden("Chassis", Vector3.one * 0.5, hull.CFrame, false)
	local pivot = hidden("SteerPivot", Vector3.one * 0.4, CFrame.new(tf.Position), false)

	local lean = Instance.new("Weld")
	lean.Name = "Lean"; lean.Part0 = hull; lean.Part1 = chassis
	lean:SetAttribute("Height", hull.Position.Y - ground)
	lean:SetAttribute("RearZ", tr.Position.Z - hull.Position.Z)
	lean.Parent = hull
	local steer = Instance.new("Weld")
	steer.Name = "Steer"; steer.Part0 = chassis; steer.Part1 = pivot
	steer.C0 = chassis.CFrame:ToObjectSpace(pivot.CFrame)
	steer:SetAttribute("Rest", steer.C0)
	steer.Parent = hull

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"; seat.Size = Vector3.new(1.6, 0.4, 1.6)
	seat.CFrame = CFrame.new(cx + opts.seat.X, ground + opts.seat.Y, cz + opts.seat.Z)
	seat.Transparency = 1; seat.CanCollide = false; seat.Massless = true
	seat.MaxSpeed = 0; seat.Torque = 0; seat.TurnSpeed = 0; seat.HeadsUpDisplay = false
	seat.Parent = model
	weld(chassis, seat)

	for _, p in parts do
		if p.Name:match("^Tyre") or p.Name:match("^Rim") then continue end
		weld(if p.Name:match("^Steer") then pivot else chassis, p)
	end
	for k, tyre in { F = tf, R = tr } do
		local rim = model:FindFirstChild("Rim" .. k)
		if rim and rim:IsA("BasePart") then weld(tyre, rim) end
		local w = Instance.new("Weld")
		w.Name = "Wheel" .. k; w.Part0 = chassis; w.Part1 = tyre
		w.C0 = chassis.CFrame:ToObjectSpace(tyre.CFrame)
		w:SetAttribute("Rest", w.C0)
		w:SetAttribute("Radius", tyre.Size.Y / 2)
		w:SetAttribute("Front", k == "F")
		w.Parent = hull
		local sa = Instance.new("Attachment")
		sa.Name = "Susp" .. k; sa.Position = w.C0.Position; sa.Parent = hull
		local vf = Instance.new("VectorForce")
		vf.Name = "Spring" .. k; vf.Attachment0 = sa; vf.RelativeTo = Enum.ActuatorRelativeTo.World
		vf.ApplyAtCenterOfMass = false; vf.Force = Vector3.zero; vf.Parent = hull
	end
	local ba = Instance.new("Attachment")
	ba.Name = "BalanceAtt"; ba.Orientation = Vector3.new(0, 0, 90); ba.Parent = hull -- its X axis points up the bike
	local bal = Instance.new("AlignOrientation")
	bal.Name = "Balance"; bal.Mode = Enum.OrientationAlignmentMode.OneAttachment; bal.Attachment0 = ba
	bal.PrimaryAxisOnly = true -- keeps the body upright and leaves turning free
	bal.MaxTorque = 1e7; bal.Responsiveness = 40; bal.CFrame = CFrame.Angles(0, 0, math.pi / 2); bal.Parent = hull

	model.PrimaryPart = hull
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Config", opts.config)
	CollectionService:AddTag(model, "Vehicle")
	return { parts = #parts, bike = true, ground = ground }
end

return function(model: Model, opts: Options): { [string]: any }
	for _, n in { "Hull", "DriveSeat", "Chassis", "SteerPivot" } do
		local o = model:FindFirstChild(n)
		if o then o:Destroy() end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("Attachment") or d:IsA("VectorForce") or d:IsA("AlignOrientation") then d:Destroy() end
	end
	local parts: { BasePart } = {}
	local unpainted = {}
	for _, p in model:GetChildren() do
		if not p:IsA("BasePart") then continue end
		if opts.prefix and p.Name:sub(1, #opts.prefix) == opts.prefix then p.Name = p.Name:sub(#opts.prefix + 1) end
		local base, key = p.Name:match("^(.-)__(%w+)$")
		if base then p.Name = base end
		local lookKey: string? = key or (opts.looks and opts.looks[p.Name]) or p:GetAttribute("Look")
		local look = lookKey and PALETTE[lookKey]
		if look and lookKey then
			p.Color = look.color
			p.Material = look.material or Enum.Material.SmoothPlastic
			p.Transparency = look.transparency or 0
			p.Reflectance = look.reflectance or 0
			p:SetAttribute("Look", lookKey)
		else
			table.insert(unpainted, p.Name)
		end
		p.Anchored = false; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Massless = true
		p.CastShadow = p.Size.Magnitude > 1.5
		table.insert(parts, p)
	end
	if model:FindFirstChild("TyreF") then return rigBike(model, parts, opts) end
	local lo, hi = worldBox(parts)
	local ground = math.huge
	local tyres: { [string]: BasePart } = {}
	for _, k in { "FL", "FR", "RL", "RR" } do
		local t = model:FindFirstChild("Tyre" .. k)
		assert(t and t:IsA("BasePart"), "missing Tyre" .. k)
		tyres[k] = t
		ground = math.min(ground, t.Position.Y - t.Size.Y / 2)
	end
	local tlo, thi = worldBox({ tyres.FL, tyres.FR, tyres.RL, tyres.RR })
	local width = thi.X - tlo.X -- the tyres' outer faces sit at the body sides
	local cx, cz = (lo.X + hi.X) / 2, (lo.Z + hi.Z) / 2

	local hull = Instance.new("Part")
	hull.Name = "Hull"; hull.Size = Vector3.new(width * 0.96, 1.6, (hi.Z - lo.Z) * 0.95)
	hull.CFrame = CFrame.new(cx, ground + 2.1, cz)
	hull.Transparency = 1; hull.Anchored = true; hull.CanCollide = true; hull.CastShadow = false
	hull.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1)
	hull.Parent = model

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"; seat.Size = Vector3.new(2, 0.4, 2)
	seat.CFrame = CFrame.new(cx + opts.seat.X, ground + opts.seat.Y, cz + opts.seat.Z)
	seat.Transparency = 1; seat.CanCollide = false; seat.Massless = true; seat.Anchored = false
	seat.MaxSpeed = 0; seat.Torque = 0; seat.TurnSpeed = 0; seat.HeadsUpDisplay = false
	seat.Parent = model

	local function weld(a: BasePart, b: BasePart)
		local w = Instance.new("WeldConstraint"); w.Part0 = a; w.Part1 = b; w.Parent = a
	end
	weld(hull, seat)
	for _, p in parts do
		if not p.Name:match("^Tyre") and not p.Name:match("^Rim") then weld(hull, p) end
	end
	for k, tyre in tyres do
		local rim = model:FindFirstChild("Rim" .. k)
		if rim and rim:IsA("BasePart") then weld(tyre, rim) end
		local w = Instance.new("Weld")
		w.Name = "Wheel" .. k; w.Part0 = hull; w.Part1 = tyre
		w.C0 = hull.CFrame:ToObjectSpace(tyre.CFrame)
		w:SetAttribute("Rest", w.C0)
		w:SetAttribute("Radius", tyre.Size.Y / 2)
		w:SetAttribute("Front", k:sub(1, 1) == "F")
		w.Parent = hull
		local sa = Instance.new("Attachment")
		sa.Name = "Susp" .. k; sa.Position = w.C0.Position; sa.Parent = hull
		local vf = Instance.new("VectorForce")
		vf.Name = "Spring" .. k; vf.Attachment0 = sa; vf.RelativeTo = Enum.ActuatorRelativeTo.World
		vf.ApplyAtCenterOfMass = false; vf.Force = Vector3.zero; vf.Parent = hull
		if k:sub(1, 1) == "R" then
			local a = Instance.new("Attachment")
			a.Name = "Smoke" .. k
			a.Position = hull.CFrame:PointToObjectSpace(tyre.Position - Vector3.yAxis * tyre.Size.Y * 0.42)
			a.Parent = hull
			local e = Instance.new("ParticleEmitter")
			e.Name = "Smoke"; e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Rate = 28; e.Lifetime = NumberRange.new(0.5, 0.9); e.Speed = NumberRange.new(2, 5)
			e.Size = NumberSequence.new(1.6, 5.5); e.Transparency = NumberSequence.new(0.55, 1)
			e.Color = ColorSequence.new(Color3.fromRGB(225, 225, 225)); e.SpreadAngle = Vector2.new(35, 35)
			e.Acceleration = Vector3.new(0, 5, 0); e.Drag = 2; e.Rotation = NumberRange.new(0, 360)
			e.EmissionDirection = Enum.NormalId.Back; e.Enabled = false
			e.Parent = a
		end
	end
	model.PrimaryPart = hull
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Config", opts.config)
	CollectionService:AddTag(model, "Vehicle")
	return { parts = #parts, unpainted = unpainted, hullSize = hull.Size, ground = ground }
end
