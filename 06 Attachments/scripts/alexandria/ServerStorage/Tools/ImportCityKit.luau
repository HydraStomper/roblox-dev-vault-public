--!strict
-- ImportCityKit (edit-time tool): splits a Studio Import 3D of city_kit_v1.fbx into one template per piece
-- in ServerStorage.CityKit. Parts are named "<ID>_<Part>__<look>"; "<ID>_Origin__ref" marks each piece's
-- origin (base centre, road level). Each template gets an invisible Root at that origin as its PrimaryPart,
-- so template:PivotTo(cf) stands the piece on cf.
-- Import settings that worked (2026-11-12): Scale Factor 0.01 (the FBX stores centimetres), Insert Using Scene
-- Position on, Anchored on. Blender (x, y, z) arrives as Roblox (-x, z, y): a road along Blender y runs along Roblox Z.
-- Command bar: require(game.ServerStorage.Tools.ImportCityKit:Clone())(workspace.city_kit_v1)
-- Checkpoint and Racing art (C01-C03, R01-R04) comes from alexandria_modes_art.py: modes_art_b1.fbx and modes_art_b2.fbx,
-- Scale Factor 4. CheckpointService and RaceService use the templates when they exist, else their grey boxes.
-- Officer and driver art (O01-O04, D01-D06) comes from alexandria_checkpoint_art.py as GLB (OBJ to GLB in Blender, then Open Cloud
-- upload and InsertService:LoadAsset, staged in a folder). Each piece's origin is an R15 body part's centre, so there is no origin marker:
-- the Root sits at (0, 0, 0). A glTF import arrives facing +Z (Roblox avatars face -Z), so these pieces are turned 180 degrees about Y.
-- Landmarks (L01 fort, L02 causeway, L03/L04 tunnel mouths) come from alexandria_landmarks.py: landmarks_v1.fbx needs
-- Scale Factor 4 instead (that file reads as metres). Check the size after import; Model:ScaleTo fixes a wrong factor.
local ServerStorage = game:GetService("ServerStorage")

type Look = { c: { number }, rgb: { number }?, material: Enum.Material?, reflectance: number?, transparency: number? }
-- Blender colours (linear) from alexandria_city_kit.py; shown as c^(1/1.6), the vault's export rule,
-- which is also how VehicleRigger's taxi palette was made.
local LOOKS: { [string]: Look } = {
	asphalt = { c = { 0.075, 0.078, 0.085 } }, line = { c = { 0.90, 0.90, 0.86 } },
	kerbyellow = { c = { 0.95, 0.60, 0.02 }, reflectance = 0.05 }, kerbblack = { c = { 0.03, 0.03, 0.035 } },
	-- big flat surfaces: hand-picked sRGB (the formula washes them out under Studio's light, as the vault's colour note warns)
	paving = { c = { 0.70, 0.62, 0.48 }, rgb = { 184, 164, 130 } }, tile = { c = { 0.52, 0.25, 0.16 }, rgb = { 178, 100, 72 } },
	stone = { c = { 0.62, 0.55, 0.44 }, rgb = { 178, 162, 136 } }, stonecap = { c = { 0.80, 0.74, 0.62 }, rgb = { 214, 202, 180 } },
	railteal = { c = { 0.0, 0.38, 0.42 }, reflectance = 0.05 }, iron = { c = { 0.035, 0.04, 0.045 } },
	wall = { c = { 0.95, 0.84, 0.62 }, rgb = { 226, 201, 158 } }, trim = { c = { 0.92, 0.90, 0.85 } },
	plinth = { c = { 0.42, 0.36, 0.30 } }, roofdeck = { c = { 0.45, 0.44, 0.42 } },
	glass = { c = { 0.22, 0.42, 0.52 }, reflectance = 0.15 }, shutter = { c = { 0.0, 0.42, 0.40 } },
	shutterdark = { c = { 0.0, 0.22, 0.22 } }, wood = { c = { 0.36, 0.20, 0.10 } }, wooddark = { c = { 0.24, 0.13, 0.07 } },
	signnavy = { c = { 0.03, 0.06, 0.18 } }, awnyellow = { c = { 0.95, 0.60, 0.02 } }, awnwhite = { c = { 0.92, 0.90, 0.85 } },
	lens = { c = { 0.98, 0.93, 0.72 } }, palmtrunk = { c = { 0.40, 0.29, 0.18 } }, frond = { c = { 0.13, 0.40, 0.12 } },
	soil = { c = { 0.22, 0.15, 0.10 } }, benchwood = { c = { 0.52, 0.32, 0.15 } },
	-- landmarks
	-- the fort needs more colour than the formula gives: Studio's bright sun turned 204,180,138 a cool grey-white
	fortstone = { c = { 0.66, 0.55, 0.38 }, rgb = { 198, 160, 104 } }, fortshade = { c = { 0.48, 0.39, 0.27 }, rgb = { 146, 112, 72 } },
	rock = { c = { 0.20, 0.19, 0.18 }, rgb = { 92, 86, 80 } }, archdark = { c = { 0.025, 0.022, 0.02 }, rgb = { 18, 16, 15 } },
	tunnelin = { c = { 0.018, 0.018, 0.02 }, rgb = { 24, 24, 26 } }, gatewood = { c = { 0.30, 0.17, 0.08 } },
	glasspane = { c = { 0.30, 0.50, 0.58 }, transparency = 0.55, reflectance = 0.1 }, -- see-through (bus shelter)
	floortile = { c = { 0.80, 0.81, 0.83 }, rgb = { 226, 228, 232 } }, concrete = { c = { 0.50, 0.50, 0.48 }, rgb = { 150, 150, 146 } },
	-- Checkpoint and Racing art (alexandria_modes_art.py)
	coneorange = { c = { 0.95, 0.30, 0.03 } }, barred = { c = { 0.75, 0.06, 0.05 } }, rubber = { c = { 0.06, 0.06, 0.065 } },
	policeblue = { c = { 0.05, 0.25, 0.85 }, material = Enum.Material.Neon }, -- the booth's roof lamp glows
	lampoff = { c = { 0.30, 0.04, 0.03 } }, -- start lamps; RaceService lights them
	-- Checkpoint art (alexandria_checkpoint_art.py): driver hair and the cap; glasspane and barred are above
	hairbrown = { c = { 0.30, 0.17, 0.08 } }, hairblack = { c = { 0.04, 0.035, 0.045 } }, hairginger = { c = { 0.80, 0.30, 0.07 } },
	hairgrey = { c = { 0.80, 0.80, 0.82 } }, captan = { c = { 0.62, 0.50, 0.32 } },
	-- city building kit B01-B07 (alexandria_buildings.py). wallA, wallB, shutterA, awnA, signA, shopA and domeA are the
	-- recolourable parts' defaults: CityPaints lists the colours a placed copy may take instead.
	wallA = { c = { 0.93, 0.84, 0.64 }, rgb = { 232, 214, 178 } }, wallB = { c = { 0.62, 0.63, 0.64 }, rgb = { 176, 178, 180 } },
	shutterA = { c = { 0.0, 0.42, 0.40 } }, awnA = { c = { 0.72, 0.07, 0.05 } }, signA = { c = { 0.03, 0.06, 0.18 } },
	shopA = { c = { 0.72, 0.07, 0.05 } }, domeA = { c = { 0.08, 0.40, 0.28 }, reflectance = 0.05 },
	towerglass = { c = { 0.05, 0.34, 0.42 }, reflectance = 0.15 }, tank = { c = { 0.20, 0.38, 0.66 } },
	shedroof = { c = { 0.50, 0.20, 0.10 } }, washred = { c = { 0.80, 0.10, 0.08 } }, washblue = { c = { 0.10, 0.32, 0.80 } },
	beacon = { c = { 0.85, 0.06, 0.04 }, material = Enum.Material.Neon }, brass = { c = { 0.80, 0.56, 0.10 }, reflectance = 0.1 },
	rooftile = { c = { 0.60, 0.22, 0.12 } }, roseglass = { c = { 0.16, 0.14, 0.60 }, reflectance = 0.15 },
	-- city landmarks L11-L22 (alexandria_landmarks_city.py)
	granite = { c = { 0.36, 0.37, 0.39 }, rgb = { 132, 134, 138 } }, granitedark = { c = { 0.20, 0.21, 0.23 }, rgb = { 82, 84, 90 } },
	roofpanel = { c = { 0.72, 0.74, 0.76 } }, roofglass = { c = { 0.10, 0.36, 0.62 }, reflectance = 0.15 },
	poolwater = { c = { 0.10, 0.42, 0.55 }, reflectance = 0.2 }, bronze = { c = { 0.30, 0.18, 0.07 }, reflectance = 0.1 },
	grass = { c = { 0.16, 0.42, 0.12 }, rgb = { 92, 150, 70 }, material = Enum.Material.Grass },
	roofslate = { c = { 0.22, 0.27, 0.33 } }, shedmetal = { c = { 0.34, 0.42, 0.46 } }, seablue = { c = { 0.04, 0.32, 0.62 } },
	pitchgreen = { c = { 0.10, 0.44, 0.10 }, rgb = { 70, 150, 60 } }, flowerred = { c = { 0.80, 0.08, 0.10 } },
	floweryellow = { c = { 0.95, 0.70, 0.05 } }, mallorange = { c = { 0.90, 0.40, 0.05 } },
	courtgreen = { c = { 0.08, 0.36, 0.20 }, rgb = { 50, 120, 80 } }, courtred = { c = { 0.60, 0.22, 0.14 }, rgb = { 176, 96, 72 } },
	flame = { c = { 0.98, 0.42, 0.04 }, material = Enum.Material.Neon },
}
local NAMES: { [string]: string } = {
	K01 = "RoadPiece", K02 = "Promenade", K03 = "Apartment", K04 = "Lamp", K05 = "Palm", K06 = "Bench", K07 = "Sidewalk",
	L01 = "Fort", L02 = "Causeway", L03 = "TunnelMouth", L04 = "TunnelMouthEast",
	L05 = "RamlStation", L06 = "Plaza", L07 = "BusStop",
	L08 = "Showroom", L09 = "FuelStation", L10 = "Billboard",
	C01 = "Booth", C02 = "Cone", C03 = "Barrier", R01 = "Gate", R02 = "Gantry", R03 = "TyreWall", R04 = "GateWide",
	-- street kit (alexandria_streets.py, streets_v1.fbx, Scale Factor 4)
	K08 = "Street2", K09 = "Cross2", K10 = "Tee2", K11 = "SeaTee", K12 = "Corner2",
	O01 = "Cap", O02 = "Badge", O03 = "Belt", O04 = "Vest",
	D01 = "Driver1", D02 = "Driver2", D03 = "Driver3", D04 = "Driver4", D05 = "Driver5", D06 = "Driver6",
	B01a = "OldFlats4", B01b = "OldFlats6", B01c = "OldFlats7", B02a = "ShopRow2", B02b = "ShopRow3", B02c = "ShopRow4",
	B03a = "Tower8", B03b = "Tower12", B03c = "Tower16", B04 = "GrandHotel", B05 = "DomeCorner", B06 = "Mosque", B07 = "Church",
	L11a = "BridgeEnd", L11b = "BridgeRamp", L11c = "BridgeSpan", L12 = "Library", L13 = "BigSquare", L14 = "RailwayStation",
	L15 = "Stadium", L16 = "SidiGaberStation", L17a = "FlyoverRamp", L17b = "FlyoverSpan", L17c = "FlyoverEase",
	L18 = "TowerHotel", L19 = "PalaceGate", L20 = "Mall", L21 = "SportsClub", L22 = "MemorialPark",
}
-- words on sign boards (a SurfaceGui on the part's front, -Z): part key -> text. The B01-B05 shop boards are blank here:
-- the district builder writes a shop name from CityPaints.SIGNS on each placed copy.
local SIGNS: { [string]: string } = {
	L05_Sign = "RAML STATION", L08_Fascia = "CORNICHE CARS", L09_TotemBoard = "FUEL",
	L14_Sign = "MAIN STATION", L16_Sign = "SIDI GABER", L18_Sign = "SEA TOWER HOTEL", L20_Sign = "SEA BREEZE MALL",
	L21_Sign = "SUNNY SPORTS CLUB",
}
-- parts players and cars stand on or bump into; the rest is decoration (no collision, no touch, no query)
local SOLID: { [string]: Enum.CollisionFidelity } = {
	K01_Asphalt = Enum.CollisionFidelity.Box, K01_Median = Enum.CollisionFidelity.Box,
	K02_Slab = Enum.CollisionFidelity.Box, K02_Wall = Enum.CollisionFidelity.Box, K02_Cap = Enum.CollisionFidelity.Box,
	K02_Railing = Enum.CollisionFidelity.Box,
	K03_Walls = Enum.CollisionFidelity.Box, K03_StairHead = Enum.CollisionFidelity.Box,
	K05_Planter = Enum.CollisionFidelity.Box, K06_Frame = Enum.CollisionFidelity.Box, K06_Slats = Enum.CollisionFidelity.Box,
	K07_Slab = Enum.CollisionFidelity.Box,
	L01_Walls = Enum.CollisionFidelity.Default, L01_Rock = Enum.CollisionFidelity.Box,
	L02_Deck = Enum.CollisionFidelity.Box, L02_Embankment = Enum.CollisionFidelity.Box,
	L05_Walls = Enum.CollisionFidelity.Default, -- not Box: the box would include the tower and stand 4 studs out from the front
	L06_Slab = Enum.CollisionFidelity.Box,
	L08_Walls = Enum.CollisionFidelity.Default, L08_Floor = Enum.CollisionFidelity.Box, L08_Glass = Enum.CollisionFidelity.Box,
	L09_Forecourt = Enum.CollisionFidelity.Box, L09_Kiosk = Enum.CollisionFidelity.Box, L09_TotemPole = Enum.CollisionFidelity.Box,
	C01_Step = Enum.CollisionFidelity.Box, C02_Foot = Enum.CollisionFidelity.Box, C02_Body = Enum.CollisionFidelity.Box,
	C03_Foot = Enum.CollisionFidelity.Box, C03_Post = Enum.CollisionFidelity.Box, C03_PostDark = Enum.CollisionFidelity.Box,
	C03_Head = Enum.CollisionFidelity.Box,
	-- street kit: road surfaces are flat boxes; one pavement mesh holds both sides (and corners), so it keeps its own
	-- precise shape, never a box that would cover the road
	K08_Asphalt = Enum.CollisionFidelity.Box, K08_Slab = Enum.CollisionFidelity.PreciseConvexDecomposition,
	K09_Asphalt = Enum.CollisionFidelity.Box, K09_Slab = Enum.CollisionFidelity.PreciseConvexDecomposition,
	K10_Asphalt = Enum.CollisionFidelity.Box, K10_Slab = Enum.CollisionFidelity.PreciseConvexDecomposition,
	K11_Asphalt = Enum.CollisionFidelity.Box, K11_Median = Enum.CollisionFidelity.Box,
	K11_Slab = Enum.CollisionFidelity.PreciseConvexDecomposition,
	K12_Asphalt = Enum.CollisionFidelity.Box, K12_Slab = Enum.CollisionFidelity.PreciseConvexDecomposition,
}
do -- city building kit and city landmarks: B = one box, D = the mesh's own shape, P = precise (keeps gaps and arches open)
	local B, D, P = Enum.CollisionFidelity.Box, Enum.CollisionFidelity.Default, Enum.CollisionFidelity.PreciseConvexDecomposition
	local list: { [string]: Enum.CollisionFidelity } = {
		B01_Walls = B, B01_Base = B, B02_Walls = B, B02_ShopFront = B, B03_Walls = B, B03_Plinth = B,
		B04_Walls = B, B04_Pavilion = B, B04_Base = B, B05_Walls = B, B05_ShopFront = B,
		B06_Walls = B, B06_Minaret = B, B06_Porch = B, B06_Court = B, B06_CourtWall = P,
		B07_Nave = B, B07_Aisles = B, B07_Towers = B, B07_Steps = B,
		L12_Wall = D, L12_Plaza = B, L12_SpherePlinth = B, L12_Sphere = D,
		L13_Paving = B, L13_PlinthSteps = B, L13_Plinth = B, L13_Fountain = D,
		L14_Walls = D, L14_Forecourt = B, L14_Platform = B, L14_Columns = P, L14_LayBy = B,
		L15_WallWhite = D, L15_WallBlue = D, L15_Gate = B, L15_Masts = P,
		L16_Walls = B, L16_Tower = B, L16_Plinth = B, L16_CanopyPosts = P,
		L18_Podium = B, L18_TowerGlass = B, L18_CanopyPosts = P,
		L19_Stone = P, L19_Piers = P, L19_Railing = P, L19_Gates = P, L19_Drive = B, L19_Lawn = B, L19_Palace = B,
		L20_Walls = B, L20_Atrium = B, L20_Forecourt = B, L20_LayBy = B, L20_CanopyPosts = P, L20_RampWall = B,
		L21_Wall = P, L21_GatePillars = P, L21_Piers = P, L21_Railing = P, L21_Lawn = B, L21_Clubhouse = B, L21_PoolDeck = B,
		L21_Paths = B,
		L22_Lawn = B, L22_Paths = B, L22_EdgeWall = P, L22_Memorial = D,
		L17b_Pier = B, L17b_PierCap = B,
	}
	for k, v in list do SOLID[k] = v end
	-- the B01-B03 heights share part names: B01a_Walls etc.
	for _, base in { "B01", "B02", "B03" } do
		for _, h in { "a", "b", "c" } do
			for k, v in list do
				if k:sub(1, 4) == base .. "_" then SOLID[base .. h .. k:sub(4)] = v end
			end
		end
	end
end
for _, id in { "L03", "L04" } do -- the arch needs the mesh's own shape, so the opening stays open
	for _, part in { "Headwall", "Inside", "EndWall", "Frame", "Bands", "Plinth" } do
		SOLID[id .. "_" .. part] = Enum.CollisionFidelity.Default
	end
end
-- invisible boxes where a mesh's own box would be wrong (studs, relative to the piece origin): centre, size
local COLLIDERS: { [string]: { { CFrame | Vector3 } } } = {
	K01 = { -- outer kerbs (the kerb mesh holds both sides and the median, so its own box would cover the road)
		{ CFrame.new(39.9, -0.1, 0), Vector3.new(1.2, 1.4, 64) }, { CFrame.new(-39.9, -0.1, 0), Vector3.new(1.2, 1.4, 64) }, -- v2 (road widened 2026-11-13); v1 +-31.8
		{ CFrame.new(0, 0.3, 0), Vector3.new(6.4, 0.6, 64) }, -- median with its kerbs
	},
	K04 = { { CFrame.new(0, 14.4, 0), Vector3.new(1, 28.8, 1) } }, -- the post only, not the arms
	K05 = { { CFrame.new(-0.5, 12.5, 0), Vector3.new(2, 25, 2) } }, -- the trunk (it leans toward Roblox -X)
	-- the causeway's parapets: both sides are one mesh, and its own collision closed them into a lid over the deck
	L02 = { { CFrame.new(19, 2.24, -100), Vector3.new(2, 3.28, 200) }, { CFrame.new(-19, 2.24, -100), Vector3.new(2, 3.28, 200) } },
	-- the bus shelter: posts, back and side panes, bench and sign pole, so people can step inside and sit
	L07 = {
		{ CFrame.new(8, 5, 0.4), Vector3.new(0.4, 10, 0.4) }, { CFrame.new(-8, 5, 0.4), Vector3.new(0.4, 10, 0.4) },
		{ CFrame.new(8, 5, 5.8), Vector3.new(0.4, 10, 0.4) }, { CFrame.new(-8, 5, 5.8), Vector3.new(0.4, 10, 0.4) },
		{ CFrame.new(0, 5.2, 5.8), Vector3.new(15.6, 8, 0.4) }, { CFrame.new(-7.9, 5.2, 3.1), Vector3.new(0.4, 8, 4.9) },
		{ CFrame.new(0, 1, 4.7), Vector3.new(12, 2, 1.8) }, { CFrame.new(10.4, 5.25, 0.8), Vector3.new(0.4, 10.5, 0.4) },
	},
	-- fuel station: each pillar, island and pump on its own (each mesh holds several, and its own box would join them)
	L09 = {
		{ CFrame.new(22, 10.3, 8), Vector3.new(1.6, 19.4, 1.6) }, { CFrame.new(-22, 10.3, 8), Vector3.new(1.6, 19.4, 1.6) },
		{ CFrame.new(22, 10.3, 24), Vector3.new(1.6, 19.4, 1.6) }, { CFrame.new(-22, 10.3, 24), Vector3.new(1.6, 19.4, 1.6) },
		{ CFrame.new(12, 1, 16), Vector3.new(12, 0.8, 4) }, { CFrame.new(-12, 1, 16), Vector3.new(12, 0.8, 4) },
		{ CFrame.new(12, 4.6, 16), Vector3.new(3.2, 6.4, 2) }, { CFrame.new(-12, 4.6, 16), Vector3.new(3.2, 6.4, 2) },
	},
	-- the checkpoint booth as one block (walls and glass are separate meshes)
	C01 = { { CFrame.new(5.2, 5.5, 0), Vector3.new(10.4, 9.8, 10.4) } },
	-- gates and gantry: each pillar and each tyre stack on its own (a mesh holds both sides; its own box would span the road)
	R01 = {
		{ CFrame.new(15.4, 8.4, 0), Vector3.new(2.8, 16.8, 2.8) }, { CFrame.new(-15.4, 8.4, 0), Vector3.new(2.8, 16.8, 2.8) },
		{ CFrame.new(19, 1.5, 0), Vector3.new(2.8, 3, 2.8) }, { CFrame.new(-19, 1.5, 0), Vector3.new(2.8, 3, 2.8) },
	},
	R04 = {
		{ CFrame.new(31.4, 8.4, 0), Vector3.new(2.8, 16.8, 2.8) }, { CFrame.new(-31.4, 8.4, 0), Vector3.new(2.8, 16.8, 2.8) },
		{ CFrame.new(35, 1.5, 0), Vector3.new(2.8, 3, 2.8) }, { CFrame.new(-35, 1.5, 0), Vector3.new(2.8, 3, 2.8) },
	},
	R02 = { { CFrame.new(16, 9.2, 0), Vector3.new(2.8, 18.4, 2.8) }, { CFrame.new(-16, 9.2, 0), Vector3.new(2.8, 18.4, 2.8) } },
	R03 = { { CFrame.new(0, 1.46, 0), Vector3.new(11.6, 2.92, 2.64) } },
}
-- Stanley Bridge (L11) and the flyover (L17): 64-stud pieces running toward the origin's +Z, origin = road centre at the
-- start end, deck top at y -0.2. Walkways, parapets, kerbs and edges are one mesh for both sides, so each gets a box per
-- side here. rise = studs the piece climbs over its 64 studs; the boxes tilt with it. Numbers measured in Studio after import.
do
	local function deck(id: string, rise: number, road: number, sides: { { number } }, extra: { { CFrame | Vector3 } }?)
		local angle = -math.atan2(rise, 64)
		local len = math.sqrt(64 * 64 + rise * rise)
		local list: { { CFrame | Vector3 } } = {}
		local function add(x: number, top: number, w: number, h: number)
			-- a box whose top runs from (z 0, top) to (z 64, top + rise)
			local cf = CFrame.new(x, top + rise / 2, 32) * CFrame.Angles(angle, 0, 0) * CFrame.new(0, -h / 2, 0)
			table.insert(list, { cf, Vector3.new(w, h, len) })
		end
		add(0, -0.2, road * 2, 2.4) -- the road deck
		for _, s in sides do -- { inner x, outer x, top above the road }
			local w, x = s[2] - s[1], (s[1] + s[2]) / 2
			add(x, -0.2 + s[3], w, s[3] + 2.4)
			add(-x, -0.2 + s[3], w, s[3] + 2.4)
		end
		for _, e in extra or {} do table.insert(list, e) end
		COLLIDERS[id] = list
	end
	-- Stanley Bridge: road x +-40.5 [v1 32.4], walkway 40.5..46.8 [v1 32.4..46.8] (top +0.6), parapet 46.8..48.4 (top +4.4, rail included), median 2.4
	local bridge = { { 40.5, 46.8, 0.6 }, { 46.8, 48.4, 4.4 }, { 0, 2.4, 0.6 } }
	local towers = {
		{ CFrame.new(57.4, 26.1, 32), Vector3.new(18, 51.4, 18) }, { CFrame.new(-57.4, 26.1, 32), Vector3.new(18, 51.4, 18) },
	}
	deck("L11a", 0, 40.5, bridge, towers)
	deck("L11b", 4, 40.5, bridge)
	deck("L11c", 0, 40.5, bridge)
	-- flyover: road x +-16.8, edge wall 16.8..20 (top +4.4 with the rail)
	local fly = { { 16.8, 20, 4.4 } }
	deck("L17a", 6, 16.8, fly)
	deck("L17b", 0, 16.8, fly)
	deck("L17c", 4, 16.8, fly)
end

local function colour(l: Look): Color3
	local rgb = l.rgb
	if rgb then return Color3.fromRGB(rgb[1], rgb[2], rgb[3]) end
	local c = l.c
	return Color3.new(c[1] ^ (1 / 1.6), c[2] ^ (1 / 1.6), c[3] ^ (1 / 1.6))
end

local function collider(parent: Model, root: BasePart, cf: CFrame, size: Vector3)
	local p = Instance.new("Part")
	p.Name = "Collider"; p.Size = size; p.CFrame = root.CFrame * cf
	p.Transparency = 1; p.Anchored = true; p.CanCollide = true; p.CanQuery = true; p.CanTouch = false; p.CastShadow = false
	p.Parent = parent
end

return function(source: Instance): { string }
	local byId: { [string]: { MeshPart } } = {}
	local origins: { [string]: Vector3 } = {}
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			local id = d.Name:match("^([KLCRDOB]%d%d%l?)_")
			if id then
				if d.Name:match("_Origin__") then
					origins[id] = d.Position
				else
					byId[id] = byId[id] or {}
					table.insert(byId[id], d)
				end
			end
		end
	end
	local folder = ServerStorage:FindFirstChild("CityKit")
	if not folder then
		folder = Instance.new("Folder"); folder.Name = "CityKit"; folder.Parent = ServerStorage
	end
	local done = {}
	for id, parts in byId do
		local body = id:sub(1, 1) == "D" or id:sub(1, 1) == "O" -- body-part art: origin (0, 0, 0), turned to face -Z
		local origin = origins[id] or (if body then Vector3.zero else nil)
		assert(origin, "no origin marker for " .. id)
		local name = id .. "_" .. (NAMES[id] or "Piece")
		local old = folder:FindFirstChild(name)
		if old then old:Destroy() end
		local model = Instance.new("Model")
		model.Name = name
		local root = Instance.new("Part")
		root.Name = "Root"; root.Size = Vector3.one; root.CFrame = CFrame.new(origin)
		root.Transparency = 1; root.Anchored = true; root.CanCollide = false; root.CanQuery = false; root.CanTouch = false
		root.CastShadow = false
		root.Parent = model
		model.PrimaryPart = root
		for _, p in parts do
			local base, look = p.Name:match("^(.-)__(%w+)$")
			local key = base or p.Name
			local l = look and LOOKS[look]
			if l and look then
				p.Color = colour(l)
				p.Material = l.material or Enum.Material.SmoothPlastic
				p.Reflectance = l.reflectance or 0
				p.Transparency = l.transparency or 0
				p:SetAttribute("Look", look)
			end
			p.Name = key:sub(#id + 2) -- "K01_Asphalt" -> "Asphalt", "B01a_Walls" -> "Walls"
			if body then p.CFrame = CFrame.Angles(0, math.pi, 0) * p.CFrame end
			p.Anchored = true
			local fidelity = SOLID[key]
			p.CanCollide = fidelity ~= nil
			p.CanQuery = fidelity ~= nil
			p.CanTouch = false
			if fidelity then pcall(function() p.CollisionFidelity = fidelity end) end
			p.CastShadow = p.Size.Magnitude > 3 and (l == nil or l.transparency == nil)
			local text = SIGNS[key]
			if text then
				local gui = Instance.new("SurfaceGui")
				gui.Face = Enum.NormalId.Front; gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud = 40
				gui.LightInfluence = 0.3; gui.MaxDistance = 400
				local label = Instance.new("TextLabel")
				label.Size = UDim2.fromScale(0.94, 0.8); label.Position = UDim2.fromScale(0.5, 0.5); label.AnchorPoint = Vector2.new(0.5, 0.5)
				label.BackgroundTransparency = 1; label.Text = text; label.TextScaled = true
				label.Font = Enum.Font.FredokaOne; label.TextColor3 = Color3.new(1, 1, 1)
				label.Parent = gui
				gui.Parent = p
			end
			p.Parent = model
		end
		for _, c in COLLIDERS[id] or {} do
			collider(model, root, c[1] :: CFrame, c[2] :: Vector3)
		end
		model:SetAttribute("Kit", id)
		model.Parent = folder
		table.insert(done, name)
	end
	source:Destroy()
	table.sort(done)
	return done
end
