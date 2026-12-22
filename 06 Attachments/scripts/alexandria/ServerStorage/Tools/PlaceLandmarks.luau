--!strict
-- PlaceLandmarks (edit-time tool): puts the approved city landmarks (ServerStorage.CityKit L12-L16, L18-L22) into the city.
-- Every landmark's origin is the middle of its front at pavement level, front toward its -Z (ImportCityKit). A spot is a
-- frame (a sea road piece, a district's entry piece, or the canal road's frame), a position in that frame and the way the
-- front looks. For each landmark:
--   - kit buildings (models named B0...), sea-row backdrops and bend fillers inside its footprint are removed;
--   - "sea" landmarks stand on a stone platform built out into the sea, and the promenade's sea wall, cap and railing
--     (and bend wall fillers) in front of them are taken away so people walk straight on;
--   - "fence" landmarks (in the empty land behind the canal road) get paving under them and walls round their back and
--     sides, so nobody sees past the edge;
--   - "forecourt" adds paving between the pavement and a front set back from it;
--   - a taxi stop is added where noted (CityLandmarks.TaxiStops, read by TaxiService, or the canal road's TaxiStops).
-- Sea road landmarks also have drop-off places in TaxiConfig.PLACES (by piece).
-- Not placed: L11 Stanley Bridge (built into the sea road by ExtendSeaFront), L17 flyover (no two-level crossing yet).
-- Run after BuildDistrict (all), BuildCanalRoad and SeaFrontBuildings; a second run replaces Workspace.CityLandmarks
-- (buildings it removed stay removed; run the builders again to get them back).
-- Command bar: print(require(game.ServerStorage.Tools.PlaceLandmarks:Clone())())
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local PAVE = 0.6 -- pavement / promenade top above the road
local STONE = Color3.fromRGB(178, 162, 136)
local PAVING = Color3.fromRGB(184, 164, 130)
local BACKDROP = Color3.fromRGB(168, 160, 148)
-- each district's entry piece (BuildDistrict DISTRICTS[...].entry): its frame is the district's frame
local DISTRICT_ENTRY: { [string]: number } = { B = 4, C = 47, D = 64, E = 74, R = 22 }

type Frame = "piece" | "district" | "canal"
type Spot = {
	id: string, -- template name in CityKit
	frame: Frame, ref: string | number, -- piece index, district letter, or "canal"
	u: number, v: number, -- position of the front middle in the frame (piece frame: u = local X (city +), v = local Z)
	face: Vector3, -- the way the front looks, in (u, 0, v)
	w: number, d: number, -- footprint (studs): width along the front, depth behind it
	sea: boolean?, fence: boolean?, forecourt: number?, -- forecourt: studs of paving in front of the front
	stop: string?, stopU: number?, stopV: number?, -- taxi stop (lane middle) in the same frame, and its name
}

-- piece frames: local +X = city side, -X = sea side, the road runs along local Z; promenade sea edge at x -56.4,
-- city pavement back edge at x 48.4
local SPOTS: { Spot } = {
	-- in District R (frame = its entry piece 22: u inland, v west), see BuildDistrict
	{ id = "L15_Stadium", frame = "district", ref = "R", u = 267.2, v = -564, face = Vector3.new(-1, 0, 0), w = 443.2, d = 344 },
	{ id = "L14_RailwayStation", frame = "district", ref = "R", u = 400, v = -27.2, face = Vector3.new(0, 0, 1), w = 240, d = 188 },
	{ id = "L13_BigSquare", frame = "district", ref = "R", u = 672.8, v = -150, face = Vector3.new(1, 0, 0), w = 160, d = 120 },
	-- Sidi Gaber station on District D's Station Road (row u 360 between v -240 and 0), 4 studs back so its canopy
	-- stays over the pavement
	{ id = "L16_SidiGaberStation", frame = "district", ref = "D", u = 391.2, v = -120, face = Vector3.new(-1, 0, 0), w = 160, d = 64,
		forecourt = 4 },
	-- the sports club faces the canal road in the empty land between Districts C and D
	{ id = "L21_SportsClub", frame = "canal", ref = "canal", u = 1092.8, v = -304, face = Vector3.new(1, 0, 0), w = 320, d = 240,
		fence = true, stop = "Sports Club", stopU = 1113, stopV = -304 },
	-- sea road, city side: the mall in front of District D's east half, the tower hotel in the gap before District E
	-- (22 studs back so the drop-off canopy stays off the road)
	{ id = "L20_Mall", frame = "piece", ref = 68, u = 48.4, v = 0, face = Vector3.new(-1, 0, 0), w = 280, d = 192 },
	{ id = "L18_TowerHotel", frame = "piece", ref = 71, u = 70.4, v = 0, face = Vector3.new(-1, 0, 0), w = 80, d = 80, forecourt = 22 },
	-- sea road, sea side, on platforms
	{ id = "L12_Library", frame = "piece", ref = 43, u = -56.4, v = 32, face = Vector3.new(1, 0, 0), w = 288, d = 338.4, sea = true },
	{ id = "L22_MemorialPark", frame = "piece", ref = 7, u = -56.4, v = 0, face = Vector3.new(1, 0, 0), w = 240, d = 200, sea = true },
	{ id = "L19_PalaceGate", frame = "piece", ref = 80, u = -56.4, v = 0, face = Vector3.new(1, 0, 0), w = 272, d = 340, sea = true },
}

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = true; p.CanQuery = true; p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function topModel(inst: Instance): Instance
	local m = inst
	while m.Parent and m.Parent ~= Workspace and not (m.Parent:IsA("Folder") and m:IsA("Model")) do m = m.Parent end
	return m
end

return function(): string
	local kit = ServerStorage:FindFirstChild("CityKit")
	assert(kit, "no ServerStorage.CityKit")
	local slice = Workspace:FindFirstChild("SeaFrontSlice")
	assert(slice, "no SeaFrontSlice")
	local pieces: { [number]: CFrame } = {}
	for _, r in (slice:FindFirstChild("Road") :: Instance):GetChildren() do
		local i = r:GetAttribute("Index")
		if r:IsA("Model") and typeof(i) == "number" then pieces[i] = r:GetPivot() end
	end
	local function frameOf(s: Spot): CFrame
		if s.frame == "piece" then
			local cf = pieces[s.ref :: number]
			assert(cf, "no sea road piece " .. tostring(s.ref))
			return cf - Vector3.new(0, cf.Y, 0)
		elseif s.frame == "district" then
			local folder = Workspace:FindFirstChild("District_" .. tostring(s.ref))
			assert(folder, "no District_" .. tostring(s.ref))
			-- BuildDistrict's frame D: the entry piece's pivot, level with the ground
			local entry = DISTRICT_ENTRY[tostring(s.ref)]
			local cf: CFrame? = if entry then pieces[entry] else nil
			assert(cf, "no entry piece for District_" .. tostring(s.ref))
			return (cf :: CFrame) - Vector3.new(0, (cf :: CFrame).Y, 0)
		else
			local cf = pieces[47] -- BuildCanalRoad's frame
			assert(cf, "no sea road piece 47")
			return cf - Vector3.new(0, cf.Y, 0)
		end
	end

	local old = Workspace:FindFirstChild("CityLandmarks")
	if old then old:Destroy() end
	local canalStops = Workspace:FindFirstChild("CanalRoad") and (Workspace :: any).CanalRoad:FindFirstChild("TaxiStops")
	if canalStops then
		for _, p in canalStops:GetChildren() do if p:GetAttribute("Landmark") then p:Destroy() end end
	end
	local root = Instance.new("Folder")
	root.Name = "CityLandmarks"
	local stops = Instance.new("Folder")
	stops.Name = "TaxiStops"
	stops.Parent = root
	root.Parent = Workspace

	local removed, opened, placed = 0, 0, 0
	for _, s in SPOTS do
		local template = kit:FindFirstChild(s.id)
		assert(template and template:IsA("Model"), "no template " .. s.id)
		local F = frameOf(s)
		local front = F * CFrame.new(s.u, PAVE, s.v) * CFrame.lookAt(Vector3.zero, s.face)
		-- 1. clear the footprint (and the forecourt in front of it): kit buildings, sea-row backdrops, bend fillers; the
		-- canal road's and districts' long walls are cut back to either side instead
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { root }
		local fc = s.forecourt or 0
		local box = front * CFrame.new(0, 50, (s.d - fc) / 2)
		local gone: { [Instance]: boolean } = {}
		for _, p in Workspace:GetPartBoundsInBox(box, Vector3.new(s.w - 2, 98, s.d + fc - 1), params) do
			local m = topModel(p)
			if m:IsA("Model") and m.Name:match("^B0%d") and not gone[m] then
				gone[m] = true
			elseif (p.Name == "Backdrop" and p.Parent and p.Parent.Name == "Edge") or p.Name == "Facade" then
				gone[p] = true
			elseif p.Name == "Backdrop" and p.Parent and p.Parent.Name == "Walls" and p:IsA("Part") then
				-- a long wall: keep what lies outside the landmark's width (and its fence), drop the middle
				local long = if p.Size.X >= p.Size.Z then p.CFrame.RightVector * p.Size.X else p.CFrame.LookVector * p.Size.Z
				local a = front:PointToObjectSpace(p.Position - long / 2).X
				local b = front:PointToObjectSpace(p.Position + long / 2).X
				if math.abs(front:VectorToObjectSpace(long.Unit).X) > 0.9 then
					local lo, hi = math.min(a, b), math.max(a, b)
					local cut = s.w / 2 + 8
					local depthAt = front:PointToObjectSpace(p.Position).Z
					for _, seg in { { lo, -cut }, { cut, hi } } do
						if seg[2] - seg[1] > 1 then
							local q = p:Clone()
							local len = seg[2] - seg[1]
							q.Size = if p.Size.X >= p.Size.Z then Vector3.new(len, p.Size.Y, p.Size.Z) else Vector3.new(p.Size.X, p.Size.Y, len)
							local mid = front * Vector3.new((seg[1] + seg[2]) / 2, 0, depthAt)
							q.CFrame = p.CFrame.Rotation + Vector3.new(mid.X, p.Position.Y, mid.Z)
							q.Parent = p.Parent
						end
					end
					gone[p] = true
				end
			end
		end
		for inst in gone do inst:Destroy(); removed += 1 end
		-- 2. sea landmarks: platform, and the promenade's sea wall opened along the front
		if s.sea then
			local pl = Instance.new("Model")
			pl.Name = s.id .. "_Platform"
			-- top just under the plaza; it reaches back under the promenade (16 studs) so a bend never leaves a gap
			block(pl, "Ground", Vector3.new(s.w + 16, 1, s.d + 24), front * CFrame.new(0, -0.55, (s.d + 24) / 2 - 16), PAVING)
			block(pl, "Quay", Vector3.new(s.w + 16, 13, s.d + 24), front * CFrame.new(0, -7.55, (s.d + 24) / 2 - 16), STONE)
			pl.Parent = root
			for _, p in slice:GetDescendants() do
				if p:IsA("BasePart") and (p.Name == "Wall" or p.Name == "Cap" or p.Name == "Railing" or p.Name == "SeaWall") then
					local m = p:FindFirstAncestorOfClass("Model")
					if p.Name ~= "SeaWall" and not (m and m.Name == "K02_Promenade") then continue end
					local lp = front:PointToObjectSpace(p.Position)
					if math.abs(lp.X) < s.w / 2 - 4 and lp.Z > -12 and lp.Z < 6 then p:Destroy(); opened += 1 end
				end
			end
		end
		-- 3. fenced landmarks: paving under, walls behind and at the sides
		if s.fence then
			local g = Instance.new("Model")
			g.Name = s.id .. "_Grounds"
			block(g, "Paving", Vector3.new(s.w + 8, 3, s.d + 4), front * CFrame.new(0, -1.52, s.d / 2 + 2), PAVING)
			block(g, "Backdrop", Vector3.new(s.w + 16, 100, 4), front * CFrame.new(0, 50 - PAVE, s.d + 6), BACKDROP)
			for _, sx in { -1, 1 } do -- from behind the neighbouring street row (54 studs deep) to the back wall
				block(g, "Backdrop", Vector3.new(4, 100, s.d + 8 - 54), front * CFrame.new(sx * (s.w / 2 + 6), 50 - PAVE, (s.d + 62) / 2), BACKDROP)
			end
			g.Parent = root
		end
		if s.forecourt then
			block(root, "Forecourt", Vector3.new(s.w, 3, s.forecourt + 1), front * CFrame.new(0, -1.52, -s.forecourt / 2 + 0.5), PAVING)
		end
		-- 4. the landmark itself
		local m = template:Clone()
		m:PivotTo(front)
		m.Parent = root
		placed += 1
		-- 5. its taxi stop: an invisible pad in the lane, the pavement point people walk to (as BuildDistrict's)
		if s.stop then
			local lane = F * CFrame.new(s.stopU :: number, 0.5, s.stopV :: number)
			local folder = if s.frame == "canal" then (Workspace:FindFirstChild("CanalRoad") :: Instance):FindFirstChild("TaxiStops") else stops
			local p = block(folder :: Instance, "TaxiStop", Vector3.new(4, 1, 4), lane, Color3.new(1, 1, 0))
			p.Transparency = 1; p.CanCollide = false; p.CanQuery = false
			p:SetAttribute("PlaceName", s.stop)
			p:SetAttribute("Landmark", true)
			p:SetAttribute("Pavement", (front * CFrame.new(0, 0, -6)).Position)
		end
		task.wait()
	end
	return string.format("%d landmarks placed; %d buildings/walls removed from their footprints; %d promenade wall parts opened",
		placed, removed, opened)
end
