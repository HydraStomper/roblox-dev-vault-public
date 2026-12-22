--!nonstrict
-- LibraryBuilder (EDIT-TIME TOOL, 2026-11-19): turns the owner's Workspace.MLS_Library weapons, shields and
-- ranged models into hand-ready skins in ReplicatedStorage.WeaponKit.Swords/<skin name> (names and types from
-- Shared/Swords), plus projectile models in WeaponKit.Projectiles.
--   The library models stand upright (head up) with their front toward +Z; crossbows lie flat pointing +Z.
--   Each skin gets the WeaponMount grip convention: an Attachment "Grip" (+Y to the tip / the shot, -Z = the
--   leading edge or the front), TrailBase / TrailTip, and per kind: ArrowRest + Nock (bows), Muzzle (crossbows),
--   Face (shields). The model is scaled to its type's size and the grip moved to the origin.
--   Grips: poles and hafted weapons at a part of their length from the butt, on the shaft (the shaft's middle is
--   read from the mesh: the lowest quarter of its points); daggers from the guard (first wide slice); bows at the
--   middle of the riser (the string is on +X); crossbows under the stock; shields behind the middle of the face.
--   Rarity add-ons (Workspace.MLS_Library.Rarity) are gold pieces made to sit on a base weapon; OVERLAY says where
--   (found by fitting the add-on's mesh points onto the base mesh, mean gap about 0.1 stud).
-- Run: require(ServerStorage.WeaponKitSource.LibraryBuilder).Build()
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = {}

-- skin name -> how to make it. kind: pole | haft | blade | bow | xbow | shield | copy
--   src = folder/model in MLS_Library, len = size along the weapon (studs), at = grip as a part of the length from the
--   butt, edge = which world side the blade faces (+1 = +X, -1 = -X), over = rarity add-on.
B.SKINS = {
	-- spears (one hand)
	["Iron Spear"] = { kind = "pole", src = "Weapons2/Spear", len = 7.2, at = 0.3 },
	["Gilded Spear"] = { kind = "pole", src = "Weapons2/Spear", len = 7.2, at = 0.3, over = "SpearRare" },
	["Crowned Spear"] = { kind = "pole", src = "Weapons2/Spear", len = 7.2, at = 0.3, over = "SpearEpic" },
	["Legend Spear"] = { kind = "pole", src = "Weapons2/Spear", len = 7.2, at = 0.3, over = "SpearLegendary" },
	["Trident"] = { kind = "pole", src = "Weapons2/Trident", len = 7.2, at = 0.3 },
	["Lance"] = { kind = "pole", src = "Weapons3/Lance", len = 7.4, at = 0.1 },
	-- two-handed polearms
	["Halberd"] = { kind = "pole", src = "Weapons2/Halberd", len = 7.6, at = 0.28, edge = 1 },
	["Glaive"] = { kind = "pole", src = "Weapons3/Glaive", len = 7.6, at = 0.28 },
	["Bardiche"] = { kind = "pole", src = "Weapons3/Bardiche", len = 7.4, at = 0.28, edge = 1 },
	["Pike"] = { kind = "pole", src = "Weapons3/Pike", len = 9.6, at = 0.22 },
	["Quarterstaff"] = { kind = "pole", src = "Weapons3/Quarterstaff", len = 6.4, at = 0.36 },
	["Great Hammer"] = { kind = "haft", src = "Weapons3/GreatHammer", len = 6.2, at = 0.14 },
	["Battle Axe"] = { kind = "haft", src = "Axes/BattleAxe", len = 6.2, at = 0.14, edge = 1 },
	["War Scythe"] = { kind = "pole", src = "Weapons3/WarScythe", len = 6.0, at = 0.42, edge = 1 },
	-- one-handed hafted
	["Iron Mace"] = { kind = "haft", src = "Weapons2/Mace", len = 3.9, at = 0.13 },
	["Gilded Mace"] = { kind = "haft", src = "Weapons2/Mace", len = 3.9, at = 0.13, over = "MaceRare" },
	["Crowned Mace"] = { kind = "haft", src = "Weapons2/Mace", len = 3.9, at = 0.13, over = "MaceEpic" },
	["Legend Mace"] = { kind = "haft", src = "Weapons2/Mace", len = 3.9, at = 0.13, over = "MaceLegendary" },
	["Morning Star"] = { kind = "haft", src = "Weapons3/MorningStar", len = 4.0, at = 0.12 },
	["Spiked Club"] = { kind = "haft", src = "Weapons3/SpikedClub", len = 3.6, at = 0.14 },
	["War Hammer"] = { kind = "haft", src = "Weapons3/WarHammer", len = 4.0, at = 0.12 },
	["Flail"] = { kind = "haft", src = "Weapons3/Flail", len = 3.4, at = 0.1 },
	["Double Axe"] = { kind = "haft", src = "Axes/DoubleAxe", len = 4.6, at = 0.14 },
	-- daggers
	["Steel Dagger"] = { kind = "blade", src = "Weapons2/Dagger", len = 2.5 },
	["Gilded Dagger"] = { kind = "blade", src = "Weapons2/Dagger", len = 2.5, over = "DaggerRare" },
	["Horned Dagger"] = { kind = "blade", src = "Weapons2/Dagger", len = 2.5, over = "DaggerEpic" },
	["Legend Dagger"] = { kind = "blade", src = "Weapons2/Dagger", len = 2.5, over = "DaggerLegendary" },
	-- thrown
	["Throwing Knives"] = { kind = "haft", src = "Ranged/ThrowingKnives", len = 1.9, at = 0.12 },
	["Twin Daggers"] = { kind = "haft", src = "Weapons2/TwinDaggers", len = 1.9, at = 0.12 },
	["Throwing Axes"] = { kind = "haft", src = "Ranged/ThrowingAxes", len = 2.2, at = 0.12 },
	["Javelin"] = { kind = "pole", src = "Ranged/Javelin", len = 6.4, at = 0.42 },
	-- bows
	["Shortbow"] = { kind = "bow", src = "Ranged/Shortbow", len = 4.3 },
	["Gilded Bow"] = { kind = "bow", src = "Ranged/Shortbow", len = 4.3, over = "ShortbowRare" },
	["Horned Bow"] = { kind = "bow", src = "Ranged/Shortbow", len = 4.3, over = "ShortbowEpic" },
	["Recurve Bow"] = { kind = "bow", src = "Ranged/RecurveBow", len = 4.5 },
	["Longbow"] = { kind = "bow", src = "Ranged/Longbow", len = 6.0 },
	["Legend Bow"] = { kind = "bow", src = "Ranged/LegendBow", len = 5.6 },
	-- crossbows (len = along the stock)
	["Crossbow"] = { kind = "xbow", src = "Ranged/Crossbow", len = 3.0, at = 0.3 },
	["Gilded Crossbow"] = { kind = "xbow", src = "Ranged/Crossbow", len = 3.0, at = 0.3, over = "CrossbowRare" },
	["Crowned Crossbow"] = { kind = "xbow", src = "Ranged/Crossbow", len = 3.0, at = 0.3, over = "CrossbowEpic" },
	["Royal Crossbow"] = { kind = "xbow", src = "Weapons2/RoyalCrossbow", len = 3.2, at = 0.3 },
	["Repeater"] = { kind = "xbow", src = "Weapons2/RepeatingCrossbow", len = 3.2, at = 0.3 },
	["Heavy Crossbow"] = { kind = "xbow", src = "Ranged/HeavyCrossbow", len = 3.8, at = 0.3 },
	["Hand Crossbow"] = { kind = "xbow", src = "Weapons2/HandCrossbow", len = 1.9, at = 0.25, low = true },
	-- shields (len = height)
	["Round Shield"] = { kind = "shield", src = "Gear/RoundShield", len = 3.3 },
	["Kite Shield"] = { kind = "shield", src = "Gear/KiteShield", len = 3.8 },
	["Heater Shield"] = { kind = "shield", src = "Shields2/HeaterShield", len = 3.6 },
	["Hex Shield"] = { kind = "shield", src = "Shields2/HexShield", len = 3.7 },
	["Oval Shield"] = { kind = "shield", src = "Shields2/OvalShield", len = 3.8 },
	["Horned Shield"] = { kind = "shield", src = "Shields2/HornedShield", len = 3.7 },
	["Spiked Shield"] = { kind = "shield", src = "Shields2/SpikedShield", len = 3.4 },
	["Buckler"] = { kind = "shield", src = "Gear/Buckler", len = 2.2 },
	["Tower Shield"] = { kind = "shield", src = "Gear/TowerShield", len = 5.0 },
	["Crest Shield"] = { kind = "shield", src = "Gear/CrestShield", len = 4.3 },
	-- the owner's ice weapons become the Axe and Dagger defaults
	["Ice Axe"] = { kind = "copy", src = "Models/Axe" },
	["Ice Dagger"] = { kind = "copy", src = "Models/Dagger" },
}

-- add-on -> where its centre sits in the base mesh's part space (library size)
B.OVERLAY = {
	CrossbowEpic = Vector3.new(-0.014, -0.018, 0.071),
	CrossbowRare = Vector3.new(-0.010, 0.087, -0.264),
	DaggerEpic = Vector3.new(0.008, 0.465, -0.026),
	DaggerLegendary = Vector3.new(-0.031, 0.417, -0.001),
	DaggerRare = Vector3.new(-0.001, 0.013, -0.001),
	MaceEpic = Vector3.new(-0.068, -0.659, 0.015),
	MaceLegendary = Vector3.new(-0.006, -0.277, -0.022),
	MaceRare = Vector3.new(0.031, -0.816, 0.000), -- fitted later (its mesh did not load the first time)
	ShortbowEpic = Vector3.new(0.067, 0.082, -0.016),
	ShortbowRare = Vector3.new(0.069, 0.285, -0.013),
	SpearEpic = Vector3.new(0.012, -0.570, -0.009),
	SpearLegendary = Vector3.new(-0.014, -0.571, 0.004),
	SpearRare = Vector3.new(-0.026, -0.209, 0.004),
}

-- projectiles: library model, length, which way the head points in the library (+Y = up)
B.PROJECTILES = {
	Arrow = { src = "Ranged/Arrow", len = 3.0 },
	FireArrow = { src = "Ranged/FireArrow", len = 3.0 },
	Javelin = { src = "Ranged/Javelin", len = 6.0 },
	ThrowingAxe = { src = "Ranged/ThrowingAxes", len = 2.0 },
	Knife = { src = "Ranged/ThrowingKnives", len = 1.6 },
}

local function lib(path: string): Instance
	local node: Instance = workspace.MLS_Library
	for part in path:gmatch("[^/]+") do node = node:FindFirstChild(part) end
	return node
end

-- every mesh point of the model's parts, in world space
local function points(model: Instance): { Vector3 }
	local out = {}
	for _, mp in model:GetDescendants() do
		if mp:IsA("MeshPart") then
			local ok, em = pcall(function() return AssetService:CreateEditableMeshAsync(Content.fromUri(mp.MeshId)) end)
			if ok and em then
				local pts, lo, hi = {}, Vector3.one * 1e9, -Vector3.one * 1e9
				for _, v in em:GetVertices() do
					local p = em:GetPosition(v)
					table.insert(pts, p)
					lo = lo:Min(p)
					hi = hi:Max(p)
				end
				local c, k = (lo + hi) / 2, mp.Size / (hi - lo)
				for _, p in pts do table.insert(out, mp.CFrame * ((p - c) * k)) end
				em:Destroy()
			else
				-- no mesh data: the box corners will do
				for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
					table.insert(out, mp.CFrame * (mp.Size / 2 * Vector3.new(sx, sy, sz)))
				end end end
			end
		elseif mp:IsA("BasePart") then
			for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
				table.insert(out, mp.CFrame * (mp.Size / 2 * Vector3.new(sx, sy, sz)))
			end end end
		end
	end
	return out
end

local function bounds(pts: { Vector3 }): (Vector3, Vector3)
	local lo, hi = Vector3.one * 1e9, -Vector3.one * 1e9
	for _, p in pts do
		lo = lo:Min(p)
		hi = hi:Max(p)
	end
	return lo, hi
end

-- the shaft's middle (x, z): the mean of the points in the lowest quarter of the height
local function shaft(pts: { Vector3 }, lo: Vector3, hi: Vector3): (number, number)
	local sx, sz, n = 0, 0, 0
	local top = lo.Y + (hi.Y - lo.Y) * 0.25
	for _, p in pts do
		if p.Y <= top then
			sx += p.X
			sz += p.Z
			n += 1
		end
	end
	if n == 0 then return (lo.X + hi.X) / 2, (lo.Z + hi.Z) / 2 end
	return sx / n, sz / n
end

-- the guard: the first of 24 slices (from the butt) at least 40% as wide as the widest
local function guardHeight(pts: { Vector3 }, lo: Vector3, hi: Vector3): number
	local N = 24
	local w = {}
	for i = 1, N do w[i] = { 1e9, -1e9 } end
	for _, p in pts do
		local i = math.clamp(math.floor((p.Y - lo.Y) / (hi.Y - lo.Y) * N) + 1, 1, N)
		w[i][1] = math.min(w[i][1], p.X)
		w[i][2] = math.max(w[i][2], p.X)
	end
	local widest = 0
	for i = 1, N do widest = math.max(widest, w[i][2] - w[i][1]) end
	for i = 2, N do
		if w[i][2] - w[i][1] >= widest * 0.4 then return lo.Y + (i - 1) / N * (hi.Y - lo.Y) end
	end
	return lo.Y + (hi.Y - lo.Y) * 0.3
end

local function frame(pos: Vector3, x: Vector3, y: Vector3): CFrame
	return CFrame.fromMatrix(pos, x, y, x:Cross(y))
end

-- Grip (world, library position) and the weapon's length along its own Y, for one skin
local function gripOf(spec, pts: { Vector3 }): (CFrame, number, { [string]: CFrame })
	local lo, hi = bounds(pts)
	local size = hi - lo
	local extra: { [string]: CFrame } = {}
	if spec.kind == "pole" or spec.kind == "haft" or spec.kind == "blade" then
		local x, z = shaft(pts, lo, hi)
		local y
		if spec.kind == "blade" then
			local g = guardHeight(pts, lo, hi)
			y = lo.Y + (g - lo.Y) * 0.55
		else
			y = lo.Y + size.Y * spec.at
		end
		-- -Z of the grip = the leading edge: world +X when edge = 1, else world -X
		local edge = if spec.edge == 1 then Vector3.xAxis else -Vector3.xAxis
		local zAxis = -edge
		local yAxis = Vector3.yAxis
		local xAxis = yAxis:Cross(zAxis)
		local g = CFrame.fromMatrix(Vector3.new(x, y, z), xAxis, yAxis, zAxis)
		return g, size.Y, extra
	elseif spec.kind == "bow" then
		-- string on +X (tips), riser on -X (the middle bulges away from the string): grip on the riser
		local mid = (lo.Y + hi.Y) / 2
		local rx, n = 0, 0
		for _, p in pts do
			if math.abs(p.Y - mid) < size.Y * 0.06 then
				rx += p.X
				n += 1
			end
		end
		local riserX = if n > 0 then math.min(rx / n, lo.X + size.X * 0.25) else lo.X + size.X * 0.15
		local zAxis = Vector3.xAxis -- +Z of the grip = toward the string
		local yAxis = Vector3.yAxis
		local g = CFrame.fromMatrix(Vector3.new(riserX, mid, (lo.Z + hi.Z) / 2), yAxis:Cross(zAxis), yAxis, zAxis)
		local stringAt = hi.X - riserX
		extra.ArrowRest = CFrame.new(0, 0.15, -0.12)
		extra.Nock = CFrame.new(0, 0.15, stringAt)
		return g, size.Y, extra
	elseif spec.kind == "xbow" then
		-- front +Z, top +Y: grip under the stock, a part of the length from the butt
		local x = (lo.X + hi.X) / 2
		local zg = lo.Z + size.Z * spec.at
		local yg = lo.Y + size.Y * (if spec.low then 0.25 else 0.4)
		local yAxis = Vector3.zAxis -- shot direction
		local zAxis = Vector3.yAxis -- top of the crossbow
		local g = CFrame.fromMatrix(Vector3.new(x, yg, zg), yAxis:Cross(zAxis), yAxis, zAxis)
		extra.Muzzle = CFrame.new(0, hi.Z - zg, hi.Y - yg - size.Y * 0.15)
		return g, size.Z, extra
	elseif spec.kind == "shield" then
		-- face toward +Z: the grip sits behind the middle, a little toward the bottom edge (as the placeholder)
		local c = (lo + hi) / 2
		local xAxis = -Vector3.zAxis -- -X of the grip = the face
		local yAxis = Vector3.yAxis
		local zAxis = xAxis:Cross(yAxis)
		local pos = c - Vector3.zAxis * (size.Z * 0.35) - zAxis * (size.Y * 0.18)
		local g = CFrame.fromMatrix(pos, xAxis, yAxis, zAxis)
		extra.Face = g:ToObjectSpace(CFrame.fromMatrix(c + Vector3.zAxis * size.Z * 0.5, xAxis, yAxis, zAxis))
		return g, size.Y, extra
	end
	error("unknown kind " .. tostring(spec.kind))
end

local function prep(model: Model)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			p.CastShadow = false
			p.PivotOffset = CFrame.identity
		end
	end
end

-- Move every part so `frame` becomes the origin, and scale by k about it. Done by hand: Model:ScaleTo with a pivot
-- set on a model that has a PrimaryPart lost the pivot's turn (the first build lay along -Z).
local function place(m: Model, frame: CFrame, k: number)
	local inv = frame:Inverse()
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local rel = inv * p.CFrame
			p.Size *= k
			p.CFrame = CFrame.new(rel.Position * k) * rel.Rotation
		end
	end
end

-- grip-centred, scaled copy of `source` (a Model in the library), with the kit's attachments
local function make(name: string, spec, source: Model, overlay: BasePart?): Model
	local m = source:Clone()
	m.Name = name
	local main = m:FindFirstChildWhichIsA("MeshPart", true) or m:FindFirstChildWhichIsA("BasePart", true)
	m.PrimaryPart = main
	if overlay then
		local o = overlay:Clone()
		o.CFrame = main.CFrame * CFrame.new(B.OVERLAY[overlay.Name] or Vector3.zero)
		o.Name = "Rarity"
		o.Parent = m
	end
	local pts = points(source)
	local grip, length, extra = gripOf(spec, pts)
	local k = spec.len / length
	place(m, grip, k)
	local primary = m.PrimaryPart
	local function att(n: string, cf: CFrame)
		local a = Instance.new("Attachment")
		a.Name = n
		a.CFrame = primary.CFrame:ToObjectSpace(cf)
		a.Parent = primary
	end
	att("Grip", CFrame.identity)
	-- the trail runs along the top part of the weapon
	local bcf, bsize = m:GetBoundingBox()
	local top = math.max(bcf.Y + bsize.Y / 2, 0.5)
	if spec.kind == "pole" then
		att("TrailBase", CFrame.new(0, top * 0.72, 0))
		att("TrailTip", CFrame.new(0, top - 0.1, 0))
	elseif spec.kind == "haft" then
		att("TrailBase", CFrame.new(0, top * 0.6, 0))
		att("TrailTip", CFrame.new(0, top - 0.05, 0))
	elseif spec.kind == "blade" then
		att("TrailBase", CFrame.new(0, top * 0.35, 0))
		att("TrailTip", CFrame.new(0, top - 0.05, 0))
	end
	for n, cf in extra do
		if n == "Muzzle" or n == "ArrowRest" or n == "Nock" or n == "Face" then
			att(n, CFrame.new(cf.Position * k) * cf.Rotation)
		end
	end
	prep(m)
	return m
end

function B.Build()
	local kit = ReplicatedStorage.WeaponKit
	local folder = kit.Swords
	local made, missing = 0, {}
	for name, spec in B.SKINS do
		local old = folder:FindFirstChild(name)
		if old then old:Destroy() end
		local ok, err = pcall(function()
			local m
			if spec.kind == "copy" then
				m = kit.Models:FindFirstChild(spec.src:match("[^/]+$")):Clone()
				m.Name = name
			else
				local source = lib(spec.src)
				local overlay = if spec.over then workspace.MLS_Library.Rarity:FindFirstChild(spec.over) else nil
				local overlayPart = if overlay then overlay:FindFirstChildWhichIsA("MeshPart") else nil
				m = make(name, spec, source, overlayPart)
			end
			m.Parent = folder
		end)
		if ok then made += 1 else table.insert(missing, name .. ": " .. tostring(err)) end
	end
	-- projectiles: head toward -Z (the flight direction of CFrame.lookAt), centred
	local pf = kit:FindFirstChild("Projectiles") or Instance.new("Folder")
	pf.Name = "Projectiles"
	pf:ClearAllChildren()
	for name, spec in B.PROJECTILES do
		local m = lib(spec.src):Clone()
		m.Name = name
		local main = m:FindFirstChildWhichIsA("MeshPart", true)
		m.PrimaryPart = main
		-- library: head up (+Y), world-aligned. Turn +Y to -Z, centred.
		local lo, hi = bounds(points(m))
		place(m, CFrame.new((lo + hi) / 2) * CFrame.Angles(math.rad(90), 0, 0), spec.len / (hi.Y - lo.Y))
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.CastShadow = false
			end
		end
		m.Parent = pf
	end
	pf.Parent = kit
	return made, missing
end

return B
