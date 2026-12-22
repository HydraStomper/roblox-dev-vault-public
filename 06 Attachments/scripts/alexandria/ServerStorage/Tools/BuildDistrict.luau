--!strict
-- BuildDistrict (edit-time tool): a district of streets behind the sea road, from the approved street kit (K08-K12),
-- building kit (B01-B07) and ServerStorage.Tools.CityPaints. Each district is one entry in DISTRICTS.
-- Layout, in a district frame D taken from its sea road entry piece: u = local +X (inland), v = local +Z (west).
--   The entry piece becomes a K11 SeaTee (its K01, K07, apartment and backdrop go); an avenue runs inland from it to a
--   grid of junctions (rows x cols; the entry column has v = 0). The junction type follows from the streets that meet
--   there (4: K09 crossroads, 3: K10 T-junction, 2 at a right angle: K12 bend), and its turn is found by probing the
--   template's own shape with rays (road = an arm), so nothing depends on how a piece was modelled.
--   Straight stretches: whole K08 pieces and one plain filler (asphalt, kerb, pavement parts) for the remainder.
--   Blocks and the strips round the outside: paving slabs just under the pavement level, from u = ground inland. Walls
--   (backdrop) on the three outer sides; the sea road's own backdrop closes the fourth, or, when the ground starts
--   further inland (ground > 98, behind a curved stretch of sea road), a fourth wall does, and the entrance avenue runs
--   to it between rows of buildings with walls behind them.
--   Buildings along every street side, fronts on the pavement's back edge, each copy repainted from CityPaints, a shop
--   name on its sign, some optional parts left out; the district's specials (mosque, church) in the blocks; towers kept
--   few (phone).
--   Taxi stops: invisible parts in the folder TaxiStops with the attribute PlaceName (TaxiService uses them).
--   The folder's attribute RingCorners names the outer corner junctions, in order (TrafficService's ring of cars).
-- Everything goes in Workspace.District_<name>; a second run replaces it (the sea road changes are only made once).
-- Command bar: print(require(game.ServerStorage.Tools.BuildDistrict:Clone())("B"))   (no name: "C")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local RoadSpec = require(game:GetService("ReplicatedStorage").Shared.RoadSpec)

local HALF = 27.2 -- street centre line to the pavement's back edge (6.8 m)
local Y = 0.2 -- the street kit's road surface sits 0.2 studs under its pivot
local OUT = 72 -- the building strip outside the outer streets
local SLAB_TOP = 0.58 -- block slabs, just under the pavement top (0.6) so the two never flicker
local BACKDROP = Color3.fromRGB(168, 160, 148)
local MAX_TOWERS = 3
local SEA_ROW = 98 -- the sea road's own row (sidewalk, apartments, backdrop) ends this far inland on a straight piece
local CANAL_U = 1120 -- u of the canal road's centre line (BuildCanalRoad); every entry piece is on the same straight line
local CANAL_ARM = 27.2 -- the canal road's T-junction arm reaches this far toward a district from its centre line

type Stop = { a: string, b: string, side: number, name: string }
type District = {
	entry: number, -- sea road piece that becomes the SeaTee
	rows: { number }, -- u of the junction rows (inland), ascending
	cols: { number }, -- v of the junction columns (+v = west, toward the fort), ascending; one of them is 0
	ground: number, -- u where the district's ground (and the fourth wall, if any) starts
	seed: number,
	specials: { string }, -- ids from SPECIALS, placed on inner avenue sides
	stops: { Stop }, -- taxi stops: edge, which side (1 or -1), a name (invented, English)
	exit: string?, -- back-row junction whose street runs out through the back wall to the canal road
	canalU: number?, -- u of the canal road's centre line seen from this district's entry piece (default CANAL_U)
}
local DISTRICTS: { [string]: District } = {
	-- Raml Centre, entered from piece 22 (the bay's bottom, beside Raml Square; turned 3 degrees) in the empty land between
	-- District B and District C. The tram avenue (column v = 0) runs straight from the sea road to the canal road; two big
	-- blocks hold the stadium (east) and the railway station and big square (PlaceLandmarks). The canal road is 911.7 studs
	-- inland from this piece.
	R = {
		entry = 22, rows = { 240, 700 }, cols = { -828, -300, 0 }, ground = 130, seed = 20261118, exit = "B3", canalU = 911.7,
		specials = {},
		stops = {
			{ a = "A3", b = "B3", side = -1, name = "Main Station" },
			{ a = "A1", b = "A2", side = -1, name = "Stadium Gate" },
			{ a = "A2", b = "A3", side = 1, name = "Raml Corner" },
			{ a = "B2", b = "B3", side = 1, name = "Big Square" },
			{ a = "B1", b = "B2", side = 1, name = "Stadium Road" },
		},
	},
	-- Shatby / Sporting, entered from piece 47 (east of the bay)
	C = {
		entry = 47, rows = { 210, 450, 690 }, cols = { 0, 240, 480 }, ground = SEA_ROW, seed = 20261113, exit = "C1",
		specials = { "B06_Mosque", "B07_Church" },
		stops = {
			{ a = "A1", b = "B1", side = -1, name = "Shatby Avenue" },
			{ a = "A2", b = "A3", side = 1, name = "Kite Shop Corner" },
			{ a = "B1", b = "B2", side = 1, name = "Sporting Market" },
			{ a = "B2", b = "B3", side = -1, name = "Mosque Square" },
			{ a = "B2", b = "C2", side = 1, name = "Library Street" },
			{ a = "C2", b = "C3", side = 1, name = "Tram Depot Road" },
			{ a = "A3", b = "B3", side = 1, name = "West Gate" },
			{ a = "B3", b = "C3", side = -1, name = "Church Lane" },
		},
	},
	-- Downtown / Raml, entered from piece 4 (west of the bay); 4 x 3 junctions run east behind the bay toward Raml
	-- Square. The bay's city row reaches u 327 there, so the ground starts at u 340 and the grid one strip further in.
	B = {
		entry = 4, rows = { 440, 680, 920 }, cols = { -720, -480, -240, 0 }, ground = 340, seed = 20261114, exit = "C4",
		specials = { "B07_Church" },
		stops = {
			{ a = "A4", b = "B4", side = -1, name = "Downtown Avenue" },
			{ a = "A3", b = "A4", side = 1, name = "Old Market Street" },
			{ a = "A1", b = "A2", side = 1, name = "Cotton Exchange" },
			{ a = "A2", b = "B2", side = -1, name = "Juice Corner" },
			{ a = "B1", b = "B2", side = -1, name = "Fish Market" },
			{ a = "B2", b = "B3", side = 1, name = "Clock Lane" },
			{ a = "B1", b = "C1", side = 1, name = "Spice Street" },
			{ a = "B3", b = "C3", side = 1, name = "Book Street" },
			{ a = "C1", b = "C2", side = 1, name = "Fountain Corner" },
			{ a = "C3", b = "C4", side = -1, name = "Bell Tower Lane" },
		},
	},
	-- Sidi Gaber / Smouha, entered from piece 64 (between Stanley Bridge and the east tunnel); 4 x 3 junctions, the
	-- west half behind Stanley Cove. The cove reaches u 240, so the ground starts at u 260.
	D = {
		entry = 64, rows = { 360, 600, 840 }, cols = { -240, 0, 240, 480 }, ground = 260, seed = 20261115, exit = "C2",
		specials = { "B06_Mosque" },
		stops = {
			{ a = "A2", b = "B2", side = 1, name = "Sidi Gaber Avenue" },
			{ a = "A1", b = "A2", side = -1, name = "Station Road" },
			{ a = "A3", b = "A4", side = 1, name = "Bakery Lane" },
			{ a = "A3", b = "B3", side = -1, name = "Toy Shop Corner" },
			{ a = "B1", b = "C1", side = -1, name = "Sports Club Gate" },
			{ a = "B2", b = "B3", side = 1, name = "Smouha Gardens" },
			{ a = "B3", b = "B4", side = -1, name = "Ice Cream Street" },
			{ a = "B4", b = "C4", side = 1, name = "Garden Avenue" },
			{ a = "C1", b = "C2", side = 1, name = "Mall Corner" },
			{ a = "C2", b = "C3", side = -1, name = "Bicycle Street" },
		},
	},
	-- San Stefano / Montaza, entered from piece 74 on the straight sea road east of District D (ExtendSeaFront(18) made
	-- pieces 66-83); 3 x 3 junctions running east from the entrance.
	E = {
		entry = 74, rows = { 210, 450, 690 }, cols = { -480, -240, 0 }, ground = SEA_ROW, seed = 20261116, exit = "C3",
		specials = { "B07_Church" },
		stops = {
			{ a = "A3", b = "B3", side = -1, name = "San Stefano Avenue" },
			{ a = "A1", b = "A2", side = 1, name = "Lemon Tree Lane" },
			{ a = "A2", b = "B2", side = 1, name = "Seashell Street" },
			{ a = "B1", b = "B2", side = -1, name = "Balloon Market" },
			{ a = "B2", b = "B3", side = 1, name = "Montaza Road" },
			{ a = "B1", b = "C1", side = 1, name = "Pigeon Lane" },
			{ a = "C1", b = "C2", side = -1, name = "Puppet Theatre Corner" },
			{ a = "C2", b = "C3", side = 1, name = "Sunset Street" },
		},
	},
}

type Node = { name: string, u: number, v: number, arms: { Vector3 } }
type Edge = { a: string, b: string }

-- building types: template id(s), width (studs along the street), depth, weight
type BType = { ids: { string }, w: number, d: number, weight: number, tower: boolean?, special: boolean? }
local TYPES: { BType } = {
	{ ids = { "B02a_ShopRow2", "B02b_ShopRow3", "B02c_ShopRow4" }, w = 32, d = 48, weight = 4 },
	{ ids = { "B01a_OldFlats4", "B01b_OldFlats6", "B01c_OldFlats7" }, w = 48, d = 53, weight = 5 },
	{ ids = { "B03a_Tower8", "B03b_Tower12" }, w = 56, d = 67, weight = 1, tower = true },
	{ ids = { "B04_GrandHotel" }, w = 96, d = 78, weight = 1 },
}
local SPECIALS: { BType } = {
	{ ids = { "B06_Mosque" }, w = 72, d = 93, weight = 0, special = true },
	{ ids = { "B07_Church" }, w = 64, d = 106, weight = 0, special = true },
}
-- parts that come and go together with an optional part
local PAIR: { [string]: string } = {
	BalconyRail = "Balcony", WashLine = "Wash", TankStand = "Tank", ShedRoof = "Shed", ShedDoor = "Shed",
	CanopyEdge = "Canopy", CanopyPosts = "Canopy", AwningPosts = "Awning", FlagPoles = "Flags", CourtCap = "CourtWall",
}

local rng = Random.new(0) -- seeded per district

local function axisOf(v: Vector3): Vector3
	return if math.abs(v.X) > math.abs(v.Z) then Vector3.new(math.sign(v.X), 0, 0) else Vector3.new(0, 0, math.sign(v.Z))
end

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, collide: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = collide ~= false; p.CanQuery = collide ~= false; p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- which of +X, -X, +Z, -Z a street template has a road arm on (probed with rays on a far-away copy)
local function probeArms(template: Model): { Vector3 }
	local copy = template:Clone()
	copy:PivotTo(CFrame.new(20000, 500, 20000))
	copy.Parent = Workspace
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { copy }
	local arms = {}
	for _, d in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		local hit = Workspace:Raycast(Vector3.new(20000, 520, 20000) + d * 25, Vector3.new(0, -40, 0), params)
		if hit and hit.Instance.Name == "Asphalt" and math.abs(hit.Position.Y - 500 + Y) < 0.3 then table.insert(arms, d) end
	end
	copy:Destroy()
	return arms
end

-- the turn (0, 90, 180, 270) that maps a template's arms onto the wanted arms, or nil
local function turnFor(have: { Vector3 }, want: { Vector3 }): CFrame?
	if #have ~= #want then return nil end
	for k = 0, 3 do
		local r = CFrame.Angles(0, k * math.pi / 2, 0)
		local ok = true
		for _, a in have do
			local w = axisOf(r:VectorToWorldSpace(a))
			local found = false
			for _, b in want do if (b - w).Magnitude < 0.01 then found = true end end
			if not found then ok = false break end
		end
		if ok then return r end
	end
	return nil
end

local function put(kit: Instance, name: string, cf: CFrame, parent: Instance): Model
	local m = (kit:FindFirstChild(name) :: Model):Clone()
	m:PivotTo(cf)
	m.Parent = parent
	return m
end

-- a building copy: repaint its recolourable looks, write a shop name, leave out some optional parts
local function dress(m: Model, paints: any, id: string)
	local pick: { [string]: Color3 } = {}
	for look, list in paints.PAINTS do
		local c = list[rng:NextInteger(1, #list)]
		pick[look] = Color3.fromRGB(c[1], c[2], c[3])
	end
	local tower = id:sub(1, 3) == "B03"
	local wall = if tower then paints.PAINTS.wallB else paints.PAINTS.wallA
	local wc = wall[rng:NextInteger(1, #wall)]
	pick.wallA = Color3.fromRGB(wc[1], wc[2], wc[3]); pick.wallB = pick.wallA
	-- optional groups: each kept with 60 %
	local drop: { [string]: boolean } = {}
	for _, name in paints.OPTIONAL[id:sub(1, 3)] or {} do
		local root = PAIR[name] or name
		if drop[root] == nil then drop[root] = rng:NextNumber() > 0.6 end
	end
	for _, p in m:GetChildren() do
		if not p:IsA("BasePart") then continue end
		local root = PAIR[p.Name] or p.Name
		if drop[root] then p:Destroy() continue end
		local look = p:GetAttribute("Look")
		if typeof(look) == "string" and pick[look] then p.Color = pick[look] end
		if p.Name == "Sign" or p.Name == "Sign2" then
			local names = if id == "B04" then paints.HOTEL_SIGNS elseif tower then paints.TOWER_SIGNS else paints.SIGNS
			local gui = Instance.new("SurfaceGui")
			gui.Face = if p.Name == "Sign2" then Enum.NormalId.Left else Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud = 40
			gui.LightInfluence = 0.3; gui.MaxDistance = 300
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(0.92, 0.78); t.Position = UDim2.fromScale(0.5, 0.5); t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.new(1, 1, 1)
			t.Text = names[rng:NextInteger(1, #names)]
			t.Parent = gui
			gui.Parent = p
		end
	end
end

return function(which: string?): string
	local name = which or "C"
	local cfg = DISTRICTS[name]
	local canalU: number = if cfg and cfg.canalU then cfg.canalU else CANAL_U
	assert(cfg, "no district " .. name)
	rng = Random.new(cfg.seed)
	local ROWS, COLS, STOPS = cfg.rows, cfg.cols, cfg.stops
	-- the grid: rows A, B, C.., columns 1, 2, 3..; streets between neighbours
	local NODES: { [string]: Node } = {}
	local entryName = ""
	for i, u in ROWS do
		for j, v in COLS do
			local n = string.char(64 + i) .. j
			NODES[n] = { name = n, u = u, v = v, arms = {} }
			if i == 1 and v == 0 then entryName = n end
		end
	end
	assert(entryName ~= "", "no column at v = 0 for the entrance")
	local EDGES: { Edge } = {}
	for i = 1, #ROWS do
		for j = 1, #COLS - 1 do
			table.insert(EDGES, { a = string.char(64 + i) .. j, b = string.char(64 + i) .. (j + 1) }) -- along v
		end
	end
	for j = 1, #COLS do
		for i = 1, #ROWS - 1 do
			table.insert(EDGES, { a = string.char(64 + i) .. j, b = string.char(65 + i) .. j }) -- along u
		end
	end
	local lastRow = string.char(64 + #ROWS)
	local corners = { "A1", "A" .. #COLS, lastRow .. #COLS, lastRow .. "1" }
	local kit = ServerStorage:FindFirstChild("CityKit")
	assert(kit, "no ServerStorage.CityKit")
	local paints = require((ServerStorage :: any).Tools.CityPaints:Clone())
	local slice = Workspace:FindFirstChild("SeaFrontSlice")
	assert(slice, "no SeaFrontSlice")
	local road = slice:FindFirstChild("Road") :: Instance
	local entry: Model? = nil
	for _, m in road:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Index") == cfg.entry then entry = m end
	end
	assert(entry, "no sea road piece " .. cfg.entry)
	local pcf = (entry :: Model):GetPivot()
	local D = pcf - pcf.Position + Vector3.new(pcf.X, 0, pcf.Z)
	local function at(u: number, v: number, y: number?): CFrame return D * CFrame.new(u, y or 0, v) end

	-- 1. the sea road piece becomes a SeaTee (once)
	if (entry :: Model).Name ~= "K11_SeaTee" then
		local near = function(folder: Instance, pos: Vector3)
			for _, c in folder:GetChildren() do
				local p = if c:IsA("Model") then c:GetPivot().Position elseif c:IsA("BasePart") then c.Position else nil
				if p and (Vector3.new(p.X, 0, p.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude < 2 then return c end
			end
			return nil
		end
		for _, spec in { { slice:FindFirstChild("City"), at(RoadSpec.SIDEWALK_PIVOT, 0) }, { slice:FindFirstChild("City"), at(68.4, 0) }, { slice:FindFirstChild("Edge"), at(96, 0) } } do
			local c = near(spec[1] :: Instance, (spec[2] :: CFrame).Position)
			if c then c:Destroy() end
		end
		-- SeaFrontBuildings' copies in this slot, and bend fillers in the avenue's mouth
		for _, d in slice:GetDescendants() do
			if (d:IsA("Model") and d:GetAttribute("SeaFront")) or (d:IsA("BasePart") and d.Name == "Facade") then
				local p = D:PointToObjectSpace(if d:IsA("Model") then d:GetPivot().Position else (d :: BasePart).Position)
				if p.X > 30 and p.X < 140 and math.abs(p.Z) < 34 then d:Destroy() end
			end
		end
		(entry :: Model):Destroy()
		local tee = put(kit, "K11_SeaTee", D * CFrame.new(0, Y, 0), road)
		tee:SetAttribute("Index", cfg.entry)
	end

	-- 2. the district folder (rebuilt on every run)
	local old = Workspace:FindFirstChild("District_" .. name)
	if old then old:Destroy() end
	local root = Instance.new("Folder")
	root.Name = "District_" .. name
	root:SetAttribute("RingCorners", table.concat(corners, ","))
	local f: { [string]: Folder } = {}
	for _, n in { "Streets", "Ground", "Buildings", "Walls", "TaxiStops" } do
		local x = Instance.new("Folder"); x.Name = n; x.Parent = root; f[n] = x
	end
	root.Parent = Workspace

	-- 3. junctions: arms from the edges (plus the entrance), type from the arms, turn from the probe
	local function dirTo(a: Node, b: Node): Vector3 return axisOf(Vector3.new(b.u - a.u, 0, b.v - a.v)) end
	for _, e in EDGES do
		local a, b = NODES[e.a], NODES[e.b]
		table.insert(a.arms, dirTo(a, b)); table.insert(b.arms, dirTo(b, a))
	end
	table.insert(NODES[entryName].arms, -Vector3.xAxis) -- the entrance avenue from the sea road
	local ex: Node? = if cfg.exit then NODES[cfg.exit] else nil
	if ex then table.insert(ex.arms, Vector3.xAxis) end -- the exit street to the canal road
	local exV: number = if ex then ex.v else math.huge
	local templates = {
		[4] = { name = "K09_Cross2", arm = 59.2 }, [3] = { name = "K10_Tee2", arm = 59.2 }, [2] = { name = "K12_Corner2", arm = 70 },
	}
	local probed: { [string]: { Vector3 } } = {}
	local armEnd: { [string]: number } = {}
	for _, n in NODES do
		local t = templates[#n.arms]
		assert(t, n.name .. " has " .. #n.arms .. " streets")
		probed[t.name] = probed[t.name] or probeArms(kit:FindFirstChild(t.name) :: Model)
		local turn = turnFor(probed[t.name], n.arms)
		assert(turn, "no turn of " .. t.name .. " fits " .. n.name)
		put(kit, t.name, at(n.u, n.v, Y) * turn, f.Streets).Name = "Junction_" .. n.name
		armEnd[n.name] = t.arm - 32
	end

	-- 4. straight stretches: K08 pieces plus one filler
	local k08 = kit:FindFirstChild("K08_Street2") :: Model
	local k08Arms = probeArms(k08)
	local col = {
		asphalt = (k08:FindFirstChild("Asphalt") :: BasePart).Color, slab = (k08:FindFirstChild("Slab") :: BasePart).Color,
		kerb = (k08:FindFirstChild("Kerb") :: BasePart).Color,
	}
	local function stretch(u0: number, v0: number, u1: number, v1: number)
		local d = Vector3.new(u1 - u0, 0, v1 - v0)
		local len = d.Magnitude
		d = d.Unit
		local turn = turnFor(k08Arms, { d, -d }) :: CFrame
		local n = math.floor(len / 64 + 1e-6)
		for k = 0, n - 1 do
			local c = Vector3.new(u0, 0, v0) + d * (32 + 64 * k)
			put(kit, "K08_Street2", at(c.X, c.Z, Y) * turn, f.Streets)
		end
		local rem = len - 64 * n
		if rem > 0.05 then
			local c = Vector3.new(u0, 0, v0) + d * (64 * n + rem / 2)
			local frame = at(c.X, c.Z) * CFrame.lookAt(Vector3.zero, D:VectorToObjectSpace(D:VectorToWorldSpace(d)))
			local m = Instance.new("Model"); m.Name = "Filler"
			block(m, "Asphalt", Vector3.new(28, 1, rem), frame * CFrame.new(0, -0.5, 0), col.asphalt)
			for _, s in { -1, 1 } do
				block(m, "Kerb", Vector3.new(1.2, 1.6, rem), frame * CFrame.new(s * 14.6, -0.2, 0), col.kerb)
				block(m, "Slab", Vector3.new(12, 1.6, rem), frame * CFrame.new(s * 21.2, -0.2, 0), col.slab)
			end
			m.Parent = f.Streets
		end
	end
	for _, e in EDGES do
		local a, b = NODES[e.a], NODES[e.b]
		local d = Vector3.new(b.u - a.u, 0, b.v - a.v).Unit
		local s = Vector3.new(a.u, 0, a.v) + d * armEnd[a.name]
		local t = Vector3.new(b.u, 0, b.v) - d * armEnd[b.name]
		stretch(s.X, s.Z, t.X, t.Z)
	end
	stretch(48.4, 0, NODES[entryName].u - armEnd[entryName], 0) -- the entrance avenue from the SeaTee's mouth
	if ex then stretch(ex.u + armEnd[ex.name], ex.v, canalU - CANAL_ARM, ex.v) end -- the exit street to the canal road

	-- 5. ground: paving slabs everywhere that is not street, inside the district's outline
	local umin, umax = cfg.ground, ROWS[#ROWS] + HALF + OUT
	local vmin, vmax = COLS[1] - HALF - OUT, COLS[#COLS] + HALF + OUT
	local us, vs = { umin }, { vmin }
	for _, u in ROWS do table.insert(us, u - HALF); table.insert(us, u + HALF) end
	for _, v in COLS do table.insert(vs, v - HALF); table.insert(vs, v + HALF) end
	table.insert(us, umax); table.insert(vs, vmax)
	local function inBand(x0: number, x1: number, list: { number }): boolean
		for _, c in list do if x0 >= c - HALF - 0.01 and x1 <= c + HALF + 0.01 then return true end end
		return false
	end
	for i = 1, #us - 1 do
		for j = 1, #vs - 1 do
			local u0, u1, v0, v1 = us[i], us[i + 1], vs[j], vs[j + 1]
			local uBand, vBand = inBand(u0, u1, ROWS), inBand(v0, v1, COLS)
			local insideU = u0 >= ROWS[1] - HALF - 0.01 and u1 <= ROWS[#ROWS] + HALF + 0.01
			local insideV = v0 >= COLS[1] - HALF - 0.01 and v1 <= COLS[#COLS] + HALF + 0.01
			local street = (uBand and insideV) or (vBand and insideU) or (vBand and v0 >= -HALF - 0.01 and v1 <= HALF + 0.01 and u1 <= ROWS[1] - HALF + 0.01)
				or (vBand and v0 >= exV - HALF - 0.01 and v1 <= exV + HALF + 0.01 and u0 >= ROWS[#ROWS] + HALF - 0.01)
			if not street then
				local c = at((u0 + u1) / 2, (v0 + v1) / 2, SLAB_TOP - 1.5)
				block(f.Ground, "Paving", Vector3.new(u1 - u0, 3, v1 - v0), c, col.slab)
			end
		end
	end

	-- 6. walls on the three outer sides (the sea road's backdrop closes the north)
	block(f.Walls, "Backdrop", Vector3.new(umax - umin + 4, 100, 4), at((umin + umax) / 2, vmin - 2, 50), BACKDROP)
	block(f.Walls, "Backdrop", Vector3.new(umax - umin + 4, 100, 4), at((umin + umax) / 2, vmax + 2, 50), BACKDROP)
	if ex then
		-- the back wall opens for the exit street; walls along its corridor run on to the canal road's north wall
		local gap = HALF + OUT
		for _, seg in { { vmin, ex.v - gap }, { ex.v + gap, vmax } } do
			if seg[2] - seg[1] > 0.5 then
				block(f.Walls, "Backdrop", Vector3.new(4, 100, seg[2] - seg[1] + 4), at(umax + 2, (seg[1] + seg[2]) / 2, 50), BACKDROP)
			end
		end
		local north = canalU - HALF - OUT -- where the canal road's north building strip starts
		if north - umax > 4 then
			for _, sv in { -1, 1 } do
				block(f.Ground, "Paving", Vector3.new(north - umax, 3, OUT), at((umax + north) / 2, ex.v + sv * (HALF + OUT / 2), SLAB_TOP - 1.5), col.slab)
				block(f.Walls, "Backdrop", Vector3.new(north - umax + 4, 100, 4), at((umax + north) / 2, ex.v + sv * (gap + 2), 50), BACKDROP)
			end
		end
	else
		block(f.Walls, "Backdrop", Vector3.new(4, 100, vmax - vmin + 8), at(umax + 2, (vmin + vmax) / 2, 50), BACKDROP)
	end
	if cfg.ground > SEA_ROW + 1 then
		-- the fourth wall, open where the entrance avenue comes in, and the avenue's corridor from the sea road row:
		-- paving under its two building rows and walls behind them
		local gap = HALF + OUT
		for _, seg in { { vmin, -gap }, { gap, vmax } } do
			if seg[2] - seg[1] > 0.5 then
				block(f.Walls, "Backdrop", Vector3.new(4, 100, seg[2] - seg[1] + 4), at(umin - 2, (seg[1] + seg[2]) / 2, 50), BACKDROP)
			end
		end
		for _, sv in { -1, 1 } do
			block(f.Ground, "Paving", Vector3.new(umin - SEA_ROW, 3, OUT), at((SEA_ROW + umin) / 2, sv * (HALF + OUT / 2), SLAB_TOP - 1.5), col.slab)
			block(f.Walls, "Backdrop", Vector3.new(umin - SEA_ROW + 4, 100, 4), at((SEA_ROW + umin) / 2, sv * (gap + 2), 50), BACKDROP)
		end
	end

	-- 7. buildings along every street side. A side runs from a to b; `room` is the depth there is behind it.
	local towers, specialsLeft = 0, {} :: { BType }
	for _, id in cfg.specials do
		for _, t in SPECIALS do if t.ids[1] == id then table.insert(specialsLeft, t) end end
	end
	local placed = 0
	local function pickType(room: number, left: number): BType?
		local total = 0
		local ok = {}
		for _, t in TYPES do
			if t.w <= left and t.d <= room and not (t.tower and towers >= MAX_TOWERS) then
				table.insert(ok, t); total += t.weight
			end
		end
		if total == 0 then return nil end
		local r = rng:NextNumber() * total
		for _, t in ok do
			r -= t.weight
			if r <= 0 then return t end
		end
		return ok[#ok]
	end
	local function side(p0: Vector3, p1: Vector3, n: Vector3, room: number, allowSpecial: boolean)
		local d = (p1 - p0)
		local len = d.Magnitude
		d = d.Unit
		local row: { BType } = {}
		local used = 0
		if allowSpecial and #specialsLeft > 0 and len >= 120 then
			local s = table.remove(specialsLeft, 1) :: BType
			if s.d <= room then
				-- a deep special (mosque, church) stands in the middle of the stretch, clear of the cross streets'
				-- buildings at both ends; ordinary buildings fill the two pieces either side
				local c = p0 + d * (len / 2) + n * HALF
				local id = s.ids[1]
				dress(put(kit, id, at(c.X, c.Z, 0.6) * CFrame.lookAt(Vector3.zero, -n), f.Buildings), paints, id:match("^B0%d") :: string)
				placed += 1
				local a = (len - s.w) / 2 - 2
				side(p0, p0 + d * a, n, room, false)
				side(p1 - d * a, p1, n, room, false)
				return
			end
		end
		while true do
			local t = pickType(room, len - used)
			if not t then break end
			table.insert(row, t); used += t.w
			if t.tower then towers += 1 end
		end
		-- shuffle, then spread the spare length as small gaps between buildings
		for i = #row, 2, -1 do local j = rng:NextInteger(1, i); row[i], row[j] = row[j], row[i] end
		local gap = if #row > 0 then (len - used) / (#row + 1) else 0
		local x = gap
		for _, t in row do
			local id = t.ids[rng:NextInteger(1, #t.ids)]
			local c = p0 + d * (x + t.w / 2) + n * HALF
			-- the template's front faces its -Z: turn it so the front looks at the street (-n)
			local cf = at(c.X, c.Z, 0.6) * CFrame.lookAt(Vector3.zero, -n)
			local m = put(kit, id, cf, f.Buildings)
			dress(m, paints, id:match("^B0%d") :: string)
			x += t.w + gap
			placed += 1
		end
	end
	local outerU = { [ROWS[1]] = ROWS[1] - HALF - cfg.ground - 4, [ROWS[#ROWS]] = OUT - 4 } -- room on the outside of the first and last rows
	for _, e in EDGES do
		local a, b = NODES[e.a], NODES[e.b]
		local along = Vector3.new(b.u - a.u, 0, b.v - a.v).Unit
		local alongU = math.abs(along.X) > 0.5
		for _, s in { -1, 1 } do
			local n = if alongU then Vector3.new(0, 0, s) else Vector3.new(s, 0, 0)
			-- avenues (along u) run the whole stretch; a cross street keeps clear of an avenue's buildings only at an end
			-- where an avenue leaves the junction on this side
			local function clearAt(node: Node): number
				if alongU then return HALF + 2 end
				for _, arm in node.arms do if (arm - n).Magnitude < 0.01 then return HALF + 70 end end
				return HALF + 2
			end
			local p0 = Vector3.new(a.u, 0, a.v) + along * clearAt(a)
			local p1 = Vector3.new(b.u, 0, b.v) - along * clearAt(b)
			local room: number
			local inner: boolean
			if alongU then
				local v = a.v
				local outside = (s < 0 and v == COLS[1]) or (s > 0 and v == COLS[#COLS])
				room = if outside then OUT - 4 else (COLS[2] - COLS[1]) - 2 * HALF - 70
				inner = not outside
			else
				local u = a.u
				local outside = (s < 0 and u == ROWS[1]) or (s > 0 and u == ROWS[#ROWS])
				room = if outside then outerU[u] else 64
				inner = false
			end
			side(p0, p1, n, room, inner)
		end
	end
	-- the entrance avenue between the sea road row and the first junction row
	for _, s in { -1, 1 } do
		side(Vector3.new(100, 0, 0), Vector3.new(ROWS[1] - HALF - 2, 0, 0), Vector3.new(0, 0, s), OUT - 4, false)
	end
	-- the exit street, from the back row out to the canal road's north strip: buildings both sides
	if ex then
		for _, s in { -1, 1 } do
			side(Vector3.new(ROWS[#ROWS] + HALF + 2, 0, ex.v), Vector3.new(canalU - HALF - OUT - 2, 0, ex.v), Vector3.new(0, 0, s), OUT - 4, false)
		end
		root:SetAttribute("CanalExit", at(canalU, ex.v).Position)
	end
	-- the flat side of a T-junction on the outside: one old block of flats faces the junction, so the border wall never
	-- shows through the gap between the two rows of buildings
	local names: { string } = {}
	for n in NODES do table.insert(names, n) end
	table.sort(names)
	local flats = TYPES[2]
	for _, nn in names do
		local node = NODES[nn]
		if #node.arms ~= 3 then continue end
		for _, n in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
			local has = false
			for _, arm in node.arms do if (arm - n).Magnitude < 0.01 then has = true end end
			if has then continue end
			local c = Vector3.new(node.u, 0, node.v) + n * HALF
			local id = flats.ids[rng:NextInteger(1, #flats.ids)]
			dress(put(kit, id, at(c.X, c.Z, 0.6) * CFrame.lookAt(Vector3.zero, -n), f.Buildings), paints, "B01")
			placed += 1
		end
	end

	-- 8. taxi stops at the kerb (the kerb lane), facing along the street
	for _, st in STOPS do
		local a, b = NODES[st.a], NODES[st.b]
		local mid = Vector3.new((a.u + b.u) / 2, 0, (a.v + b.v) / 2)
		local along = Vector3.new(b.u - a.u, 0, b.v - a.v).Unit
		local n = Vector3.new(-along.Z, 0, along.X) * st.side
		local c = mid + n * 7 -- the middle of the lane on that side
		local p = block(f.TaxiStops, "TaxiStop", Vector3.new(4, 1, 4), at(c.X, c.Z, 0.5) * CFrame.lookAt(Vector3.zero, along), Color3.new(1, 1, 0), nil, false)
		p.Transparency = 1
		p:SetAttribute("PlaceName", st.name)
		p:SetAttribute("Side", n) -- the pavement is this way (district frame)
		p:SetAttribute("Pavement", (at(mid.X + n.X * 22, mid.Z + n.Z * 22, 0.6)).Position)
	end
	local junctions = 0
	for _ in NODES do junctions += 1 end
	return string.format("District %s: %d junctions, %d buildings (%d towers), %d taxi stops", name, junctions, placed, towers, #STOPS)
end
