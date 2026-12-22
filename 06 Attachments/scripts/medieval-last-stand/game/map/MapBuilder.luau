--!strict
-- RETIRED 2026-11-18: the game map is now the Map V1 arena (Workspace.Map, attribute Source). This builder would
-- delete it, so Build() refuses while that map is there. The old grey-box map is kept as ServerStorage.MapGreybox.
-- MapBuilder (EDIT TIME ONLY): builds the grey-box arena "Workspace.Map" from plain parts.
-- Run from the command bar:  require(game.ServerStorage.MapSource.MapBuilder).Build()
-- It deletes and rebuilds Workspace.Map only. Final models replace these blocks one area at a time later.
--
-- Layout (north is -Z): a 440 x 440 arena split by two roads into four quadrants around a round plaza.
--   NW Forest (trees, watchtower)      NE Farm (windmill, barn, wheat, hay)
--   SW Mushroom Grove (pond, cliff)    SE Village (cottages, well, stalls)
--   Centre plaza: loot tables and the supply-drop pad. 24 spawn pads on a ring near the edge.
--   Lobby deck: a platform high above the south wall that looks down on the whole arena.
-- Game code reads the Map's attributes (Origin, Half, CenterRadius) and the tags SpawnPad, LobbySpawn,
-- LootSpawn and SupplyDrop, so the layout can change without touching code.
local CollectionService = game:GetService("CollectionService")

local MapBuilder = {}

MapBuilder.ORIGIN = Vector3.new(4000, 0, 0)
MapBuilder.HALF = 220
MapBuilder.CENTER_RADIUS = 56
MapBuilder.ROAD_WIDTH = 16
MapBuilder.SPAWN_RADIUS = 196
MapBuilder.DECK_HEIGHT = 170

local HALF, CENTER_R, ROAD, SPAWN_R = MapBuilder.HALF, MapBuilder.CENTER_RADIUS, MapBuilder.ROAD_WIDTH, MapBuilder.SPAWN_RADIUS
local rgb = Color3.fromRGB
local COLOR = {
	-- ground colours are kept dark: the place's lighting is very bright and washes pale floors out to white
	grassNE = rgb(128, 158, 56), grassNW = rgb(44, 104, 56), grassSE = rgb(80, 140, 60), grassSW = rgb(48, 128, 100),
	road = rgb(168, 150, 112), plaza = rgb(140, 140, 150), stone = rgb(150, 152, 160), rock = rgb(120, 124, 132),
	wall = rgb(238, 224, 196), roof = rgb(196, 72, 60), wood = rgb(140, 96, 60), woodDark = rgb(104, 70, 44),
	leaf = rgb(70, 170, 80), leafDark = rgb(50, 140, 70), wheat = rgb(236, 200, 90), hay = rgb(230, 190, 80),
	water = rgb(80, 170, 235), cap = rgb(220, 70, 70), capAlt = rgb(245, 150, 60), stem = rgb(240, 232, 214),
	gold = rgb(255, 205, 80), pad = rgb(120, 200, 255), deck = rgb(150, 104, 66), glass = rgb(190, 230, 255),
	balloon = rgb(240, 90, 110), cliff = rgb(132, 126, 120), sail = rgb(245, 240, 230),
}

local root = CFrame.new(MapBuilder.ORIGIN)
local rng = Random.new(7)
local taken: { { x: number, z: number, r: number } } = {}

local function setup(p: BasePart, name: string, size: Vector3, cf: CFrame, color: Color3, collide: boolean?)
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = root * cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if collide == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
end

local function make(folder: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, collide: boolean?): Part
	local p = Instance.new("Part")
	setup(p, name, size, cf, color, collide)
	p.Parent = folder
	return p
end

-- box standing on height y
local function box(folder: Instance, name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, yaw: number?, collide: boolean?): Part
	return make(folder, name, Vector3.new(sx, sy, sz), CFrame.new(x, y + sy / 2, z) * CFrame.Angles(0, math.rad(yaw or 0), 0), color, collide)
end

-- upright cylinder standing on height y
local function cyl(folder: Instance, name: string, x: number, y: number, z: number, radius: number, height: number, color: Color3, collide: boolean?): Part
	local p = make(folder, name, Vector3.new(height, radius * 2, radius * 2), CFrame.new(x, y + height / 2, z) * CFrame.Angles(0, 0, math.rad(90)), color, collide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- round blob (visual only, no collision): tree tops, mushroom caps, balloons
local function blob(folder: Instance, name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3): Part
	local p = make(folder, name, Vector3.new(sx, sy, sz), CFrame.new(x, y, z), color, false)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function claim(x: number, z: number, r: number)
	table.insert(taken, { x = x, z = z, r = r })
end

local function free(x: number, z: number, r: number): boolean
	if math.abs(x) < ROAD / 2 + r + 2 or math.abs(z) < ROAD / 2 + r + 2 then return false end
	local d = math.sqrt(x * x + z * z)
	if d < CENTER_R + r + 6 then return false end
	if math.abs(x) > HALF - r - 4 or math.abs(z) > HALF - r - 4 then return false end
	if math.abs(d - SPAWN_R) < r + 7 then return false end -- keep the spawn ring clear
	for _, t in taken do
		if (t.x - x) ^ 2 + (t.z - z) ^ 2 < (t.r + r + 3) ^ 2 then return false end
	end
	return true
end

-- place `count` things of footprint radius r at free spots inside the quadrant (sx, sz are +1 or -1)
local function scatter(sx: number, sz: number, count: number, r: number, fn: (x: number, z: number) -> ())
	local placed, tries = 0, 0
	while placed < count and tries < count * 60 do
		tries += 1
		local x = sx * rng:NextNumber(14, HALF - 10)
		local z = sz * rng:NextNumber(14, HALF - 10)
		if free(x, z, r) then
			claim(x, z, r)
			fn(x, z)
			placed += 1
		end
	end
end

------------------------------------------------------------------------------------------------
-- Pieces
------------------------------------------------------------------------------------------------
local function house(folder: Instance, x: number, z: number, w: number, d: number, yaw: number, h: number)
	claim(x, z, math.max(w, d) * 0.62)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
	make(folder, "HouseBody", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), COLOR.wall)
	make(folder, "Door", Vector3.new(4, 7, 0.4), base * CFrame.new(0, 3.5, -d / 2 - 0.2), COLOR.woodDark, false)
	local rh = math.max(6, d * 0.4)
	for side = -1, 1, 2 do
		local wedge = Instance.new("WedgePart")
		setup(wedge, "Roof", Vector3.new(w + 2, rh, d / 2 + 1),
			base * CFrame.new(0, h + rh / 2, side * (d / 4 + 0.5)) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0), COLOR.roof)
		wedge.Parent = folder
	end
end

local function tree(folder: Instance, x: number, z: number, s: number)
	cyl(folder, "Trunk", x, 0, z, 1.2 * s, 9 * s, COLOR.wood)
	blob(folder, "Leaves", x, 13 * s, z, 12 * s, 10 * s, 12 * s, if rng:NextNumber() < 0.5 then COLOR.leaf else COLOR.leafDark)
end

local function rock(folder: Instance, x: number, z: number, s: number)
	box(folder, "Rock", x, 0, z, s, s * 0.75, s * 0.85, COLOR.rock, rng:NextNumber(0, 180))
end

local function hay(folder: Instance, x: number, z: number)
	local p = make(folder, "Hay", Vector3.new(5, 6, 6), CFrame.new(x, 3, z) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 180)), 0), COLOR.hay)
	p.Shape = Enum.PartType.Cylinder
end

local function lowWall(folder: Instance, x: number, z: number, length: number, yaw: number, height: number)
	box(folder, "Wall", x, 0, z, length, height, 2, COLOR.stone, yaw)
end

local function stall(folder: Instance, x: number, z: number, yaw: number)
	claim(x, z, 6)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
	make(folder, "StallCounter", Vector3.new(8, 3, 3), base * CFrame.new(0, 1.5, 0), COLOR.wood)
	for side = -1, 1, 2 do
		make(folder, "StallPost", Vector3.new(0.8, 8, 0.8), base * CFrame.new(side * 4.4, 4, 1.4), COLOR.woodDark)
	end
	make(folder, "StallRoof", Vector3.new(10, 0.6, 6), base * CFrame.new(0, 8.3, 0), COLOR.capAlt, false)
end

local function mushroom(folder: Instance, x: number, z: number, s: number)
	cyl(folder, "Stem", x, 0, z, 2 * s, 8 * s, COLOR.stem)
	blob(folder, "Cap", x, 9 * s, z, 16 * s, 7 * s, 16 * s, if rng:NextNumber() < 0.7 then COLOR.cap else COLOR.capAlt)
end

local function windmill(folder: Instance, x: number, z: number)
	claim(x, z, 13)
	cyl(folder, "MillTower", x, 0, z, 7, 30, COLOR.wall)
	blob(folder, "MillCap", x, 33, z, 17, 11, 17, COLOR.roof)
	for _, angle in { 45, -45 } do
		make(folder, "MillBlade", Vector3.new(3, 40, 0.8), CFrame.new(x, 26, z + 7.8) * CFrame.Angles(0, 0, math.rad(angle)), COLOR.sail, false)
	end
end

local function watchtower(folder: Instance, x: number, z: number)
	claim(x, z, 10)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			box(folder, "TowerPost", x + sx * 5, 0, z + sz * 5, 1.2, 23, 1.2, COLOR.woodDark)
		end
	end
	box(folder, "TowerFloor", x, 15, z, 12, 1, 12, COLOR.wood)
	box(folder, "TowerRoof", x, 23, z, 14, 1, 14, COLOR.roof)
	box(folder, "TowerRail", x, 16, z - 5.7, 12, 3, 0.6, COLOR.woodDark)
	box(folder, "TowerRail", x - 5.7, 16, z, 0.6, 3, 12, COLOR.woodDark)
	box(folder, "TowerRail", x + 5.7, 16, z, 0.6, 3, 12, COLOR.woodDark)
	local ladder = Instance.new("TrussPart")
	setup(ladder, "TowerLadder", Vector3.new(2, 16, 2), CFrame.new(x, 8, z + 7), COLOR.wood)
	ladder.Parent = folder
end

local function well(folder: Instance, x: number, z: number)
	claim(x, z, 6)
	cyl(folder, "Well", x, 0, z, 4, 3, COLOR.stone)
	box(folder, "WellPost", x - 3.4, 0, z, 0.8, 7, 0.8, COLOR.woodDark)
	box(folder, "WellPost", x + 3.4, 0, z, 0.8, 7, 0.8, COLOR.woodDark)
	box(folder, "WellRoof", x, 7, z, 9, 0.8, 5, COLOR.roof, 0, false)
end

local function balloon(folder: Instance, x: number, y: number, z: number, color: Color3)
	blob(folder, "Balloon", x, y, z, 26, 30, 26, color)
	box(folder, "Basket", x, y - 22, z, 6, 5, 6, COLOR.wood, 0, false)
end

local function tag(inst: Instance, name: string)
	CollectionService:AddTag(inst, name)
end

local function lootSpot(folder: Instance, x: number, y: number, z: number, tier: string)
	local p = cyl(folder, "LootSpot", x, y, z, 1.6, 0.2, COLOR.gold, false)
	p:SetAttribute("Tier", tier)
	tag(p, "LootSpawn")
end

------------------------------------------------------------------------------------------------
-- Build
------------------------------------------------------------------------------------------------
function MapBuilder.Build(): Model
	local old = workspace:FindFirstChild("Map")
	assert(not (old and old:GetAttribute("Source")), "[MapBuilder] retired: Workspace.Map is the Map V1 arena; remove it by hand first if you really want the grey box")
	if old then old:Destroy() end
	table.clear(taken)
	rng = Random.new(7)

	local map = Instance.new("Model")
	map.Name = "Map"
	map:SetAttribute("Origin", MapBuilder.ORIGIN)
	map:SetAttribute("Half", HALF)
	map:SetAttribute("CenterRadius", CENTER_R)
	local function group(name: string): Folder
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = map
		return f
	end
	local ground, border, center = group("Ground"), group("Border"), group("Center")
	local ne, nw, se, sw = group("NE_Farm"), group("NW_Forest"), group("SE_Village"), group("SW_Grove")
	local spawns, loot, lobby = group("Spawns"), group("Loot"), group("Lobby")

	-- ground: one slab per quadrant, two roads, the plaza
	local h = HALF / 2
	box(ground, "Ground_NE", h, -4, -h, HALF, 4, HALF, COLOR.grassNE)
	box(ground, "Ground_NW", -h, -4, -h, HALF, 4, HALF, COLOR.grassNW)
	box(ground, "Ground_SE", h, -4, h, HALF, 4, HALF, COLOR.grassSE)
	box(ground, "Ground_SW", -h, -4, h, HALF, 4, HALF, COLOR.grassSW)
	box(ground, "Road_NS", 0, 0, 0, ROAD, 0.2, HALF * 2, COLOR.road)
	box(ground, "Road_EW", 0, 0, 0, HALF * 2, 0.2, ROAD, COLOR.road)
	cyl(ground, "Plaza", 0, 0, 0, CENTER_R, 0.3, COLOR.plaza)

	-- border cliffs
	local t, wallH = 16, 34
	box(border, "Cliff_N", 0, 0, -(HALF + t / 2), HALF * 2 + t * 2, wallH, t, COLOR.cliff)
	box(border, "Cliff_S", 0, 0, HALF + t / 2, HALF * 2 + t * 2, wallH, t, COLOR.cliff)
	box(border, "Cliff_W", -(HALF + t / 2), 0, 0, t, wallH, HALF * 2, COLOR.cliff)
	box(border, "Cliff_E", HALF + t / 2, 0, 0, t, wallH, HALF * 2, COLOR.cliff)

	-- centre plaza: supply-drop pad, loot tables, four curved cover walls on the diagonals
	local dropPad = cyl(center, "DropPad", 0, 0.3, 0, 9, 0.4, COLOR.gold)
	tag(dropPad, "SupplyDrop")
	for i = 0, 7 do
		local a = math.rad(22.5 + 45 * i)
		local x, z = math.cos(a) * 30, math.sin(a) * 30
		box(center, "LootTable", x, 0.3, z, 7, 2.6, 3.5, COLOR.wood, -math.deg(a) - 90)
		lootSpot(loot, x, 2.9, z, "Center")
	end
	for i = 0, 3 do
		local a = math.rad(45 + 90 * i)
		for _, off in { -22, 0, 22 } do
			local b = a + math.rad(off)
			box(center, "PlazaWall", math.cos(b) * 46, 0.3, math.sin(b) * 46, 15, if off == 0 then 6.5 else 3.5, 2, COLOR.stone, -math.deg(b) - 90)
		end
	end

	-- NE Farm
	windmill(ne, 128, -128)
	house(ne, 62, -74, 30, 22, 0, 16) -- barn
	for _, f in { { 136, -52, 52, 34 }, { 60, -150, 46, 34 } } do
		box(ne, "WheatField", f[1], 0, f[2], f[3], 0.4, f[4], COLOR.wheat, 0, false)
		lowWall(ne, f[1], f[2] - f[4] / 2 - 1, f[3], 0, 3.5)
		lowWall(ne, f[1] - f[3] / 2 - 1, f[2], f[4], 90, 3.5)
	end
	claim(136, -52, 30)
	claim(60, -150, 28)
	scatter(1, -1, 9, 4, function(x, z) hay(ne, x, z) end)
	scatter(1, -1, 5, 6, function(x, z) tree(ne, x, z, 1) end)
	scatter(1, -1, 4, 4, function(x, z) rock(ne, x, z, rng:NextNumber(5, 8)) end)

	-- NW Forest
	watchtower(nw, -112, -112)
	lowWall(nw, -60, -60, 22, 0, 7)
	lowWall(nw, -70, -50, 20, 90, 3.5)
	claim(-62, -56, 14)
	scatter(-1, -1, 26, 6, function(x, z) tree(nw, x, z, rng:NextNumber(0.9, 1.5)) end)
	scatter(-1, -1, 9, 5, function(x, z) rock(nw, x, z, rng:NextNumber(5, 11)) end)
	scatter(-1, -1, 4, 6, function(x, z)
		local log = make(nw, "Log", Vector3.new(12, 3, 3), CFrame.new(x, 1.5, z) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 180)), 0), COLOR.wood)
		log.Shape = Enum.PartType.Cylinder
	end)

	-- SE Village: cottages around a square with a well
	well(se, 108, 108)
	house(se, 74, 66, 24, 18, 180, 13)
	house(se, 140, 72, 22, 18, 180, 13)
	house(se, 156, 126, 18, 24, 90, 13)
	house(se, 124, 164, 24, 18, 0, 13)
	house(se, 66, 150, 22, 18, 0, 13)
	house(se, 56, 106, 18, 22, 270, 13)
	stall(se, 96, 92, 0)
	stall(se, 122, 96, 0)
	stall(se, 108, 128, 180)
	lowWall(se, 100, 40, 40, 0, 3.5)
	lowWall(se, 40, 100, 34, 90, 3.5)
	scatter(1, 1, 5, 3, function(x, z) box(se, "Crate", x, 0, z, 4, 4, 4, COLOR.wood, rng:NextNumber(0, 90)) end)
	scatter(1, 1, 4, 6, function(x, z) tree(se, x, z, 1) end)

	-- SW Mushroom Grove: pond, waterfall cliff in the corner, giant mushrooms
	cyl(sw, "Pond", -116, 0, 116, 26, 0.3, COLOR.water, false)
	claim(-116, 116, 22)
	box(sw, "CliffLow", -192, 0, 192, 52, 16, 52, COLOR.cliff)
	box(sw, "CliffHigh", -202, 16, 202, 32, 14, 32, COLOR.cliff)
	box(sw, "Waterfall", -186, 0, 165.4, 10, 16, 1, COLOR.water, 0, false)
	cyl(sw, "WaterfallPool", -186, 0, 156, 10, 0.3, COLOR.water, false)
	claim(-192, 192, 38)
	claim(-186, 156, 10)
	scatter(-1, 1, 13, 7, function(x, z) mushroom(sw, x, z, rng:NextNumber(0.7, 1.5)) end)
	scatter(-1, 1, 9, 5, function(x, z) rock(sw, x, z, rng:NextNumber(5, 9)) end)
	scatter(-1, 1, 3, 6, function(x, z) tree(sw, x, z, 1.1) end)

	-- outer loot spots: five per quadrant
	for _, q in { { 1, -1 }, { -1, -1 }, { 1, 1 }, { -1, 1 } } do
		scatter(q[1], q[2], 5, 3, function(x, z) lootSpot(loot, x, 0, z, "Outer") end)
	end

	-- hot-air balloons (landmarks only)
	balloon(sw, -140, 96, 150, COLOR.balloon)
	balloon(ne, 160, 104, -70, COLOR.capAlt)

	-- 24 spawn pads on a ring, six per quadrant, none on a road
	for i = 0, 23 do
		local a = math.rad(7.5 + 15 * i)
		local pad = cyl(spawns, "SpawnPad", math.cos(a) * SPAWN_R, 0, math.sin(a) * SPAWN_R, 3.5, 0.4, COLOR.pad)
		pad:SetAttribute("Index", i + 1)
		tag(pad, "SpawnPad")
	end

	-- lobby deck high above the south wall: a glass floor that hangs over the arena, so players spawn
	-- looking down on the whole map (a wooden floor hid it), with a wooden strip along the back
	local dy = MapBuilder.DECK_HEIGHT
	local back, front = HALF + 20, HALF - 44
	local mid, depth = (back + front) / 2, back - front
	box(lobby, "DeckWood", 0, dy - 2, HALF + 15, 110, 2, 10, COLOR.deck)
	local glassFloor = box(lobby, "DeckGlass", 0, dy - 2, HALF - 17, 110, 2, 54, COLOR.glass)
	glassFloor.Transparency = 0.9
	glassFloor.CastShadow = false
	local frontRail = box(lobby, "DeckRailFront", 0, dy, front, 110, 5, 1, COLOR.glass)
	frontRail.Transparency = 0.6
	box(lobby, "DeckRailLeft", -54.5, dy, mid, 1, 5, depth, COLOR.woodDark)
	box(lobby, "DeckRailRight", 54.5, dy, mid, 1, 5, depth, COLOR.woodDark)
	box(lobby, "DeckBack", 0, dy, back, 110, 14, 2, COLOR.woodDark)
	for _, b in { { 0, front, 110, 1 }, { -54.5, mid, 1, depth }, { 54.5, mid, 1, depth }, { 0, back, 110, 1 } } do
		local blocker = box(lobby, "DeckBlocker", b[1], dy, b[2], b[3], 60, b[4], COLOR.glass)
		blocker.Transparency = 1
		blocker.CanQuery = false
	end
	cyl(lobby, "DeckPillar", -40, 34, HALF + 10, 4, dy - 36, COLOR.cliff)
	cyl(lobby, "DeckPillar", 40, 34, HALF + 10, 4, dy - 36, COLOR.cliff)
	local spawn = Instance.new("SpawnLocation")
	setup(spawn, "LobbySpawn", Vector3.new(14, 1, 14), CFrame.new(0, dy + 0.5, HALF - 10), COLOR.pad)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = lobby
	tag(spawn, "LobbySpawn")

	map.Parent = workspace
	return map
end

return MapBuilder
