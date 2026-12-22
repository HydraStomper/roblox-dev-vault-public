--!strict
-- MapWorldDress (Studio command bar tool, Edit mode): the visual-overhaul sea and the "something every few
-- seconds" dressing along the sea road near spawn. Every step is short and idempotent; save after each:
--   local D = require(game.ServerStorage.Tools.MapWorldDress)
--   D.prepare(game.ServerStorage.MapProps_v2)  -- raw asset import -> coloured templates in ServerStorage.MapProps
--   D.sea(1) D.sea(2) D.sea(3)                  -- turquoise shelf, a third of the pieces per call
--   D.foam()  D.life()  D.plaza()  D.beaches()  D.awnings()  D.stunts({ cf, ... })
-- Map edge (step 2): D.fillVoids(x0, x1, z0, z1) per area, D.park(), D.backdrops(), D.gulls(), D.library()
-- Positions come from the sea-road pieces (Workspace.SeaFrontSlice.Road, attribute Index). In a piece's frame
-- +X is the city side, -X the sea; a K02_Promenade's wall face is at local X -12.4.
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local D = {}
local SEA_X, SEA_RANGE = -100, 520 -- shelf and foam cover promenade pieces within this x range of spawn
local WATER_TOP = -1.2

local function C(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end

-- colour + material per mesh name prefix (the Blender object names in map_props_v2.py)
local LOOK: { [string]: { Color3 | string } } = {
	Pot = { C(224, 112, 63), "SmoothPlastic" }, Soil = { C(120, 80, 50), "Ground" }, Bush = { C(63, 179, 79), "SmoothPlastic" },
	Post = { C(35, 50, 74), "SmoothPlastic" }, Band = { C(255, 201, 60), "SmoothPlastic" }, Body = { C(31, 181, 168), "SmoothPlastic" },
	Lid = { C(35, 50, 74), "SmoothPlastic" }, Float = { C(238, 75, 59), "SmoothPlastic" }, Pole = { C(35, 50, 74), "SmoothPlastic" },
	Light = { C(255, 201, 60), "Neon" }, Hull = { C(47, 143, 232), "SmoothPlastic" }, Bottom = { C(238, 75, 59), "SmoothPlastic" },
	Deck = { C(176, 122, 74), "WoodPlanks" }, Cabin = { C(255, 255, 255), "SmoothPlastic" }, Roof = { C(255, 201, 60), "SmoothPlastic" },
	Window = { C(35, 50, 74), "Glass" }, Mast = { C(176, 122, 74), "Wood" }, Flag = { C(238, 75, 59), "SmoothPlastic" },
	Ring = { C(255, 138, 43), "SmoothPlastic" }, Cart = { C(255, 255, 255), "SmoothPlastic" }, Stripe = { C(255, 111, 168), "SmoothPlastic" },
	Wheel = { C(35, 50, 74), "SmoothPlastic" }, Umbrella = { C(255, 201, 60), "SmoothPlastic" }, Cone = { C(214, 160, 100), "SmoothPlastic" },
	Scoop = { C(255, 111, 168), "SmoothPlastic" }, Basin = { C(244, 235, 218), "SmoothPlastic" }, Pool = { C(95, 211, 240), "Glass" },
	Column = { C(224, 112, 63), "SmoothPlastic" }, UpperWater = { C(95, 211, 240), "Glass" }, Spout = { C(95, 211, 240), "Glass" },
	Shade = { C(31, 181, 168), "SmoothPlastic" }, Bed = { C(255, 255, 255), "SmoothPlastic" }, Towel = { C(255, 138, 43), "SmoothPlastic" },
	Rock = { C(140, 150, 163), "Slate" }, Tower = { C(255, 255, 255), "SmoothPlastic" }, Gallery = { C(35, 50, 74), "SmoothPlastic" },
	Lamp = { C(255, 220, 120), "Neon" }, Cap = { C(238, 75, 59), "SmoothPlastic" }, Belly = { C(255, 255, 255), "SmoothPlastic" },
	Fin = { C(47, 143, 232), "SmoothPlastic" }, Tail = { C(47, 143, 232), "SmoothPlastic" }, Eye = { C(30, 34, 40), "SmoothPlastic" },
	Wing = { C(255, 255, 255), "SmoothPlastic" }, Beak = { C(255, 138, 43), "SmoothPlastic" },
	AwnRed = { C(238, 75, 59), "SmoothPlastic" }, AwnWhite = { C(255, 255, 255), "SmoothPlastic" }, Valance = { C(238, 75, 59), "SmoothPlastic" },
	Flower = { C(255, 111, 168), "SmoothPlastic" },
	ShadeA = { C(31, 181, 168), "SmoothPlastic" }, ShadeB = { C(255, 255, 255), "SmoothPlastic" },
	BedBack = { C(255, 255, 255), "SmoothPlastic" }, BedStripe = { C(255, 138, 43), "SmoothPlastic" }, BedLeg = { C(35, 50, 74), "SmoothPlastic" },
	RampTop = { C(255, 201, 60), "SmoothPlastic" }, RampSide = { C(35, 50, 74), "SmoothPlastic" },
	WingTip = { C(140, 150, 163), "SmoothPlastic" }, PipeTop = { C(255, 201, 60), "SmoothPlastic" },
	PipeEnd = { C(35, 50, 74), "SmoothPlastic" }, PipeBack = { C(35, 50, 74), "SmoothPlastic" },
	PipeDeck = { C(255, 255, 255), "SmoothPlastic" }, Coping = { C(255, 255, 255), "Metal" },
	Board = { C(255, 201, 60), "SmoothPlastic" }, Arrow = { C(35, 50, 74), "SmoothPlastic" },
}
local FLOWERS = { C(255, 111, 168), C(255, 201, 60), C(255, 255, 255) }
local SOLID = { Pot = true, Post = true, Cart = true, Basin = true, Column = true, Bed = true, Rock = true, Tower = true,
	RampTop = true, RampSide = true, PipeTop = true, PipeEnd = true, PipeBack = true, PipeDeck = true }

local function pieces(): { [number]: CFrame }
	local t = {}
	for _, m in (Workspace :: any).SeaFrontSlice.Road:GetChildren() do
		local i = m:GetAttribute("Index")
		if typeof(i) == "number" then t[i] = m:GetPivot() end
	end
	return t
end

local function folder(parent: Instance, name: string, fresh: boolean): Folder
	local f = parent:FindFirstChild(name)
	if f and fresh then f:Destroy() f = nil end
	if not f then f = Instance.new("Folder") f.Name = name f.Parent = parent end
	return f :: Folder
end

-- raw glTF import (nested *_Node models) -> one flat coloured Model per prop, pivot at the bottom centre
function D.prepare(src: Instance): string
	local out = folder(ServerStorage, "MapProps", true)
	local report = {}
	for _, prop in src:GetChildren() do
		if prop:IsA("Model") and #prop:GetDescendants() > 1 then
			local m = Instance.new("Model")
			m.Name = prop.Name
			local k = 0
			for _, p in prop:GetDescendants() do
				if p:IsA("MeshPart") then
					local q = p:Clone()
					local key = string.match(p.Name, "^[%a]+") or p.Name
					local look = LOOK[key]
					if look then q.Color = look[1] :: Color3 q.Material = (Enum.Material :: any)[look[2] :: string] end
					if key == "Flower" then k += 1 q.Color = FLOWERS[k % 3 + 1] end
					if key == "Body" and prop.Name == "Seagull" then q.Color = C(255, 255, 255) end
					if key == "Body" and prop.Name == "Dolphin" then q.Color = C(47, 143, 232) end
					if key == "PipeTop" and prop.Name == "QuarterPipe" then q.Color = C(31, 181, 168) end
					if key == "Tower" then k += 1 if k % 2 == 1 then q.Color = C(238, 75, 59) end end
					if (look and look[2] == "Glass") then q.Transparency = 0.25 end
					q.Name = key
					q.Anchored = true
					q.CanCollide = SOLID[key] == true
					q.CanQuery = q.CanCollide
					q.CanTouch = false
					q.CastShadow = q.Size.Magnitude > 4
					if q.CanCollide then
						q.CollisionFidelity = if key == "RampTop" or key == "PipeTop" then Enum.CollisionFidelity.PreciseConvexDecomposition else Enum.CollisionFidelity.Box
					end
					q.Parent = m
				end
			end
			local cf, size = m:GetBoundingBox()
			m.WorldPivot = CFrame.new(cf.Position - Vector3.new(0, size.Y / 2, 0))
			m.Parent = out
			table.insert(report, m.Name)
		end
	end
	return table.concat(report, " ")
end

local function place(name: string, cf: CFrame, parent: Instance, scale: number?): Model?
	local t = (ServerStorage :: any).MapProps:FindFirstChild(name)
	if not t then warn("[MapWorldDress] no template " .. name) return nil end
	local m = t:Clone()
	if scale and scale ~= 1 then m:ScaleTo(scale) end
	m:PivotTo(cf)
	m.Parent = parent
	return m
end

local function promenades(): { CFrame }
	local t = {}
	for _, m in (Workspace :: any).SeaFrontSlice.Promenade:GetChildren() do
		if m.Name == "K02_Promenade" then
			local cf = m:GetPivot()
			if math.abs(cf.Position.X - SEA_X) < SEA_RANGE and cf.Position.Z < -1800 then table.insert(t, cf) end
		end
	end
	table.sort(t, function(a, b) return a.Position.X < b.Position.X end)
	return t
end

-- turquoise shallows: deepen the water and lay a sand slope from the wall face outwards (part = 1, 2 or 3)
function D.sea(part: number): number
	local T = Workspace.Terrain
	local list = promenades()
	local n = 0
	for i, cf in list do
		if (i - 1) % 3 + 1 == part then
			local function slab(x0: number, x1: number, top: number, bottom: number, mat: Enum.Material)
				T:FillBlock(cf * CFrame.new(-12.4 - (x0 + x1) / 2, (top + bottom) / 2 - cf.Position.Y, 0), Vector3.new(x1 - x0, top - bottom, 66), mat)
			end
			slab(-1, 200, -0.5, -46, Enum.Material.Air) -- FillBlock(Water) does not replace sand, so clear first
			slab(-1, 200, WATER_TOP, -44, Enum.Material.Water)
			-- a gentle slope, so no hard line where the shelf meets the deep water
			for s, step in { { 0, 30, -10 }, { 30, 60, -14 }, { 60, 95, -19 }, { 95, 135, -25 }, { 135, 200, -32 } } do
				slab(step[1], step[2], step[3], -44, Enum.Material.Sand)
			end
			n += 1
			task.wait()
		end
	end
	return n
end

-- white foam band at the foot of the sea wall, three strips fading out
function D.foam(): number
	local f = folder((Workspace :: any).SeaFrontSlice.Sea, "Foam", true)
	local n = 0
	for _, cf in promenades() do
		for _, s in { { 0, 2.2, 0.2 }, { 2.2, 3.0, 0.55 }, { 5.2, 3.5, 0.8 } } do
			local p = Instance.new("Part")
			p.Name = "Foam"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.SmoothPlastic
			p.Color = C(245, 250, 255)
			p.Transparency = s[3]
			p.Size = Vector3.new(s[2], 0.15, 65)
			p.CFrame = cf * CFrame.new(-12.4 - s[1] - s[2] / 2, WATER_TOP + 0.15 - cf.Position.Y, 0)
			p.Parent = f
			n += 1
		end
	end
	return n
end

-- the sea: boats, buoys, lighthouse island, dolphins and seagulls (the client Life script animates the tagged ones)
function D.life(): number
	local f = folder((Workspace :: any).SeaFrontSlice.Sea, "Life", true)
	local P = pieces()
	local function sea(i: number, out: number, along: number, y: number, yaw: number): CFrame
		local cf = P[i] * CFrame.new(-56.8 - out, 0, along)
		return CFrame.new(cf.Position.X, y, cf.Position.Z) * P[i].Rotation * CFrame.Angles(0, math.rad(yaw), 0)
	end
	local list = {
		{ "Boat", sea(17, 70, -10, -2.6, 75), 1, "Bob" }, { "Boat", sea(18, 110, 20, -2.6, 100), 1, "Bob" },
		{ "Boat", sea(24, 160, 0, -2.6, 60), 1.1, "Bob" }, { "Boat", sea(27, 230, -20, -2.6, 120), 1.1, "Bob" },
		{ "Buoy", sea(17, 140, 0, -1.6, 0), 1.2, "Bob" }, { "Buoy", sea(19, 150, 0, -1.6, 0), 1.2, "Bob" },
		{ "Buoy", sea(21, 160, 0, -1.6, 0), 1.2, "Bob" }, { "Buoy", sea(23, 160, 0, -1.6, 0), 1.2, "Bob" },
		{ "Buoy", sea(25, 150, 0, -1.6, 0), 1.2, "Bob" },
		{ "Lighthouse", sea(25, 330, 0, -3, 0), 1.6, nil },
		{ "Dolphin", sea(23, 110, 0, -1, 90), 1.2, "Jump" }, { "Dolphin", sea(23, 116, 14, -1, 90), 1.0, "Jump" },
		{ "Seagull", sea(21, -70, 0, 30, 0), 1.6, "Circle" }, { "Seagull", sea(22, -20, 0, 34, 0), 1.6, "Circle" },
		{ "Seagull", sea(19, 30, 0, 26, 0), 1.6, "Circle" },
	}
	for _, e in list do
		local m = place(e[1] :: string, e[2] :: CFrame, f, e[3] :: number)
		if m and e[4] then m:SetAttribute("Life", e[4]) m:AddTag("MapLife") end
	end
	-- a small sandy island under the lighthouse
	local lh = sea(25, 330, 0, 0, 0)
	Workspace.Terrain:FillCylinder(CFrame.new(lh.Position.X, -6, lh.Position.Z), 10, 22, Enum.Material.Sand)
	return #f:GetChildren()
end

-- Raml Station plaza (pieces 20-21, city side, x 44..70) and the promenade beside it; spawn at piece 21 (58, 20) stays clear
function D.plaza(): number
	local f = folder(folder(Workspace.StreetLife, "RamlStretch", false), "Plaza", true)
	local P = pieces()
	local function at(i: number, x: number, z: number, yaw: number?): CFrame
		local cf = P[i]
		return CFrame.new((cf * CFrame.new(x, 0, z)).Position.X, 0.42, (cf * CFrame.new(x, 0, z)).Position.Z) * cf.Rotation * CFrame.Angles(0, math.rad(yaw or 0), 0)
	end
	for _, i in { 20, 21 } do
		for z = -28, 28, 8 do place("Bollard", at(i, 45.6, z), f, 1) end
	end
	local fountain = place("Fountain", at(20, 58, 0), f, 1)
	local spout = fountain and fountain:FindFirstChild("Spout")
	if spout then
		local e = Instance.new("ParticleEmitter")
		e.Name = "Spray"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(200, 240, 255))
		e.LightEmission = 0.3
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.25) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.9, 1.2)
		e.Rate = 30
		e.Speed = NumberRange.new(11, 14)
		e.SpreadAngle = Vector2.new(14, 14)
		e.Acceleration = Vector3.new(0, -28, 0)
		e.EmissionDirection = Enum.NormalId.Top
		e.Parent = spout
		fountain:SetAttribute("Life", "Spray")
		fountain:AddTag("MapLife")
	end
	place("Planter", at(20, 50, -24), f, 1) place("Planter", at(20, 50, 24), f, 1)
	place("Planter", at(21, 50, -20), f, 1) place("Planter", at(21, 68, -4), f, 1)
	place("IceCreamCart", at(21, 52, -6, 90), f, 1)
	place("Bin", at(20, 49, -14), f, 1) place("Bin", at(21, 49, 6), f, 1)
	local bench = (ServerStorage :: any).CityKit.K06_Bench
	for _, cf in { at(20, 66, -14, 90), at(20, 66, 14, 90) } do
		local b = bench:Clone()
		b:PivotTo(cf * CFrame.new(0, b:GetExtentsSize().Y / 2, 0))
		b.Parent = f
	end
	-- promenade (sea side), pieces 17-26: planters and bins between the palms, beach sets and a second cart
	local g = folder(folder(Workspace.StreetLife, "RamlStretch", false), "Promenade", true)
	for i = 17, 26 do
		place("Planter", at(i, -48.9, 16), g, 0.8)
		if i % 2 == 0 then place("Bin", at(i, -45.5, -20), g, 1) end
	end
	place("IceCreamCart", at(19, -50, 0, -90), g, 1)
	return #f:GetChildren() + #g:GetChildren()
end

-- beach strips with umbrellas beside the sea wall (pieces 18 and 26): sand just above the water, 26 studs out
function D.beaches(): number
	local f = folder(folder(Workspace.StreetLife, "RamlStretch", false), "Beaches", true)
	local P = pieces()
	local n = 0
	for _, i in { 18, 26 } do
		local cf = P[i] * CFrame.new(-56.8 - 13, 0, 0)
		local flat = CFrame.new(cf.Position.X, 0, cf.Position.Z) * P[i].Rotation
		Workspace.Terrain:FillBlock(flat * CFrame.new(0, -5.6, 0), Vector3.new(26, 9, 60), Enum.Material.Sand) -- top at -1.1
		for k, z in { -18, 0, 18 } do
			local m = place("BeachSet", flat * CFrame.new(-2, -1.0, z) * CFrame.Angles(0, math.rad(90 + k * 25), 0), f, 1)
			if m then n += 1 end
		end
	end
	return n
end

-- kicker ramps and stunt spots: explicit world CFrames chosen in Studio, off the traffic lanes
function D.stunts(spots: { CFrame }): number
	local f = folder(folder(Workspace.StreetLife, "RamlStretch", false), "Stunts", true)
	for _, cf in spots do place("Ramp", cf, f, 1) end
	return #spots
end

-- fill only real holes: a downward ray from y 200 that hits nothing at an 8-stud grid cell gets a grass column
-- (top at y 0.2). Rows are processed with task.wait, so one call stays short; returns cells filled.
function D.fillVoids(x0: number, x1: number, z0: number, z1: number): number
	local T = Workspace.Terrain
	local rp = RaycastParams.new()
	rp.IgnoreWater = false
	local n = 0
	for x = x0, x1, 8 do
		for z = z0, z1, 8 do
			if not Workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -260, 0), rp) then
				T:FillBlock(CFrame.new(x, -3.8, z), Vector3.new(8, 8, 8), Enum.Material.Grass)
				n += 1
			end
		end
		task.wait()
	end
	return n
end

-- Raml Park in the strip between District B and District R behind the station (x -405..-199, z -1715..-925):
-- a paved walk with planters and palms, and the stunt park on an asphalt pad in its middle (no traffic there)
local PARK_X0, PARK_X1, PARK_Z0, PARK_Z1 = -405, -199, -1715, -925
function D.park(): number
	local f = folder(Workspace.StreetLife, "RamlPark", true)
	local cx = (PARK_X0 + PARK_X1) / 2
	local function part(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, collide: boolean)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, collide, collide, false
		p.CastShadow = false
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = f
		return p
	end
	-- the stunt pad (180 x 220, dark asphalt, yellow edge lines) with soft 4-stud walls and one entry gap (east, south end)
	local padZ = -1330
	local HW, HL = 90, 110
	part("StuntPad", Vector3.new(HW * 2, 0.5, HL * 2), CFrame.new(cx, 0.45, padZ), C(52, 58, 72), Enum.Material.Asphalt, true)
	for _, dz in { -HL + 1.5, HL - 1.5 } do
		part("PadLine", Vector3.new(HW * 2 - 6, 0.52, 1.2), CFrame.new(cx, 0.47, padZ + dz), C(255, 201, 60), Enum.Material.SmoothPlastic, false)
	end
	local function wall(x: number, z: number, sx: number, sz: number)
		part("SoftWall", Vector3.new(sx, 4, sz), CFrame.new(x, 2.5, z), C(31, 181, 168), Enum.Material.SmoothPlastic, true)
		part("SoftWallCap", Vector3.new(sx + 0.4, 0.6, sz + 0.4), CFrame.new(x, 4.8, z), C(255, 255, 255), Enum.Material.SmoothPlastic, true)
	end
	wall(cx, padZ - HL - 1, HW * 2 + 4, 2) -- north
	wall(cx, padZ + HL + 1, HW * 2 + 4, 2) -- south
	wall(cx - HW - 1, padZ, 2, HL * 2) -- west
	local GAP0, GAP1 = padZ + 70, padZ + 104 -- entry gap in the east wall
	wall(cx + HW + 1, (padZ - HL + GAP0) / 2, 2, GAP0 - (padZ - HL))
	wall(cx + HW + 1, (GAP1 + padZ + HL) / 2, 2, padZ + HL - GAP1)
	-- the central walk, north and south of the pad (not across it)
	for _, seg in { { PARK_Z0, padZ - HL - 3 }, { padZ + HL + 3, PARK_Z1 } } do
		local len, mid = seg[2] - seg[1], (seg[1] + seg[2]) / 2
		part("Walk", Vector3.new(18, 0.4, len), CFrame.new(cx, 0.4, mid), C(240, 226, 196), Enum.Material.Pavement, true)
		for _, dx in { -9.5, 9.5 } do
			part("WalkEdge", Vector3.new(1.2, 0.45, len), CFrame.new(cx + dx, 0.42, mid), C(224, 112, 63), Enum.Material.SmoothPlastic, true)
		end
	end
	local Y = 0.7
	-- half-pipe in the middle, length along Z (open ends face the quarter-pipes)
	place("HalfPipe", CFrame.new(cx, Y, padZ) * CFrame.Angles(0, math.rad(90), 0), f, 1)
	-- quarter-pipes at both ends of the middle line, walls outward, open side into the pad
	place("QuarterPipe", CFrame.new(cx, Y, padZ - 92), f, 1)
	place("QuarterPipe", CFrame.new(cx, Y, padZ + 92) * CFrame.Angles(0, math.pi, 0), f, 1)
	-- two tabletop lanes (each tabletop ~58 long), opposite directions, 30+ studs of flat landing after each
	for _, lane in { { cx - 60, -90 }, { cx + 60, 90 } } do
		local dir = if lane[2] == -90 then 1 else -1 -- -90 drives toward +Z
		for _, at in { -61, 27 } do
			place("Ramp", CFrame.new(lane[1], Y, padZ + at * dir) * CFrame.Angles(0, math.rad(lane[2]), 0), f, 1)
		end
	end
	place("StuntSign", CFrame.new(cx + HW + 14, 0.2, (GAP0 + GAP1) / 2) * CFrame.Angles(0, math.rad(90), 0), f, 1.2)
	-- greenery along the walk outside the pad
	for z = PARK_Z0 + 30, PARK_Z1 - 30, 48 do
		if math.abs(z - padZ) > 125 then
			place("Planter", CFrame.new(cx - 16, 0.2, z), f, 1.2)
			place("Planter", CFrame.new(cx + 16, 0.2, z + 24), f, 1.2)
		end
	end
	local palm = (ServerStorage :: any).CityKit.K05_Palm
	for z = PARK_Z0 + 50, PARK_Z1 - 50, 96 do
		if math.abs(z - padZ) > 130 then
			for _, x in { PARK_X0 + 18, PARK_X1 - 18 } do
				local pm = palm:Clone()
				pm:PivotTo(CFrame.new(x, 0.2 + pm:GetExtentsSize().Y / 2, z))
				pm.Parent = f
			end
		end
	end
	return #f:GetChildren()
end

-- the tall grey Backdrop walls only hid the void; with the holes filled the city behind shows, so remove those
-- in front of the filled area (kept in ServerStorage.MapBackup)
function D.backdrops(x0: number, x1: number): number
	local bk = folder(folder(ServerStorage, "MapBackup", false), "Backdrops", false)
	local n = 0
	for _, p in (Workspace :: any).SeaFrontSlice.Edge:GetChildren() do
		if p.Name == "Backdrop" and p:IsA("BasePart") and p.Position.X > x0 and p.Position.X < x1 then
			p.Parent = bk
			n += 1
		end
	end
	return n
end

-- seagulls: white with grey wing tips, smaller, higher and further out over the water (advisor review)
function D.gulls(): number
	local f = (Workspace :: any).SeaFrontSlice.Sea:FindFirstChild("Life")
	if not f then return 0 end
	for _, m in f:GetChildren() do if m.Name == "Seagull" then m:Destroy() end end
	local P = pieces()
	local n = 0
	for _, g in { { 21, 60, 0, 48 }, { 22, 110, 30, 55 }, { 19, 90, -20, 52 }, { 24, 150, 0, 60 } } do
		local cf = P[g[1]] * CFrame.new(-56.8 - g[2], 0, g[3])
		local m = place("Seagull", CFrame.new(cf.Position.X, g[4], cf.Position.Z), f, 1.2)
		if m then m:SetAttribute("Life", "Circle") m:AddTag("MapLife") n += 1 end
	end
	return n
end

-- the Library on the Sea (a taxi destination) reads as a grey wedge on the horizon: repaint it bright and glossy
function D.library(): number
	local lib = (Workspace :: any).CityLandmarks:FindFirstChild("L12_Library")
	if not lib then return 0 end
	local n = 0
	for _, p in lib:GetDescendants() do
		if p:IsA("BasePart") then
			local h, s, v = p.Color:ToHSV()
			if s < 0.15 and v < 0.85 then -- the greys: roof and walls
				p.Color = if p.Size.Y < 20 then C(170, 215, 240) else C(244, 235, 218)
				if p.Size.Y < 20 then p.Material = Enum.Material.Glass p.Reflectance = 0.15 end
				n += 1
			end
		end
	end
	return n
end

-- striped awnings over the shop fronts east of the side street (SeaFrontSlice.City ShopFront parts)
function D.awnings(): number
	local f = folder(folder(Workspace.StreetLife, "RamlStretch", false), "Awnings", true)
	local n = 0
	for _, d in (Workspace :: any).SeaFrontSlice.City:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "ShopFront" and d.Position.X > -60 and d.Position.X < 200 and d.Position.Z > -1800 then
			-- turn the front's frame so its -Z (front) points to the sea side (-Z world), then hang the awning above it
			local face = if d.CFrame.LookVector.Z < 0 then d.CFrame else d.CFrame * CFrame.Angles(0, math.pi, 0)
			local top = face * CFrame.new(0, d.Size.Y / 2 + 1.5, -d.Size.Z / 2 - 2)
			local m = place("Awning", top, f, math.max(0.6, d.Size.X / 12))
			if m then n += 1 end
			if n % 10 == 0 then task.wait() end
		end
	end
	return n
end

return D
