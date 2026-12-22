--!strict
-- BuildSeaFront (edit-time tool): grey-box of the first slice of map plan draft 1, from the fort to the showroom,
-- built from the approved ServerStorage.CityKit pieces. Landmarks that have no approved model yet (fort, Raml Station
-- clock tower, showroom, fuel station, tunnel mouths) are plain grey placeholder blocks named "Placeholder_...".
-- The road runs west to east (+X); the sea is to the north (-Z). Map edge: apartment blocks with a backdrop wall
-- behind them, dark tunnels at both ends, open sea to the horizon.
-- Command bar: require(game.ServerStorage.Tools.BuildSeaFront:Clone())(Vector3.new(-1450, 0, -2000))
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local RoadSpec = require(game:GetService("ReplicatedStorage").Shared.RoadSpec)

local PIECE = 64
-- heading change at every joint of a segment, degrees; + turns away from the sea (toward +Z)
local SEGMENTS: { { n: number, turn: number } } = {
	{ n = 5, turn = 0 }, -- the fort stretch
	{ n = 8, turn = 3 }, -- into the bay
	{ n = 16, turn = -3 }, -- round the bay; Raml Station square sits at the bottom
	{ n = 8, turn = 3 }, -- out of the bay
	{ n = 8, turn = 0 }, -- showroom and fuel station
}
local FORT_PIECE = 3
local RAML_PIECES = { [20] = true, [21] = true }
local SHOWROOM_PIECES = { [41] = true, [42] = true } -- the showroom model spans both, placed from piece 41
local FUEL_PIECE = 44
local STATION_JOINT = 21 -- Raml Station stands across the joint between pieces 20 and 21
local BUS_STOPS = { [12] = true, [33] = true }
-- rooftop billboards: piece -> ad (invented names only)
local ADS: { [number]: { title: string, line: string, bg: Color3, fg: Color3 } } = {
	[8] = { title = "CORNICHE CARS", line = "NEW TAXIS EVERY DAY", bg = Color3.fromRGB(0, 140, 150), fg = Color3.fromRGB(255, 205, 40) },
	[27] = { title = "SUNNY MANGO", line = "FRESH JUICE", bg = Color3.fromRGB(255, 196, 40), fg = Color3.fromRGB(30, 30, 34) },
	[36] = { title = "PHARAOH PIZZA", line = "HOT AND FAST", bg = Color3.fromRGB(196, 40, 30), fg = Color3.fromRGB(255, 255, 255) },
}

-- the ad on a billboard's white face: a coloured panel with two lines of chunky text
local function ad(board: Model, a: { title: string, line: string, bg: Color3, fg: Color3 })
	local face = board:FindFirstChild("Face") :: BasePart
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front; gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud = 25
	gui.LightInfluence = 0.2; gui.MaxDistance = 800
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1); bg.BackgroundColor3 = a.bg; bg.BorderSizePixel = 0; bg.Parent = gui
	for k, t in { { a.title, 0.36, 0.5 }, { a.line, 0.74, 0.26 } } do
		local l = Instance.new("TextLabel")
		l.Name = if k == 1 then "Title" else "Line"
		l.AnchorPoint = Vector2.new(0.5, 0.5); l.Position = UDim2.fromScale(0.5, t[2]); l.Size = UDim2.fromScale(0.9, t[3])
		l.BackgroundTransparency = 1; l.Text = t[1]; l.TextScaled = true; l.Font = Enum.Font.FredokaOne; l.TextColor3 = a.fg
		l.Parent = bg
	end
	gui.Parent = face
end

local GREY = Color3.fromRGB(163, 162, 165)
local BACKDROP = Color3.fromRGB(168, 160, 148)
local ASPHALT = Color3.fromRGB(50, 52, 55)
local PAVING = Color3.fromRGB(184, 164, 130)
local STONE = Color3.fromRGB(178, 162, 136)
local WALL = Color3.fromRGB(226, 201, 158)
local SEA = Color3.fromRGB(28, 96, 138)
local DARK = Color3.fromRGB(8, 8, 10)

-- local frame of a road piece: local -Z is the way you drive (heading h, degrees from +X), local -X is the sea side
local function frame(p: Vector3, h: number): CFrame
	local r = math.rad(h)
	local s, c = math.sin(r), math.cos(r)
	return CFrame.fromMatrix(p, Vector3.new(-s, 0, c), Vector3.yAxis, Vector3.new(-c, 0, -s))
end

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, collide: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = collide ~= false
	p.CanQuery = collide ~= false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function put(kit: Instance, name: string, cf: CFrame, parent: Instance): Model
	local m = (kit:FindFirstChild(name) :: Model):Clone()
	m:PivotTo(cf)
	m.Parent = parent
	return m
end

-- a box across the joint, filling the wedge that opens on the outside of a bend (hidden under the pieces elsewhere)
local function filler(parent: Instance, name: string, j: CFrame, delta: number, x0: number, x1: number, y0: number, y1: number, color: Color3)
	local far = math.max(math.abs(x0), math.abs(x1))
	local len = 2 * far * math.tan(math.rad(math.abs(delta)) / 2) + 0.6
	block(parent, name, Vector3.new(x1 - x0, y1 - y0, len), j * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0), color)
end

-- a dark tunnel mouth closing the road at one end; cf's local -Z points out of the slice.
-- sea = 1 when the sea is on cf's local -X side (the east end), -1 when it is on +X (the west end, facing west)
-- With the approved models in CityKit (L03 west, L04 east: L03 mirrored) it uses them; otherwise grey blocks.
local function tunnel(parent: Instance, name: string, cf: CFrame, sea: number, kit: Instance)
	local m = Instance.new("Model")
	local model = kit:FindFirstChild(if sea < 0 then "L03_TunnelMouthWide" else "L04_TunnelMouthEastWide")
	block(m, "Floor", Vector3.new(2 * 41.6, 0.8, 40), cf * CFrame.new(0, -0.4, -20), ASPHALT)
	local stop = block(m, "Stop", Vector3.new(2 * 41.6, 20, 2), cf * CFrame.new(0, 10, -12), DARK)
	stop.Transparency = 1 -- cars and people go a few studs into the dark, then stop
	if model then
		m.Name = name
		-- the model's road enters the tunnel along its +Z with the sea on its -X (L03) or +X (L04): turn it round
		put(kit, model.Name, cf * CFrame.Angles(0, math.pi, 0), m)
		-- the headwall stands on road level; this stone foot closes the strip down to the water on the sea side
		block(m, "SeaFooting", Vector3.new(7, 12, 6.4), cf * CFrame.new(-57.5 * sea, -6, -3.2), STONE)
	else
		m.Name = "Placeholder_" .. name
		local stone = Color3.fromRGB(120, 112, 104)
		block(m, "Above", Vector3.new(153, 76, 40), cf * CFrame.new(19.5 * sea, 52, -20), stone)
		block(m, "SeaSide", Vector3.new(27, 102, 40), cf * CFrame.new(-46.5 * sea, 39, -20), stone)
		block(m, "CitySide", Vector3.new(63, 102, 40), cf * CFrame.new(64.5 * sea, 39, -20), stone)
		block(m, "Dark", Vector3.new(66, 14, 2), cf * CFrame.new(0, 7, -38), DARK)
		m:SetAttribute("Placeholder", true)
	end
	m.Parent = parent
end

return function(start: Vector3): string
	local kit = ServerStorage:FindFirstChild("CityKit")
	assert(kit, "ServerStorage.CityKit is missing (run ImportCityKit first)")
	local old = Workspace:FindFirstChild("SeaFrontSlice")
	if old then old:Destroy() end
	local root = Instance.new("Folder")
	root.Name = "SeaFrontSlice"
	root:SetAttribute("Note", "Grey-box of the fort-to-showroom slice, map plan draft 1. Placeholder_* blocks wait for approved models.")
	local folders: { [string]: Folder } = {}
	for _, n in { "Road", "Promenade", "City", "Props", "Joints", "Edge", "Landmarks", "Placeholders", "Sea" } do
		local f = Instance.new("Folder")
		f.Name = n
		f.Parent = root
		folders[n] = f
	end
	root.Parent = Workspace

	local pos = start
	local h = 0
	local i = 0
	local minZ, maxZ = start.Z, start.Z
	local lastCity = true
	for _, seg in SEGMENTS do
		for _ = 1, seg.n do
			i += 1
			local thisCity = not RAML_PIECES[i] and not SHOWROOM_PIECES[i] and i ~= FUEL_PIECE
			if i > 1 and seg.turn ~= 0 then
				local delta = seg.turn
				local j = frame(pos, h + delta / 2)
				local jf = folders.Joints
				filler(jf, "Asphalt", j, delta, -RoadSpec.ASPHALT, RoadSpec.ASPHALT, -0.8, -0.03, ASPHALT)
				filler(jf, "Promenade", j, delta, -56.4, -RoadSpec.KERB, -0.8, 0.57, PAVING)
				filler(jf, "SeaWall", j, delta, -56.8, -54.0, -12, 2.9, STONE)
				filler(jf, "Sidewalk", j, delta, RoadSpec.KERB, RoadSpec.SIDEWALK_OUTER, -0.8, 0.57, PAVING)
				if lastCity and thisCity then filler(jf, "Facade", j, delta, 48.6, 90, 0, 60, WALL) end
				if i == STATION_JOINT and kit:FindFirstChild("L05_RamlStation") then
					-- straight across the bend, front at x 70, back at 93 just in front of the backdrop; raised to the
					-- square's paving so the doors start at its surface
					put(kit, "L05_RamlStation", j * CFrame.new(70, 0.6, 0) * CFrame.Angles(0, math.rad(90), 0), folders.Landmarks)
					-- the square is on the outside of the bend: close the wedge between its two pieces (people fell through it)
					filler(jf, "Plaza", j, delta, 48.4, 72, -0.8, 0.57, PAVING)
				end
				h += delta
			end
			local d = Vector3.new(math.cos(math.rad(h)), 0, math.sin(math.rad(h)))
			-- every other piece sits 0.02 higher, so overlapping flat surfaces on a bend never flicker
			local cf = frame(pos + d * (PIECE / 2), h) * CFrame.new(0, if i % 2 == 0 then 0.02 else 0, 0)
			local road = put(kit, "K01_RoadPiece", cf, folders.Road)
			road:SetAttribute("Index", i) -- the taxi game finds spots by piece number (TaxiService)
			local prom = put(kit, "K02_Promenade", cf * CFrame.new(RoadSpec.PROMENADE_PIVOT, 0, 0), folders.Promenade)
			put(kit, "K07_Sidewalk", cf * CFrame.new(RoadSpec.SIDEWALK_PIVOT, 0, 0), folders.City)
			block(folders.Edge, "Backdrop", Vector3.new(4, 100, 72), cf * CFrame.new(96, 50, 0), BACKDROP)
			if thisCity then
				put(kit, "K03_Apartment", cf * CFrame.new(68.4, 0, 0) * CFrame.Angles(0, math.rad(90), 0), folders.City)
			end
			put(kit, "K05_Palm", cf * CFrame.new(RoadSpec.PALM, 0.6, -20), folders.Props)
			if i % 2 == 1 then put(kit, "K04_Lamp", cf * CFrame.new(0, 0.56, 0), folders.Props) end
			if i % 2 == 0 then put(kit, "K06_Bench", cf * CFrame.new(-46.4, 0.66, 8) * CFrame.Angles(0, math.rad(90), 0), folders.Props) end

			local ph = folders.Placeholders
			if i == FORT_PIECE then
				if kit:FindFirstChild("L01_Fort") and kit:FindFirstChild("L02_Causeway") then
					-- open the sea wall here: the causeway (61.6 wide) leaves from the promenade's sea edge (local x -54.4)
					for _, n in { "Wall", "Cap", "Railing" } do
						local p = prom:FindFirstChild(n)
						if p then p:Destroy() end
					end
					local turn = CFrame.Angles(0, math.rad(90), 0) -- model -Z (causeway run, fort's back) points out to sea
					put(kit, "L02_Causeway", cf * CFrame.new(-54.4, 0, 0) * turn, folders.Landmarks)
					-- the gate sits at the causeway's far end, 0.6 up so its threshold meets the deck
					put(kit, "L01_Fort", cf * CFrame.new(-254.4, 0.6, 0) * turn, folders.Landmarks)
				else
					block(ph, "Placeholder_FortCauseway", Vector3.new(200, 12.6, 40), cf * CFrame.new(-157, -5.7, 0), STONE)
					block(ph, "Placeholder_Fort", Vector3.new(120, 40, 120), cf * CFrame.new(-317, 20, 0), Color3.fromRGB(205, 185, 140))
				end
			end
			if RAML_PIECES[i] then
				if kit:FindFirstChild("L05_RamlStation") and kit:FindFirstChild("L06_Plaza") then
					put(kit, "L06_Plaza", cf * CFrame.new(60.2, 0, 0), folders.Landmarks)
					-- one palm toward each end of the square (a piece runs toward its local -Z, so piece 20's far end is -Z)
					put(kit, "K05_Palm", cf * CFrame.new(53, 0.6, if i == 20 then 20 else -20), folders.Props)
				else
					block(ph, "Placeholder_RamlSquare", Vector3.new(43.6, 0.6, 64), cf * CFrame.new(70.2, 0.3, 0), PAVING)
					if i == 20 then block(ph, "Placeholder_ClockTower", Vector3.new(8, 48, 8), cf * CFrame.new(72, 24.6, 32), GREY) end
				end
			end
			if BUS_STOPS[i] and kit:FindFirstChild("L07_BusStop") then
				-- on the city sidewalk, facing the road; its roof stops just short of the kerb
				put(kit, "L07_BusStop", cf * CFrame.new(RoadSpec.BUS_STOP, 0.6, 0) * CFrame.Angles(0, math.rad(90), 0), folders.Props)
			end
			local turn = CFrame.Angles(0, math.rad(90), 0) -- models face their -Z: this turns that toward the road
			if SHOWROOM_PIECES[i] and kit:FindFirstChild("L08_Showroom") then
				-- one 32 m model, its middle on the joint between 41 and 42 (piece 41's far end is its local -Z)
				if i == 41 then put(kit, "L08_Showroom", cf * CFrame.new(48.6, 0, -32) * turn, folders.Landmarks) end
			elseif SHOWROOM_PIECES[i] then
				block(ph, "Placeholder_Showroom", Vector3.new(40, 30, 64), cf * CFrame.new(70, 15, 0), Color3.fromRGB(150, 170, 185))
			end
			if ADS[i] and thisCity and kit:FindFirstChild("L10_Billboard") then
				-- on the apartment's roof deck (62.6 up), 3 m back from its front
				local b = put(kit, "L10_Billboard", cf * CFrame.new(56.4, 62.6, 0) * turn, folders.Props)
				ad(b, ADS[i])
			end
			if i == FUEL_PIECE and kit:FindFirstChild("L09_FuelStation") then
				put(kit, "L09_FuelStation", cf * CFrame.new(48.4, 0, 0) * turn, folders.Landmarks)
			elseif i == FUEL_PIECE then
				block(ph, "Placeholder_FuelForecourt", Vector3.new(43.6, 0.6, 64), cf * CFrame.new(70.2, 0.3, 0), Color3.fromRGB(120, 122, 126))
				block(ph, "Placeholder_FuelCanopy", Vector3.new(28, 2, 44), cf * CFrame.new(66, 16, 0), GREY)
				for _, dz in { -18, 18 } do
					block(ph, "Placeholder_FuelPillar", Vector3.new(1.5, 15, 1.5), cf * CFrame.new(66, 7.5, dz), GREY)
				end
			end
			lastCity = thisCity
			minZ = math.min(minZ, pos.Z)
			maxZ = math.max(maxZ, pos.Z)
			pos += d * PIECE
			task.wait()
		end
	end
	-- tunnels at both ends
	tunnel(folders.Edge, "TunnelWest", frame(start, 180), -1, kit)
	tunnel(folders.Edge, "TunnelEast", frame(pos, h), 1, kit)
	-- open sea to the horizon: tiles (a part is at most 2048 studs), from just south of the bay to far north
	local tile = 2048
	local x0 = start.X - 3 * tile
	for ix = 0, 6 + math.ceil((pos.X - start.X) / tile) do
		for iz = 0, 2 do
			block(folders.Sea, "Sea", Vector3.new(tile, 1, tile), CFrame.new(x0 + ix * tile, -1.7, maxZ + 40 - tile / 2 - iz * tile), SEA, false)
		end
	end
	return string.format("%d pieces, %.0f studs of road, end at (%.0f, %.0f) heading %.0f, bay dips %.0f studs", i, i * PIECE, pos.X, pos.Z, h, maxZ - minZ)
end
