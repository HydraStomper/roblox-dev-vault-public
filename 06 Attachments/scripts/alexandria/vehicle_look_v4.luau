--!strict
-- Alexandria visual overhaul (2026-11-19): modern look on a rigged vehicle, run in Studio edit (execute_luau).
-- Swaps rims and tyres for the shared wheel set (asset 116712247032671, built by alexandria_wheels_v4.py) and gives
-- every part a material role: glossy paint and trim via SurfaceAppearance, Neon lamps, Glass glass.
-- Part names, Sizes, CFrames, welds and springs are kept, so VehicleSim, PaintService and the showroom keep working.
-- Roblox ignores Roughness/Metalness maps unless the SurfaceAppearance has a ColorMap, and a ColorMap hides the part's
-- Color. So every SA gets a white ColorMap tinted by SA.Color = part Color, and a PaintSync script in the model copies
-- later Color changes (PaintService paints) into SA.Color.
-- Usage: paste, then call look(model, bike, trims) for each copy, ONE vehicle per execute_luau call (Studio drops on long runs).

local IS = game:GetService("InsertService")
local WHEELS = 116712247032671 -- chunky 5-spoke set (2026-11-20)
local SALOON_TRIMS = 107024821339985 -- unbevelled CheckBand, Flares, Chrome (alexandria_saloon_trims_v4.py)
local TEX = { -- uniform 64 px maps (06 Attachments/alexandria/vehicle_pbr), image ids
	r018 = "rbxassetid://123994768578693", r025 = "rbxassetid://99473522121189", r040 = "rbxassetid://82373734636732",
	r090 = "rbxassetid://70585811922780", m000 = "rbxassetid://132269684311549", m020 = "rbxassetid://72882480881688",
	m100 = "rbxassetid://135367270142333", r008 = "rbxassetid://120308292605030",
	white = "rbxassetid://97262955336207", -- ColorMap
}
local ROLE = { -- name pattern -> { roughness, metalness } or a special
	paint = { "r008", "m000" }, gloss = { "r025", "m000" }, satin = { "r040", "m000" },
	metal = { "r025", "m100" }, alloy = { "r025", "m020" }, rubber = { "r090", "m000" },
}
local function roleOf(name: string): string?
	if name:match("^Tyre") then return "rubber" end
	if name:match("^Rim") then return "alloy" end
	if name:match("Chrome") or name:match("^Bumper") then return "metal" end
	if name == "Glass" then return "glass" end
	if name == "HeadLenses" or name == "Lens" then return "lamp" end
	if name == "TailLights" or name == "Tail" then return "tail" end
	if name == "RoofSign" then return "sign" end
	if ({ Body = 1, Paint = 1, SteerPaint = 1, Pillars = 1, Mirrors = 1, SeaStripe = 1, Stripe = 1, Indicators = 1 })[name] then return "paint" end
	if ({ Roof = 1, RoofSignBase = 1 })[name] then return "gloss" end
	if ({ Flares = 1, CheckBand = 1, DoorLines = 1, Grille = 1, Dark = 1, SteerDark = 1, Trim = 1, Antenna = 1 })[name] then return "satin" end
	return nil -- seats, dash, plates, box: unchanged
end

local src = game.ServerStorage:FindFirstChild("MO_Src") and game.ServerStorage.MO_Src.Wheels or IS:LoadAsset(WHEELS)
local function mesh(n: string): MeshPart
	local m = src:FindFirstChild(n, true)
	assert(m and m:IsA("MeshPart"), "wheel set lacks " .. n)
	return m
end

local PAINT_SYNC = [[--!strict
-- PaintSync (models-overhaul, 2026-11-20): a SurfaceAppearance with a ColorMap ignores the part's Color, so copy
-- Color into SurfaceAppearance.Color, now and whenever it changes (PaintService paints part Color as before).
for _, p in script.Parent:GetDescendants() do
	if p:IsA("BasePart") then
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		if sa then
			sa.Color = p.Color
			p:GetPropertyChangedSignal("Color"):Connect(function() sa.Color = p.Color end)
		end
	end
end
]]

local function look(model: Model, bike: boolean, trims: Model?)
	-- showroom copies have no PrimaryPart; any centred part works, the side test is a product of two signs
	local hull = (model.PrimaryPart or model:FindFirstChild("Body") or model:FindFirstChild("Paint")) :: BasePart
	if trims then -- same bounding boxes, fewer triangles
		for _, t in trims:GetDescendants() do
			local p = model:FindFirstChild(t.Name)
			if t:IsA("MeshPart") and p and p:IsA("MeshPart") then
				local size, cf = p.Size, p.CFrame
				p:ApplyMesh(t); p.Size = size; p.CFrame = cf
			end
		end
	end
	for _, p in model:GetDescendants() do
		if not p:IsA("MeshPart") then continue end
		-- wheels: new mesh, same Size and CFrame (the rig's welds and the Radius attribute stay right)
		if p.Name:match("^Tyre") or p.Name:match("^Rim") then
			local size, cf = p.Size, p.CFrame
			local n
			if bike then n = if p.Name:match("^Tyre") then "BikeTyre" else "BikeRim"
			elseif p.Name:match("^Tyre") then n = "CarTyre"
			else -- the rim face looks away from the hull (the glTF import mirrors x: CarRimP faces part -X in Studio)
				local outward = hull.CFrame:VectorToObjectSpace(p.Position - hull.Position).X
				local localX = hull.CFrame:VectorToObjectSpace(p.CFrame.XVector).X
				n = if outward * localX > 0 then "CarRimN" else "CarRimP"
			end
			p:ApplyMesh(mesh(n)); p.Size = size; p.CFrame = cf
		end
		local role = roleOf(p.Name)
		local old = p:FindFirstChildOfClass("SurfaceAppearance"); if old then old:Destroy() end
		if role == "glass" then
			p.Material = Enum.Material.Glass; p.Transparency = 0.2; p.Color = Color3.fromRGB(32, 44, 54)
		elseif role == "lamp" then
			p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(255, 244, 214)
		elseif role == "tail" then
			p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(190, 18, 14)
		elseif role == "sign" then
			p.Material = Enum.Material.Neon
		elseif role then
			local r = ROLE[role]
			local sa = Instance.new("SurfaceAppearance")
			sa.RoughnessMap = TEX[r[1]]; sa.MetalnessMap = TEX[r[2]]; sa.ColorMap = TEX.white
			if role == "alloy" then p.Color = Color3.fromRGB(150, 156, 165) end -- mid silver: spokes read even under soft light
			sa.Color = p.Color
			sa.Parent = p
		end
	end
	if not model:FindFirstChild("PaintSync") then
		local s = Instance.new("Script")
		s.Name = "PaintSync"
		s.Source = PAINT_SYNC
		s.Parent = model
	end
end

return { look = look, trims = function() return game.ServerStorage:FindFirstChild("MO_Src") and game.ServerStorage.MO_Src.Trims or IS:LoadAsset(SALOON_TRIMS) end }
