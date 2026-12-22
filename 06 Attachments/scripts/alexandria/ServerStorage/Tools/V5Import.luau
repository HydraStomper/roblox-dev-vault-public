--!strict
-- V5Import (models overhaul, 2026-11-22): puts the chunky v5 look on one copy of a vehicle, in Studio edit.
-- Meshes come from the uploaded v5 GLB (cars 86851552574237, bikes 80190114037358, parts "<ID>_<Group>") and the shared
-- wheel set (120554064708263). Data per vehicle (from alexandria_v5_export.py): ref = Blender centre of the CURRENT
-- Paint part; g[group] = { c = v5 centre, d = v5 size (metres), rgb = factory colour }.
-- Blender (x, y, z) metres -> hull-local (4x, 4z, -4y) studs; every visual part is the hull turned 180 deg about Y.
-- Each part keeps its name, so VehicleSim, PaintService and the showroom work unchanged. New parts (Board, Stripe, ...)
-- are Massless, CanCollide/CanQuery/CanTouch false, welded like the other trims, and not in PaintConfig.PARTS.
-- recolour = true for factory copies (Taxis, Bikes, TestVehicles, TaxiModels); traffic, parked and Gold keep their colours.
-- Usage: require(game.ServerStorage.Tools.V5Import:Clone())(model, vid, data, src, wheels, recolour) -> report string

local TEX = { -- uniform 64 px maps (same as vehicle_look_v4)
	r008 = "rbxassetid://120308292605030", r025 = "rbxassetid://99473522121189", r040 = "rbxassetid://82373734636732",
	r090 = "rbxassetid://70585811922780", m000 = "rbxassetid://132269684311549", m020 = "rbxassetid://72882480881688",
	m100 = "rbxassetid://135367270142333", white = "rbxassetid://97262955336207",
}
local ROLE = { paint = { "r008", "m000" }, gloss = { "r025", "m000" }, satin = { "r040", "m000" },
	metal = { "r025", "m100" }, alloy = { "r025", "m020" }, rubber = { "r090", "m000" } }
local function roleOf(name: string): string?
	if name:match("^Tyre") then return "rubber" end
	if name:match("^Rim") then return "alloy" end
	if name == "Chrome" then return "metal" end
	if name == "Glass" then return "glass" end
	if name == "Lens" then return "lamp" end
	if name == "Tail" then return "tail" end
	if ({ Paint = 1, SteerPaint = 1, Stripe = 1, Indicators = 1, Bumper = 1, Box = 1 })[name] then return "paint" end
	if name == "Roof" then return "gloss" end
	if ({ Dark = 1, SteerDark = 1, Trim = 1, LiveryBand = 1 })[name] then return "satin" end
	return nil -- seats, plates, board, livery sign: plain
end
local PAINT_SYNC = [[--!strict
-- PaintSync (models-overhaul): a SurfaceAppearance with a ColorMap ignores the part's Color, so copy Color into
-- SurfaceAppearance.Color, now and whenever it changes (PaintService paints part Color as before).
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

local function m2s(v: { number }): Vector3 return Vector3.new(4 * v[1], 4 * v[3], -4 * v[2]) end

return function(model: Model, vid: string, data: any, src: Instance, wheels: Instance, recolour: boolean): string
	local ref = (model:FindFirstChild("Paint") or model:FindFirstChild("Body")) :: BasePart
	assert(ref and ref:IsA("BasePart"), model:GetFullName() .. " has no Paint part")
	local hull = model:FindFirstChild("Hull") :: BasePart?
	local turn = CFrame.Angles(0, math.pi, 0)
	local frame = ref.CFrame * turn -- hull orientation, origin at the current Paint centre
	local origin = frame * CFrame.new(-m2s(data.ref)) -- Blender origin in this copy
	local bike = vid:sub(1, 1) == "B"
	local n, made = 0, {}
	for grp, g in data.g do
		local p = model:FindFirstChild(grp) :: BasePart?
		local isWheel = grp:match("^Tyre") or grp:match("^Rim")
		local mesh: MeshPart
		if isWheel and not (vid == "C11" and grp:match("^Tyre")) then
			if not p then continue end
			local name
			if bike then name = if grp:match("^Tyre") then (if vid == "B06" or vid == "B07" then "BikeTyreKnobby" else "BikeTyre") else "BikeRim"
			elseif grp:match("^Tyre") then name = "CarTyre"
			else -- the rim face looks away from the car (glTF import mirrors x: CarRimP faces part -X)
				local outward = frame:VectorToObjectSpace(p.Position - frame.Position).X
				local localX = frame:VectorToObjectSpace(p.CFrame.XVector).X
				name = if outward * localX > 0 then "CarRimN" else "CarRimP"
			end
			mesh = wheels:FindFirstChild(name, true) :: MeshPart
		else
			mesh = src:FindFirstChild(vid .. "_" .. grp, true) :: MeshPart
		end
		assert(mesh and mesh:IsA("MeshPart"), "no mesh for " .. vid .. " " .. grp)
		if not p then -- a new trim part
			local q = Instance.new("MeshPart")
			q.Name = grp; q.Massless = true; q.CanCollide = false; q.CanQuery = false; q.CanTouch = false
			q.Anchored = ref.Anchored; q.Material = Enum.Material.SmoothPlastic; q.Color = Color3.fromRGB(g.rgb[1], g.rgb[2], g.rgb[3])
			q.CFrame = ref.CFrame; q.Parent = model; p = q
			table.insert(made, grp)
		end
		local part = p :: MeshPart
		local welds = {}
		for _, w in model:GetDescendants() do
			if w:IsA("WeldConstraint") and (w.Part0 == part or w.Part1 == part) and w.Enabled then w.Enabled = false; table.insert(welds, w) end
		end
		local keep = part.CFrame
		part:ApplyMesh(mesh)
		part.Size = Vector3.new(4 * g.d[1], 4 * g.d[3], 4 * g.d[2])
		part.CFrame = if isWheel then keep else (origin * CFrame.new(m2s(g.c))) * turn
		for _, w in welds do w.Enabled = true end
		if table.find(made, grp) and hull then
			local w = Instance.new("WeldConstraint"); w.Part0 = hull; w.Part1 = part; w.Parent = part
		end
		if recolour and not isWheel then
			part.Color = Color3.fromRGB(g.rgb[1], g.rgb[2], g.rgb[3])
			for _, a in { "FactoryColor", "FactoryMat", "FactoryRefl" } do part:SetAttribute(a, nil) end
		end
		-- material role: glossy SurfaceAppearance (white ColorMap tinted by Color), Neon lamps, Glass glass
		local role = roleOf(grp)
		local old = part:FindFirstChildOfClass("SurfaceAppearance"); if old then old:Destroy() end
		if role == "glass" then
			part.Material = Enum.Material.Glass; part.Transparency = 0.2; part.Color = Color3.fromRGB(32, 44, 54)
		elseif role == "lamp" then
			part.Material = Enum.Material.Neon; part.Color = Color3.fromRGB(255, 244, 214)
		elseif role == "tail" then
			part.Material = Enum.Material.Neon; part.Color = Color3.fromRGB(190, 18, 14)
		elseif role then
			local r = ROLE[role]
			if role == "alloy" then part.Color = Color3.fromRGB(226, 229, 235) end -- chrome-white rims: spokes read on a phone
			if role == "rubber" then part.Color = Color3.fromRGB(30, 30, 33) end
			part.Material = Enum.Material.SmoothPlastic
			local sa = Instance.new("SurfaceAppearance")
			sa.RoughnessMap = TEX[r[1]]; sa.MetalnessMap = TEX[r[2]]; sa.ColorMap = TEX.white; sa.Color = part.Color
			sa.Parent = part
		end
		n += 1
	end
	if not model:FindFirstChild("PaintSync") then
		local s = Instance.new("Script"); s.Name = "PaintSync"; s.Source = PAINT_SYNC; s.Parent = model
	end
	model:SetAttribute("LookV5", true)
	return string.format("%s %s: %d parts%s", model:GetFullName(), vid, n, if #made > 0 then " (new: " .. table.concat(made, ",") .. ")" else "")
end
