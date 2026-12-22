--!strict
-- ExtendSeaFront (edit-time tool): adds the sea road east of the first slice, with Stanley Bridge, after the last road
-- piece of Workspace.SeaFrontSlice (built by BuildSeaFront). Only approved CityKit models (K01-K07, L04, L11a-c).
--   CITY_BEFORE straight city pieces (as BuildSeaFront: road, promenade, sidewalk, apartment, backdrop, palm, lamp, bench)
--   Stanley Bridge: 12 pieces of 64 studs (L11a, 4 x L11b, 2 x L11c, 4 x L11b turned, L11a turned), rising 4 m and back,
--     over a cove: open sea on the sea side; on the city side water, a beach and a row of buildings set back
--     (sidewalk, apartments and backdrop CITY_SETBACK studs further from the road), closed at both ends by quay walls
--     and side walls so nobody sees past the map edge.
--   CITY_AFTER straight city pieces, then the east tunnel moves to the new end.
-- Every new road piece has an Index (continuing the slice) and a pivot at its centre at deck level, like K01, so
-- traffic, the bike loop, races and the taxi game read it like any other piece. Bridge pieces are a Model "Bridge<i>"
-- (WorldPivot = centre) holding the L11 model; they carry the attribute Bridge = true.
-- Taxi pickups and drop-offs stay on pieces 3-43 (TaxiConfig), so no passenger waits on the bridge.
-- Command bar: print(require(game.ServerStorage.Tools.ExtendSeaFront:Clone())())   (run once; it refuses a second run)
-- More city later: print(require(game.ServerStorage.Tools.ExtendSeaFront:Clone())(16)) adds 16 more straight city pieces
-- after the last one and moves the east tunnel to the new end (for District E); can be run again.
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local RoadSpec = require(game:GetService("ReplicatedStorage").Shared.RoadSpec)

local PIECE = 64
local CITY_BEFORE, CITY_AFTER = 4, 4
local CITY_SETBACK = 144 -- studs the cove's buildings stand further back than a normal row
-- the bridge chain: model, turned, height of the model's origin and of the piece centre (studs; 1 m = 4 studs)
local BRIDGE: { { model: string, turned: boolean, origin: number, centre: number } } = {
	{ model = "L11a_BridgeEnd", turned = false, origin = 0, centre = 0 },
	{ model = "L11b_BridgeRamp", turned = false, origin = 0, centre = 2 },
	{ model = "L11b_BridgeRamp", turned = false, origin = 4, centre = 6 },
	{ model = "L11b_BridgeRamp", turned = false, origin = 8, centre = 10 },
	{ model = "L11b_BridgeRamp", turned = false, origin = 12, centre = 14 },
	{ model = "L11c_BridgeSpan", turned = false, origin = 16, centre = 16 },
	{ model = "L11c_BridgeSpan", turned = false, origin = 16, centre = 16 },
	{ model = "L11b_BridgeRamp", turned = true, origin = 12, centre = 14 },
	{ model = "L11b_BridgeRamp", turned = true, origin = 8, centre = 10 },
	{ model = "L11b_BridgeRamp", turned = true, origin = 4, centre = 6 },
	{ model = "L11b_BridgeRamp", turned = true, origin = 0, centre = 2 },
	{ model = "L11a_BridgeEnd", turned = true, origin = 0, centre = 0 },
}

local BACKDROP = Color3.fromRGB(168, 160, 148)
local ASPHALT = Color3.fromRGB(50, 52, 55)
local STONE = Color3.fromRGB(178, 162, 136)
local SAND = Color3.fromRGB(222, 200, 150)
local DARK = Color3.fromRGB(8, 8, 10)

-- the same frame as BuildSeaFront: local -Z is the way you drive (heading h, degrees from +X), local -X is the sea side
local function frame(p: Vector3, h: number): CFrame
	local r = math.rad(h)
	local s, c = math.sin(r), math.cos(r)
	return CFrame.fromMatrix(p, Vector3.new(-s, 0, c), Vector3.yAxis, Vector3.new(-c, 0, -s))
end

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, collide: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = collide ~= false; p.CanQuery = collide ~= false; p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function put(kit: Instance, name: string, cf: CFrame, parent: Instance): Model
	local m = (kit:FindFirstChild(name) :: Model):Clone()
	m:PivotTo(cf)
	m.Parent = parent
	return m
end

-- a normal city piece, exactly as BuildSeaFront makes one (apartment, palm, lamp on odd, bench on even)
local function cityPiece(kit: Instance, f: { [string]: Instance }, i: number, cf: CFrame)
	local road = put(kit, "K01_RoadPiece", cf, f.Road)
	road:SetAttribute("Index", i)
	put(kit, "K02_Promenade", cf * CFrame.new(RoadSpec.PROMENADE_PIVOT, 0, 0), f.Promenade)
	put(kit, "K07_Sidewalk", cf * CFrame.new(RoadSpec.SIDEWALK_PIVOT, 0, 0), f.City)
	block(f.Edge, "Backdrop", Vector3.new(4, 100, 72), cf * CFrame.new(96, 50, 0), BACKDROP)
	put(kit, "K03_Apartment", cf * CFrame.new(68.4, 0, 0) * CFrame.Angles(0, math.rad(90), 0), f.City)
	put(kit, "K05_Palm", cf * CFrame.new(RoadSpec.PALM, 0.6, -20), f.Props)
	if i % 2 == 1 then put(kit, "K04_Lamp", cf * CFrame.new(0, 0.56, 0), f.Props) end
	if i % 2 == 0 then put(kit, "K06_Bench", cf * CFrame.new(-46.4, 0.66, 8) * CFrame.Angles(0, math.rad(90), 0), f.Props) end
end

-- the east tunnel mouth, as BuildSeaFront's tunnel() for the east end (sea = 1)
local function tunnelEast(kit: Instance, parent: Instance, cf: CFrame)
	local m = Instance.new("Model")
	m.Name = "TunnelEast"
	block(m, "Floor", Vector3.new(2 * 41.6, 0.8, 40), cf * CFrame.new(0, -0.4, -20), ASPHALT)
	local stop = block(m, "Stop", Vector3.new(2 * 41.6, 20, 2), cf * CFrame.new(0, 10, -12), DARK)
	stop.Transparency = 1
	put(kit, "L04_TunnelMouthEastWide", cf * CFrame.Angles(0, math.pi, 0), m)
	block(m, "SeaFooting", Vector3.new(7, 12, 6.4), cf * CFrame.new(-57.5, -6, -3.2), STONE)
	m.Parent = parent
end

return function(cityOnly: number?): string
	local kit = ServerStorage:FindFirstChild("CityKit")
	assert(kit, "ServerStorage.CityKit is missing")
	for _, n in { "L11a_BridgeEnd", "L11b_BridgeRamp", "L11c_BridgeSpan", "L04_TunnelMouthEastWide" } do
		assert(kit:FindFirstChild(n), "CityKit has no " .. n)
	end
	local slice = Workspace:FindFirstChild("SeaFrontSlice")
	assert(slice, "no SeaFrontSlice (run BuildSeaFront first)")
	assert(cityOnly or not slice:GetAttribute("ExtendedEast"), "the sea road is already extended east")
	local f: { [string]: Instance } = {}
	for _, n in { "Road", "Promenade", "City", "Props", "Edge", "Landmarks" } do
		f[n] = slice:FindFirstChild(n) :: Instance
		assert(f[n], "slice has no " .. n)
	end
	-- the last piece and where it ends
	local last, lastCf = 0, CFrame.new()
	for _, m in f.Road:GetChildren() do
		local i = m:GetAttribute("Index")
		if typeof(i) == "number" and i > last then last, lastCf = i, (m :: Model):GetPivot() end
	end
	local look = Vector3.new(lastCf.LookVector.X, 0, lastCf.LookVector.Z).Unit
	local h = math.deg(math.atan2(look.Z, look.X))
	local pos = Vector3.new(lastCf.Position.X, 0, lastCf.Position.Z) + look * (PIECE / 2) -- the end of the last piece
	local old = f.Edge:FindFirstChild("TunnelEast")
	if old then old:Destroy() end

	local i = last
	local function centre(): CFrame
		return frame(pos + look * (PIECE / 2), h)
	end
	-- more straight city pieces only (a later run), then the tunnel at the new end
	if cityOnly then
		for _ = 1, cityOnly do
			i += 1
			cityPiece(kit, f, i, centre() * CFrame.new(0, if i % 2 == 0 then 0.02 else 0, 0))
			pos += look * PIECE
		end
		tunnelEast(kit, f.Edge, frame(pos, h))
		return string.format("pieces %d-%d added, road now ends at (%.0f, %.0f)", last + 1, i, pos.X, pos.Z)
	end
	-- 1. city pieces before the bridge
	for _ = 1, CITY_BEFORE do
		i += 1
		cityPiece(kit, f, i, centre() * CFrame.new(0, if i % 2 == 0 then 0.02 else 0, 0))
		pos += look * PIECE
	end
	-- 2. Stanley Bridge with the cove on the city side
	local cove = Instance.new("Folder")
	cove.Name = "StanleyCove"
	cove.Parent = f.Landmarks
	local bridgeStart = pos
	for k, b in BRIDGE do
		i += 1
		local c = centre()
		local wrap = Instance.new("Model")
		wrap.Name = "Bridge" .. i
		local model: Model
		if b.turned then
			-- origin at this piece's far end (its low end); the model runs back toward where you came from
			model = put(kit, b.model, frame(pos + look * PIECE, h) * CFrame.new(0, b.origin, 0), wrap)
		else
			-- origin at this piece's start end; the model runs forward (its +Z turned to the driving direction)
			model = put(kit, b.model, frame(pos, h) * CFrame.new(0, b.origin, 0) * CFrame.Angles(0, math.pi, 0), wrap)
		end
		_ = model
		wrap.WorldPivot = c * CFrame.new(0, b.centre, 0)
		wrap:SetAttribute("Index", i)
		wrap:SetAttribute("Bridge", true)
		wrap.Parent = f.Road
		-- the cove: a beach, then the sidewalk, apartments and backdrop CITY_SETBACK studs further back
		block(cove, "Beach", Vector3.new(80.4, 2.4, PIECE), c * CFrame.new(136.2, -1.05, 0), SAND)
		put(kit, "K07_Sidewalk", c * CFrame.new(RoadSpec.SIDEWALK_PIVOT + CITY_SETBACK, 0, 0), cove)
		put(kit, "K03_Apartment", c * CFrame.new(68.4 + CITY_SETBACK, 0, 0) * CFrame.Angles(0, math.rad(90), 0), cove)
		block(cove, "Backdrop", Vector3.new(4, 100, 72), c * CFrame.new(96 + CITY_SETBACK, 50, 0), BACKDROP)
		if k % 3 == 2 then put(kit, "K05_Palm", c * CFrame.new(150, 0.15, 0), cove) end
		pos += look * PIECE
	end
	-- close the cove at both ends: quay walls under the city side and the promenade, side walls up to the backdrop
	for _, at in { bridgeStart, pos } do
		local j = frame(at, h)
		block(cove, "QuayWallCity", Vector3.new(144, 14, 2), j * CFrame.new(104.4, -6.4, 0), STONE)
		block(cove, "QuayWallSea", Vector3.new(24.8, 14, 2), j * CFrame.new(-44.6, -6.4, 0), STONE)
		block(cove, "SideWall", Vector3.new(144, 100, 4), j * CFrame.new(168, 50, 0), BACKDROP)
	end
	-- 3. city pieces after the bridge, then the tunnel
	for _ = 1, CITY_AFTER do
		i += 1
		cityPiece(kit, f, i, centre() * CFrame.new(0, if i % 2 == 0 then 0.02 else 0, 0))
		pos += look * PIECE
	end
	tunnelEast(kit, f.Edge, frame(pos, h))
	slice:SetAttribute("ExtendedEast", true)
	return string.format("pieces %d-%d added (bridge %d-%d), road now ends at (%.0f, %.0f)", last + 1, i, last + CITY_BEFORE + 1,
		last + CITY_BEFORE + #BRIDGE, pos.X, pos.Z)
end
