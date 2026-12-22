--!strict
-- BakeCityMap (edit-time tool): writes ReplicatedStorage.Shared.CityMapData, everything the full-screen map draws
-- (CityMapController). Phones stream the city in, so the client cannot read far roads at play time; this bakes them.
--   roads: every road surface (parts named Asphalt or Deck) as a rectangle { x, z, w, l, r } (centre, width across,
--          length along, turn in degrees about Y), rounded to whole studs.
--   land: one big block from just behind the bay's deepest point inland, a short strip from every sea road piece to it
--         (short, so the bay's fan of strips leaves no gaps), and the sea platforms (CityLandmarks *_Platform).
--   places: { name, x, z, kind } kind = "sight" (landmarks), "stop" (taxi stops), "area" (district names).
--   bounds: { x0, z0, x1, z1 } of everything.
-- Run again after any change to the map (districts, canal road, landmarks, tram road), then save.
-- Command bar: print(require(game.ServerStorage.Tools.BakeCityMap:Clone())())
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- landmark models -> the name on the map
local SIGHTS: { [string]: string } = {
	L01_Fort = "The Fort", L05_RamlStation = "Raml Station", L08_Showroom = "Taxi Showroom", L09_FuelStation = "Fuel Station",
	L12_Library = "Library on the Sea", L13_BigSquare = "Big Square", L14_RailwayStation = "Main Station", L15_Stadium = "Stadium",
	L16_SidiGaberStation = "Sidi Gaber Station", L18_TowerHotel = "Sea Tower Hotel", L19_PalaceGate = "Palace Gardens",
	L20_Mall = "Sea Breeze Mall", L21_SportsClub = "Sports Club", L22_MemorialPark = "Memorial Park",
}
local AREAS: { [string]: string } = {
	District_B = "DOWNTOWN", District_C = "SHATBY", District_D = "SIDI GABER", District_E = "SAN STEFANO", District_R = "RAML",
}

local function r1(n: number): number return math.floor(n + 0.5) end

return function(): string
	local roads: { string } = {}
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	local function grow(x: number, z: number)
		x0 = math.min(x0, x); x1 = math.max(x1, x); z0 = math.min(z0, z); z1 = math.max(z1, z)
	end
	local seen: { [string]: boolean } = {}
	for _, d in Workspace:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "Asphalt" or d.Name == "Deck") and d.Transparency < 1 then
			local cf = d.CFrame
			-- the long side lies along the part's X or Z; the map rectangle is width across, length along
			local alongX = d.Size.X >= d.Size.Z
			local l = if alongX then d.Size.X else d.Size.Z
			local w = if alongX then d.Size.Z else d.Size.X
			local dir = if alongX then cf.RightVector else cf.LookVector
			local r = math.deg(math.atan2(dir.Z, dir.X)) -- turn of the length axis from +X, toward +Z (screen down)
			local key = r1(cf.X) .. "," .. r1(cf.Z)
			if seen[key] then continue end
			seen[key] = true
			table.insert(roads, string.format("{%d,%d,%d,%d,%d}", r1(cf.X), r1(cf.Z), math.max(r1(w), 4), math.max(r1(l), 4), r1(r)))
			grow(cf.X, cf.Z)
		end
	end
	-- land: a strip inland from every sea road piece, and the platforms
	local land: { string } = {}
	local slice = Workspace:FindFirstChild("SeaFrontSlice")
	local deepest, deepestX = -math.huge, 0 -- the sea road's largest z (the bay's bottom) and its x
	if slice and slice:FindFirstChild("Road") then
		for _, m in (slice :: any).Road:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("Index") then
				local cf = m:GetPivot()
				if cf.Z > deepest then deepest, deepestX = cf.Z, cf.X end
				-- local +X is inland: a strip from 40 studs to the sea side (the promenade) to 400 inland
				local c = cf * Vector3.new(180, 0, 0)
				local r = math.deg(math.atan2(cf.RightVector.Z, cf.RightVector.X))
				table.insert(land, string.format("{%d,%d,%d,%d,%d}", r1(c.X), r1(c.Z), 70, 440, r1(r)))
			end
		end
	end
	local sights = Workspace:FindFirstChild("CityLandmarks")
	if sights then
		for _, m in sights:GetChildren() do
			if m:IsA("Model") and m.Name:match("_Platform$") then
				local g = m:FindFirstChild("Ground") :: BasePart?
				if g then
					local r = math.deg(math.atan2(g.CFrame.RightVector.Z, g.CFrame.RightVector.X))
					table.insert(land, string.format("{%d,%d,%d,%d,%d}", r1(g.Position.X), r1(g.Position.Z), r1(g.Size.Z), r1(g.Size.X), r1(r)))
					grow(g.Position.X, g.Position.Z)
				end
			end
		end
	end
	-- places
	local places: { string } = {}
	local function place(name: string, p: Vector3, kind: string)
		table.insert(places, string.format("{%q,%d,%d,%q}", name, r1(p.X), r1(p.Z), kind))
	end
	for _, d in Workspace:GetDescendants() do
		if d:IsA("Model") and SIGHTS[d.Name] then
			local cf, size = d:GetBoundingBox()
			_ = size
			place(SIGHTS[d.Name], cf.Position, "sight")
		end
	end
	local stopNames: { [string]: boolean } = {}
	for _, n in SIGHTS do stopNames[n] = true end -- a sight's own taxi stop is not listed twice
	for _, d in Workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "TaxiStop" then
			local n = d:GetAttribute("PlaceName")
			if typeof(n) == "string" and not stopNames[n] then
				stopNames[n] = true
				place(n, d.Position, "stop")
			end
		end
	end
	-- the sea road's own drop-off places (TaxiConfig.PLACES, by piece)
	local ok, TaxiConfig = pcall(function() return require((ReplicatedStorage :: any).Shared.TaxiConfig:Clone()) end)
	if ok and slice then
		local pieces: { [number]: CFrame } = {}
		for _, m in (slice :: any).Road:GetChildren() do
			local i = m:GetAttribute("Index")
			if m:IsA("Model") and typeof(i) == "number" then pieces[i] = m:GetPivot() end
		end
		for _, pl in TaxiConfig.PLACES do
			local cf = pieces[pl.piece]
			if cf and not stopNames[pl.name] then
				stopNames[pl.name] = true
				place(pl.name, (cf * CFrame.new(if pl.side == "city" then 22 else -22, 0, pl.z)).Position, "stop")
			end
		end
	end
	for folder, name in AREAS do
		local f = Workspace:FindFirstChild(folder)
		if f then
			local sx, sz, n = 0, 0, 0
			for _, s in f:GetDescendants() do
				if s:IsA("Model") and s.Name:match("^Junction_") then
					local p = s:GetPivot().Position
					sx += p.X; sz += p.Z; n += 1
				end
			end
			if n > 0 then place(name, Vector3.new(sx / n, 0, sz / n), "area") end
		end
	end
	place("MEDITERRANEAN SEA", Vector3.new(deepestX, 0, deepest - 170), "sea") -- in the middle of the bay
	-- the big land block: from 60 behind the bay's bottom far past the south and both ends (the map shows land, not sea,
	-- wherever the view goes beyond the city)
	if deepest > -math.huge then
		local top, bottom = deepest + 60, z1 + 4000
		table.insert(land, 1, string.format("{%d,%d,%d,%d,%d}", r1((x0 + x1) / 2), r1((top + bottom) / 2), r1(bottom - top), r1(x1 - x0 + 8000), 0))
	end

	local src = table.concat({
		"--!strict",
		"-- CityMapData: baked by ServerStorage.Tools.BakeCityMap for CityMapController (the full-screen map). Do not edit by hand.",
		"-- roads/land: { x, z, width, length, turn degrees }; places: { name, x, z, kind }",
		"return {",
		string.format("\tbounds = { %d, %d, %d, %d },", r1(x0) - 120, r1(z0) - 260, r1(x1) + 120, r1(z1) + 120),
		"\troads = {" .. table.concat(roads, ",") .. "},",
		"\tland = {" .. table.concat(land, ",") .. "},",
		"\tplaces = {" .. table.concat(places, ",") .. "},",
		"}",
		"",
	}, "\n")
	local shared = ReplicatedStorage:FindFirstChild("Shared") :: Instance
	local data = shared:FindFirstChild("CityMapData") or Instance.new("ModuleScript")
	data.Name = "CityMapData"
	;(data :: ModuleScript).Source = src
	data.Parent = shared
	return string.format("CityMapData: %d road pieces, %d land strips, %d places, %d characters", #roads, #land, #places, #src)
end
