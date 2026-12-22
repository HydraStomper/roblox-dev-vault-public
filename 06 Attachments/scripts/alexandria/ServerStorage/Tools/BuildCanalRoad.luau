--!strict
-- BuildCanalRoad (edit-time tool): the canal road, the long inland road behind every district, from a dark tunnel in the
-- west to one in the east. Approved kits only: street kit (K08 straight, K10 T-junction), building kit (B01-B03),
-- L04 tunnel mouth, CityPaints.
-- Frame: sea road piece 47's (u = inland, v = west), as BuildDistrict's District C; u is the same for every district.
--   Road centre line at u = CANAL_U, from v = WEST_V to v = EAST_V. A K10 T-junction wherever a district's exit street
--   arrives (the attribute CanalExit on each Workspace.District_* folder, set by BuildDistrict).
--   North side (toward the districts): pavement, a row of buildings facing the road, the north wall (open at each exit).
--   South side: pavement, a stone parapet (cars cannot drive into the water), the canal (water 5 studs down between
--   stone copings), a quay walk, a row of buildings facing the canal, the south wall.
--   Ends: the L04 tunnel mouth with a dark floor and an invisible stop wall, the rest of the end closed by wall.
--   Taxi stops in TaxiStops (as in the districts); the folder's attributes WestEnd and EastEnd are the road's centre
--   line ends for TrafficService.
-- Everything goes in Workspace.CanalRoad; a second run replaces it. Run BuildDistrict for every district first.
-- Command bar: print(require(game.ServerStorage.Tools.BuildCanalRoad:Clone())())
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local CANAL_U = 1120 -- must match BuildDistrict
local WEST_V, EAST_V = 2920, -2340 -- road ends (tunnel mouths), a little past the sea road's own tunnels
local HALF = 27.2 -- street centre line to the pavement's back edge
local Y = 0.2 -- the street kit's road surface sits 0.2 studs under its pivot
local OUT = 72 -- building strip
local SLAB_TOP = 0.58
local TEE_ARM = 27.2 -- K10: road from its centre to the end of its arm (59.2 - 32)
local COPING = 2 -- stone edge each side of the water
local WATER_W = 56
local WALK = 14 -- quay walk on the far side
local WATER_TOP = -5
local MAX_TOWERS = 2
local SEED = 20261117
local BACKDROP = Color3.fromRGB(168, 160, 148)
local STONE = Color3.fromRGB(178, 162, 136)
local WATER = Color3.fromRGB(28, 96, 138)
local ASPHALT = Color3.fromRGB(50, 52, 55)
local DARK = Color3.fromRGB(8, 8, 10)
local STOPS = {
	{ v = 1800, name = "Canal Market" },
	{ v = 700, name = "Lantern Quay" },
	{ v = -544, name = "Canal Gardens" },
	{ v = -1408, name = "Boat House Corner" },
}

type BType = { ids: { string }, w: number, d: number, weight: number, tower: boolean? }
local TYPES: { BType } = {
	{ ids = { "B02a_ShopRow2", "B02b_ShopRow3", "B02c_ShopRow4" }, w = 32, d = 48, weight = 4 },
	{ ids = { "B01a_OldFlats4", "B01b_OldFlats6", "B01c_OldFlats7" }, w = 48, d = 53, weight = 5 },
	{ ids = { "B03a_Tower8", "B03b_Tower12" }, w = 56, d = 67, weight = 1, tower = true },
}
local PAIR: { [string]: string } = {
	BalconyRail = "Balcony", WashLine = "Wash", TankStand = "Tank", ShedRoof = "Shed", ShedDoor = "Shed",
	CanopyEdge = "Canopy", CanopyPosts = "Canopy", AwningPosts = "Awning", FlagPoles = "Flags", CourtCap = "CourtWall",
}

local rng = Random.new(SEED)

local function axisOf(v: Vector3): Vector3
	return if math.abs(v.X) > math.abs(v.Z) then Vector3.new(math.sign(v.X), 0, 0) else Vector3.new(0, 0, math.sign(v.Z))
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

-- as BuildDistrict: repaint, a shop name on the sign, some optional parts left out
local function dress(m: Model, paints: any, id: string)
	local pick: { [string]: Color3 } = {}
	for look, list in paints.PAINTS do
		local c = list[rng:NextInteger(1, #list)]
		pick[look] = Color3.fromRGB(c[1], c[2], c[3])
	end
	local tower = id == "B03"
	local wall = if tower then paints.PAINTS.wallB else paints.PAINTS.wallA
	local wc = wall[rng:NextInteger(1, #wall)]
	pick.wallA = Color3.fromRGB(wc[1], wc[2], wc[3]); pick.wallB = pick.wallA
	local drop: { [string]: boolean } = {}
	for _, name in paints.OPTIONAL[id] or {} do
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
			local names = if tower then paints.TOWER_SIGNS else paints.SIGNS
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

return function(): string
	local kit = ServerStorage:FindFirstChild("CityKit")
	assert(kit, "no ServerStorage.CityKit")
	for _, n in { "K08_Street2", "K10_Tee2", "L04_TunnelMouthEast" } do assert(kit:FindFirstChild(n), "CityKit has no " .. n) end
	local paints = require((ServerStorage :: any).Tools.CityPaints:Clone())
	local road = (Workspace :: any).SeaFrontSlice.Road :: Instance
	local p47: CFrame? = nil
	for _, m in road:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Index") == 47 then p47 = m:GetPivot() end
	end
	assert(p47, "no sea road piece 47")
	local D = (p47 :: CFrame) - (p47 :: CFrame).Position + Vector3.new((p47 :: CFrame).X, 0, (p47 :: CFrame).Z)
	local function at(u: number, v: number, y: number?): CFrame return D * CFrame.new(u, y or 0, v) end

	-- the exits, from the districts
	local tees: { number } = {}
	for _, d in Workspace:GetChildren() do
		local e = d.Name:match("^District_") and d:GetAttribute("CanalExit")
		if typeof(e) == "Vector3" then
			local v = D:PointToObjectSpace(e).Z
			assert(v < WEST_V - 100 and v > EAST_V + 100, d.Name .. "'s exit is outside the canal road")
			table.insert(tees, v)
		end
	end
	table.sort(tees, function(a, b) return a > b end) -- west to east
	assert(#tees > 0, "no district has a CanalExit (run BuildDistrict first)")

	local old = Workspace:FindFirstChild("CanalRoad")
	if old then old:Destroy() end
	local root = Instance.new("Folder")
	root.Name = "CanalRoad"
	local f: { [string]: Folder } = {}
	for _, n in { "Streets", "Ground", "Water", "Buildings", "Walls", "Tunnels", "TaxiStops" } do
		local x = Instance.new("Folder"); x.Name = n; x.Parent = root; f[n] = x
	end
	root.Parent = Workspace

	-- long strips along the road (v from v0 down to v1), split so no part is longer than 2000 studs
	local function run(parent: Instance, name: string, u0: number, u1: number, y0: number, y1: number, v0: number, v1: number, color: Color3, collide: boolean?)
		local len = v0 - v1
		local n = math.ceil(len / 2000)
		for k = 0, n - 1 do
			local a, b = v0 - len * k / n, v0 - len * (k + 1) / n
			block(parent, name, Vector3.new(u1 - u0, y1 - y0, a - b), at((u0 + u1) / 2, (a + b) / 2, (y0 + y1) / 2), color, collide)
		end
	end

	-- 1. junctions and the road between them
	local tee = kit:FindFirstChild("K10_Tee2") :: Model
	local turn = turnFor(probeArms(tee), { Vector3.zAxis, -Vector3.zAxis, -Vector3.xAxis }) :: CFrame
	assert(turn, "no turn of K10 fits the canal road")
	for i, v in tees do put(kit, "K10_Tee2", at(CANAL_U, v, Y) * turn, f.Streets).Name = "Junction_" .. i end
	local k08 = kit:FindFirstChild("K08_Street2") :: Model
	local k08Arms = probeArms(k08)
	local col = {
		asphalt = (k08:FindFirstChild("Asphalt") :: BasePart).Color, slab = (k08:FindFirstChild("Slab") :: BasePart).Color,
		kerb = (k08:FindFirstChild("Kerb") :: BasePart).Color,
	}
	local alongTurn = turnFor(k08Arms, { Vector3.zAxis, -Vector3.zAxis }) :: CFrame
	local function stretch(v0: number, v1: number) -- v0 > v1
		local len = v0 - v1
		local n = math.floor(len / 64 + 1e-6)
		for k = 0, n - 1 do
			put(kit, "K08_Street2", at(CANAL_U, v0 - 32 - 64 * k, Y) * alongTurn, f.Streets)
		end
		local rem = len - 64 * n
		if rem > 0.05 then
			local frame = at(CANAL_U, v0 - 64 * n - rem / 2)
			local m = Instance.new("Model"); m.Name = "Filler"
			block(m, "Asphalt", Vector3.new(28, 1, rem), frame * CFrame.new(0, -0.5, 0), col.asphalt)
			for _, s in { -1, 1 } do
				block(m, "Kerb", Vector3.new(1.2, 1.6, rem), frame * CFrame.new(s * 14.6, -0.2, 0), col.kerb)
				block(m, "Slab", Vector3.new(12, 1.6, rem), frame * CFrame.new(s * 21.2, -0.2, 0), col.slab)
			end
			m.Parent = f.Streets
		end
	end
	local marks = { WEST_V }
	for _, v in tees do table.insert(marks, v) end
	table.insert(marks, EAST_V)
	for k = 1, #marks - 1 do
		local a = marks[k] - (if k > 1 then TEE_ARM else 0)
		local b = marks[k + 1] + (if k + 1 < #marks then TEE_ARM else 0)
		stretch(a, b)
	end

	-- 2. the canal side: parapet, copings, water, quay walk
	local edge = CANAL_U + HALF
	run(f.Water, "Parapet", edge + 0.2, edge + 1.8, 0.6, 4.6, WEST_V, EAST_V, STONE)
	run(f.Water, "Coping", edge, edge + COPING, -8, 0.6, WEST_V, EAST_V, STONE)
	run(f.Water, "Water", edge + COPING, edge + COPING + WATER_W, WATER_TOP - 2, WATER_TOP, WEST_V, EAST_V, WATER)
	local far = edge + COPING + WATER_W
	run(f.Water, "Coping", far, far + COPING, -8, 0.6, WEST_V, EAST_V, STONE)
	local walk = far + COPING
	run(f.Ground, "Paving", walk, walk + WALK, SLAB_TOP - 3, SLAB_TOP, WEST_V, EAST_V, col.slab)
	local southFront = walk + WALK -- the far buildings' fronts
	run(f.Ground, "Paving", southFront, southFront + OUT, SLAB_TOP - 3, SLAB_TOP, WEST_V, EAST_V, col.slab)
	run(f.Walls, "Backdrop", southFront + OUT, southFront + OUT + 4, 0, 100, WEST_V + 10, EAST_V - 10, BACKDROP)

	-- 3. the north side: paving under the building strip and the north wall, both open at every exit
	local gap = HALF + OUT
	local northFront = CANAL_U - HALF
	local wallU = northFront - OUT - 2
	for k = 1, #marks - 1 do
		local a = marks[k] - (if k > 1 then HALF else 0)
		local b = marks[k + 1] + (if k + 1 < #marks then HALF else 0)
		run(f.Ground, "Paving", northFront - OUT, northFront, SLAB_TOP - 3, SLAB_TOP, a, b, col.slab)
		local wa = marks[k] - (if k > 1 then gap else -10)
		local wb = marks[k + 1] + (if k + 1 < #marks then gap else -10)
		if wa - wb > 0.5 then run(f.Walls, "Backdrop", wallU - 2, wallU + 2, 0, 100, wa, wb, BACKDROP) end
	end

	-- 4. buildings: north row facing the road (clear of every exit street), south row facing the canal
	local towers, placed = 0, 0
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
	-- a row along v from v0 down to v1, fronts on the line u = front, facing `face` (+1 = +u, -1 = -u)
	local function row(v0: number, v1: number, front: number, face: number)
		local len = v0 - v1
		local list: { BType } = {}
		local used = 0
		while true do
			local t = pickType(OUT - 4, len - used)
			if not t then break end
			table.insert(list, t); used += t.w
			if t.tower then towers += 1 end
		end
		for i = #list, 2, -1 do local j = rng:NextInteger(1, i); list[i], list[j] = list[j], list[i] end
		local spare = if #list > 0 then (len - used) / (#list + 1) else 0
		local x = spare
		for _, t in list do
			local id = t.ids[rng:NextInteger(1, #t.ids)]
			local v = v0 - x - t.w / 2
			-- the template's front faces its -Z; turn it to face the street
			local cf = at(front, v, 0.6) * CFrame.lookAt(Vector3.zero, Vector3.new(face, 0, 0))
			dress(put(kit, id, cf, f.Buildings), paints, id:match("^B0%d") :: string)
			x += t.w + spare
			placed += 1
		end
	end
	for k = 1, #marks - 1 do
		local a = marks[k] - (if k > 1 then HALF + 2 else 2)
		local b = marks[k + 1] + (if k + 1 < #marks then HALF + 2 else 2)
		row(a, b, northFront, 1)
	end
	row(WEST_V - 2, EAST_V + 2, southFront, -1)

	-- 5. tunnels at both ends: L04 mouth, dark floor, invisible stop wall, the rest of the end closed by wall
	local uN, uS = wallU - 2, southFront + OUT + 4
	for _, e in { { v = WEST_V, out = 1 }, { v = EAST_V, out = -1 } } do
		local p = at(CANAL_U, e.v).Position
		local outDir = D:VectorToWorldSpace(Vector3.new(0, 0, e.out))
		local F = CFrame.lookAt(p, p + outDir) -- -Z into the tunnel
		local m = Instance.new("Model")
		m.Name = if e.out > 0 then "TunnelWest" else "TunnelEast"
		block(m, "Floor", Vector3.new(66, 0.8, 40), F * CFrame.new(0, -0.4, -20), ASPHALT)
		local stop = block(m, "Stop", Vector3.new(66, 20, 2), F * CFrame.new(0, 10, -12), DARK)
		stop.Transparency = 1
		put(kit, "L04_TunnelMouthEast", F * CFrame.Angles(0, math.pi, 0), m)
		-- the end wall, set back behind the mouth's headwall: two sides and a lintel over the opening
		local wv = e.v + e.out * 9
		for _, seg in { { uN, CANAL_U - 36 }, { CANAL_U + 36, uS } } do
			block(m, "Backdrop", Vector3.new(seg[2] - seg[1], 108, 2), at((seg[1] + seg[2]) / 2, wv, 46), BACKDROP)
		end
		block(m, "Backdrop", Vector3.new(72, 70, 2), at(CANAL_U, wv, 65), BACKDROP)
		m:SetAttribute("Out", e.out)
		m.Parent = f.Tunnels
	end
	root:SetAttribute("WestEnd", at(CANAL_U, WEST_V).Position)
	root:SetAttribute("EastEnd", at(CANAL_U, EAST_V).Position)

	-- 6. taxi stops on the north kerb lane
	for _, st in STOPS do
		local p = block(f.TaxiStops, "TaxiStop", Vector3.new(4, 1, 4), at(CANAL_U - 7, st.v, 0.5), Color3.new(1, 1, 0), false)
		p.Transparency = 1
		p:SetAttribute("PlaceName", st.name)
		p:SetAttribute("Side", Vector3.new(-1, 0, 0))
		p:SetAttribute("Pavement", at(CANAL_U - 22, st.v, 0.6).Position)
	end
	local parts = 0
	for _, x in root:GetDescendants() do if x:IsA("BasePart") then parts += 1 end end
	return string.format("Canal road: %d junctions, %d buildings (%d towers), %d taxi stops, %d parts, %.0f studs long",
		#tees, placed, towers, #STOPS, parts, WEST_V - EAST_V)
end
