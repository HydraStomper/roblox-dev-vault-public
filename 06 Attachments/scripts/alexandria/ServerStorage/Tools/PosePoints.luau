--!strict
-- PosePoints (edit-time tool): adds the points a rider holds on to. Run after VehicleRigger.
-- Cars get GripL/GripR on the steering wheel. Bikes get GripL/GripR on the handlebar (they turn with it) and PegL/PegR for the feet.
-- VehicleService points the rider's hands and feet at these with IKControls.
-- Numbers come from the Blender builders (alexandria_cars.py, alexandria_bikes.py), in studs at 4 studs per metre.
-- Command bar: require(game.ServerStorage.Tools.PosePoints:Clone())(workspace.CityHatch)

-- cars: steering wheel centre, studs in front of the seat and above the ground
local CARS: { [string]: { fwd: number, up: number } } = {
	CityHatch = { fwd = 1.2, up = 3.68 }, FamilyWagon = { fwd = 1.4, up = 3.64 }, ModernSaloon = { fwd = 1.92, up = 3.44 },
	PatrolCar = { fwd = 1.92, up = 3.44 }, Desert4x4 = { fwd = 1.24, up = 4.24 }, Pickup = { fwd = 1.32, up = 3.84 },
	Minibus = { fwd = 1.28, up = 3.96 }, SportCoupe = { fwd = 1.88, up = 3.44 }, Supercar = { fwd = 1.64, up = 3.04 },
	DuneBuggy = { fwd = 2.08, up = 3.2 },
}
-- bikes: handlebar half width, how far the bar sits behind the front axle, bar height; peg half width, height, studs behind the middle of the wheelbase
local BIKES: { [string]: { w: number, back: number, up: number, pegW: number, pegUp: number, pegBack: number } } = {
	ClassicScooter = { w = 1.2, back = 0.4, up = 4.32, pegW = 0.5, pegUp = 1.1, pegBack = -0.9 },
	DeliveryScooter = { w = 1.2, back = 0.4, up = 4.4, pegW = 0.5, pegUp = 1.1, pegBack = -0.9 },
	Commuter = { w = 1.44, back = 0.96, up = 4.56, pegW = 0.88, pegUp = 1.2, pegBack = 0.48 },
	StreetNaked = { w = 1.44, back = 0.96, up = 4.48, pegW = 0.88, pegUp = 1.2, pegBack = 0.48 },
	Cruiser = { w = 1.68, back = 1.68, up = 4.96, pegW = 0.88, pegUp = 1.2, pegBack = 0.48 },
	Dirt125 = { w = 1.52, back = 1.04, up = 4.96, pegW = 0.88, pegUp = 1.2, pegBack = 0.48 },
	Dirt450 = { w = 1.6, back = 1.12, up = 5.28, pegW = 0.88, pegUp = 1.2, pegBack = 0.48 },
	Sport600 = { w = 1.12, back = 0.8, up = 3.92, pegW = 0.88, pegUp = 1.2, pegBack = 0.48 },
	Sport1000 = { w = 1.12, back = 0.8, up = 4.0, pegW = 0.88, pegUp = 1.2, pegBack = 0.48 },
	Adventure = { w = 1.6, back = 1.12, up = 5.12, pegW = 0.88, pegUp = 1.2, pegBack = 0.48 },
}
-- bikes: how far the rider leans forward, degrees
local LEAN: { [string]: number } = {
	ClassicScooter = 8, DeliveryScooter = 8, Commuter = 12, StreetNaked = 16, Cruiser = 0,
	Dirt125 = 10, Dirt450 = 10, Sport600 = 24, Sport1000 = 24, Adventure = 10,
}
local HAND_SPREAD = 0.6 -- half the distance between the hands on a car's steering wheel
local AVATAR_HALF_WIDTH = 2.15 -- half a blocky R15 with its arms down, plus a little air

local function point(parent: BasePart, name: string, world: Vector3)
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local a = Instance.new("Attachment")
	a.Name = name
	a.WorldPosition = world
	a.Parent = parent
	a.WorldPosition = world
end

return function(model: Model): string
	local hull = model.PrimaryPart
	local seat = model:FindFirstChild("DriveSeat")
	assert(hull and seat and seat:IsA("BasePart"), "rig the vehicle first")
	-- everything is worked out in the hull's own space (forward is -Z, the rider's left is -X), so the model may face any way
	local frame = hull.CFrame
	local function loc(p: Vector3): Vector3 return frame:PointToObjectSpace(p) end
	local function world(x: number, y: number, z: number): Vector3 return frame:PointToWorldSpace(Vector3.new(x, y, z)) end
	local ground = math.huge
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name:match("^Tyre") then ground = math.min(ground, loc(p.Position).Y - p.Size.Y / 2) end
	end
	local tf, tr = model:FindFirstChild("TyreF"), model:FindFirstChild("TyreR")
	if tf and tr and tf:IsA("BasePart") and tr:IsA("BasePart") then
		local b = BIKES[model.Name]
		local pivot = model:FindFirstChild("SteerPivot")
		local chassis = model:FindFirstChild("Chassis")
		assert(b and pivot and pivot:IsA("BasePart") and chassis and chassis:IsA("BasePart"), "no bike numbers for " .. model.Name)
		local f, r = loc(tf.Position), loc(tr.Position)
		local x, mid = f.X, (f.Z + r.Z) / 2
		point(pivot, "GripL", world(x - b.w, ground + b.up, f.Z + b.back))
		point(pivot, "GripR", world(x + b.w, ground + b.up, f.Z + b.back))
		point(chassis, "PegL", world(x - b.pegW, ground + b.pegUp, mid + b.pegBack))
		point(chassis, "PegR", world(x + b.pegW, ground + b.pegUp, mid + b.pegBack))
		-- tip the seat forward so the rider leans in and the hands reach the bar (short avatar arms)
		local lean = LEAN[model.Name] or 14
		local rest = seat:GetAttribute("RestCF")
		if typeof(rest) ~= "CFrame" then
			rest = frame:ToObjectSpace(seat.CFrame)
			seat:SetAttribute("RestCF", rest)
		end
		local welds: { WeldConstraint } = {}
		for _, w in model:GetDescendants() do
			if w:IsA("WeldConstraint") and (w.Part0 == seat or w.Part1 == seat) then
				w.Enabled = false -- a weld only takes a new offset while it is off
				table.insert(welds, w)
			end
		end
		seat.CFrame = frame * (rest :: CFrame) * CFrame.Angles(-math.rad(lean), 0, 0)
		for _, w in welds do w.Enabled = true end
		return model.Name .. ": bike grips and pegs"
	end
	local centre: Vector3
	local wheel = model:FindFirstChild("SteeringWheel")
	local c = CARS[model.Name]
	local s = loc(seat.Position)
	-- the wheel stays where the mesh has it; remember that spot before the seat is moved
	local wheelX = seat:GetAttribute("WheelX")
	if typeof(wheelX) ~= "number" then
		wheelX = s.X
		seat:SetAttribute("WheelX", wheelX)
	end
	-- a blocky avatar is 4 studs wide: keep its outer arm inside the door skin (the hull is 0.96 of the body width)
	local maxX = hull.Size.X / 0.96 / 2 - AVATAR_HALF_WIDTH
	if math.abs(s.X) > maxX and maxX > 0.5 then
		s = Vector3.new(math.sign(s.X) * maxX, s.Y, s.Z)
		seat.Position = world(s.X, s.Y, s.Z) -- Position (not CFrame) moves only the seat and keeps its weld
	end
	if wheel and wheel:IsA("BasePart") then
		centre = loc(wheel.Position) + Vector3.new(0, 0, wheel.Size.Z / 2 - 0.1) -- the part also holds the column: the rim is its rear end
	elseif c then
		centre = Vector3.new(wheelX :: number, ground + c.up, s.Z - c.fwd)
	else
		error("no steering wheel numbers for " .. model.Name)
	end
	point(hull, "GripL", world(centre.X - HAND_SPREAD, centre.Y, centre.Z + 0.1))
	point(hull, "GripR", world(centre.X + HAND_SPREAD, centre.Y, centre.Z + 0.1))
	-- elbows point down at these, so they never swing out through the door
	point(hull, "ElbowL", world(s.X - 1.1, s.Y - 0.5, s.Z - 0.9))
	point(hull, "ElbowR", world(s.X + 1.1, s.Y - 0.5, s.Z - 0.9))
	return model.Name .. ": steering wheel grips"
end
