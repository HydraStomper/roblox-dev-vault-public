--!nonstrict
-- WearBuilder (EDIT-TIME TOOL, 2026-11-19): fits the owner's armor sets, helmets, capes, belts, backpacks and the
-- quiver (Workspace.MLS_Library) onto the R15 body and stores them in ReplicatedStorage.WearKit:
--   Armor/<set>   one model per armor set; every piece is a MeshPart with attributes
--                   Bone   = the body part it is worn on (UpperTorso, LowerTorso, Left/RightUpperArm, ...)
--                   Offset = where it sits in that body part's space (CFrame)
--                   RefSize = that body part's size on the reference rig (WearController scales to the real body)
--   Extras/<model>  HelmetOpen, HelmetWinged, Cape, BackBanner, UtilityBelt (same attributes)
--   Gear/BackpackT1, BackpackT2, Quiver (same attributes; LootService also shows the backpacks as drops)
-- How a set is fitted (owner 2026-11-19: "the body armors are the correct size and scaled to the rig called correct
-- rig in the workspace"): the reference body is Workspace.CorrectRig (the blocky R15 body every player spawns as) and
-- every piece keeps its library size. The library lays each set out as worn, FRONT TOWARD +Z (helmet visors, shield
-- bosses and the monk's beads face +Z): each piece is turned to face the rig's front, goes to the body part of its
-- kind on its side, starts centred on that part (at the height its kind sits at), and is then SEATED: the position
-- (across, up/down, front/back) with the fewest of its mesh points inside any body part, centred on its part
-- and close to the starting height (a chest holds it hardest); right pieces mirror their left twin.
-- (The first fit scaled each set to the old BotRig's chest-to-shin height, about 85%, which pushed the body through
-- the armor.)
-- Run: require(ServerStorage.WeaponKitSource.WearBuilder).Build()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local W = {}

W.SETS = {
	Leather = "Armors4/ArmorLeather", Scout = "Armors4/ArmorScout", Dragon = "Armors4/ArmorDragon", Monk = "Armors4/ArmorMonk",
	Medium = "Armors2/ArmorMedium", Royal = "Armors2/ArmorRoyal", Light = "Armors2/ArmorLight",
	Heavy = "ArmorHeavy/ArmorHeavy",
	Norse = "Armors3/ArmorNorse", Lamellar = "Armors3/ArmorLamellar", Crusader = "Armors3/ArmorCrusader", Warlord = "Armors3/ArmorWarlord",
}

-- piece kind -> body part (sided kinds get Left / Right in front)
local BONE = { Chest = "UpperTorso", Belt = "LowerTorso", Helmet = "Head", Pauldron = "UpperArm", Sleeve = "UpperArm", Vambrace = "LowerArm", Greave = "LowerLeg" }
local SIDED = { Pauldron = true, Sleeve = true, Vambrace = true, Greave = true }

local TURN = CFrame.Angles(0, math.pi, 0) -- library front (+Z) -> rig front (-Z)
-- where each kind starts, as a part of its body part's height from the centre (pauldrons on the shoulder top)
local START_Y = { Pauldron = 0.4, Helmet = 0.1, Sleeve = 0.1 }

local function lib(path: string): Instance
	local node: Instance = workspace.MLS_Library
	for part in path:gmatch("[^/]+") do node = node:FindFirstChild(part) end
	return node
end

-- the reference body (Workspace.CorrectRig): every part's CFrame and size in the root's space
local function body(): { [string]: { cf: CFrame, size: Vector3 } }
	local rig = workspace:FindFirstChild("CorrectRig") or ServerStorage.BotRig
	local root = rig.HumanoidRootPart
	local out = {}
	for _, p in rig:GetChildren() do
		if p:IsA("BasePart") then out[p.Name] = { cf = root.CFrame:ToObjectSpace(p.CFrame), size = p.Size } end
	end
	return out
end

local function kindOf(piece: BasePart, setName: string): string
	local suffix = piece.Name:match("_(%a+)$")
	if not suffix then return "Chest" end
	return (suffix:gsub("[LR]$", ""))
end

local function finish(part: BasePart, boneName: string, offset: CFrame, refSize: Vector3)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part:SetAttribute("Bone", boneName)
	part:SetAttribute("Offset", offset)
	part:SetAttribute("RefSize", refSize)
end

-- one armor set -> a Model of fitted pieces
local function fitSet(name: string, path: string, rig): Model
	local source = lib(path)
	local parts = {}
	for _, d in source:GetDescendants() do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	local chest, greaves, helmet = nil, {}, nil
	for _, p in parts do
		local k = kindOf(p, name)
		if k == "Chest" then chest = p elseif k == "Greave" then table.insert(greaves, p) elseif k == "Helmet" then helmet = p end
	end
	assert(chest, name .. ": no chest piece")
	local model = Instance.new("Model")
	model.Name = name
	for _, p in parts do
		local k = kindOf(p, name)
		-- which side: from the library layout, turned to face the rig (left = -X on the rig)
		local side = TURN:VectorToWorldSpace(p.Position - chest.Position).X
		local boneName = BONE[k] or "UpperTorso"
		if SIDED[k] then boneName = (if side < 0 then "Left" else "Right") .. boneName end
		local bone = rig[boneName]
		-- library size; start centred on the body part at the height its kind sits at
		local start = CFrame.new(0, (START_Y[k] or 0) * bone.size.Y, 0) * TURN * p.CFrame.Rotation
		local c = p:Clone()
		c:ClearAllChildren()
		finish(c, boneName, start, bone.size)
		c.Name = k .. (if SIDED[k] then (if side < 0 then "L" else "R") else "")
		c.Parent = model
	end
	return model
end

------------------------------------------------------------------------------------------------------
-- SEAT: move a piece (never resize it) to where the fewest of its mesh points are inside the body, centred.
-- Torso, head and legs must not poke through (full weight). The arms hang right beside the torso and swing in every
-- animation, so a chest or belt touching an arm counts less. Right-side pieces copy their left twin, mirrored.
------------------------------------------------------------------------------------------------------
local AssetService = game:GetService("AssetService")
W.MARGIN = 0.03 -- body boxes are shrunk this much, so armor resting on a surface does not count as inside
local NO_CENTRE_X = { Quiver = true }
local HOLD_Y = { Chest = 1 } -- how hard a kind keeps its starting height (others 0.3): a chest covers the torso
local BACK = { Cape = true, BackBanner = true, BackpackT1 = true, BackpackT2 = true, Quiver = true }
local HARD, SOFT = 40, 3 -- cost of every point inside: torso / head / legs, and arms (for pieces not worn on an arm)

local meshCache = {}
local function meshPoints(part: MeshPart): { Vector3 }
	local c = meshCache[part.MeshId]
	if not c then
		local ok, em
		for _ = 1, 4 do -- a mesh sometimes fails to load the first time
			ok, em = pcall(AssetService.CreateEditableMeshAsync, AssetService, Content.fromUri(part.MeshId))
			if ok then break end
			task.wait(1)
		end
		assert(ok, em)
		local pts, lo, hi = {}, Vector3.one * 1e9, -Vector3.one * 1e9
		for _, v in em:GetVertices() do
			local q = em:GetPosition(v)
			table.insert(pts, q)
			lo = lo:Min(q)
			hi = hi:Max(q)
		end
		em:Destroy()
		c = { pts = pts, lo = lo, hi = hi }
		meshCache[part.MeshId] = c
	end
	local k = part.Size / (c.hi - c.lo)
	local mid = (c.lo + c.hi) / 2
	local out = {}
	local step = math.max(1, math.floor(#c.pts / 300))
	for i = 1, #c.pts, step do table.insert(out, (c.pts[i] - mid) * k) end
	return out
end

-- fixed: a move to use as is (a right piece copying its left twin); otherwise searched
local function seat(piece: BasePart, rig, fixed: Vector3?): (number, Vector3, number)
	local boneName = piece:GetAttribute("Bone")
	local bone = rig[boneName]
	local offset: CFrame = piece:GetAttribute("Offset")
	local kind = (piece.Name:gsub("[LR]$", ""))
	local onArm = boneName:find("Arm") ~= nil
	local pts = {}
	for i, v in meshPoints(piece :: MeshPart) do pts[i] = offset * v end
	local lo, hi = Vector3.one * 1e9, -Vector3.one * 1e9
	for _, p in pts do
		lo = lo:Min(p)
		hi = hi:Max(p)
	end
	local centre = (lo + hi) / 2
	-- body parts near the piece, as boxes in this body part's space
	local boxes = {}
	for name, b in rig do
		if name ~= "HumanoidRootPart" then
			local at = bone.cf:PointToObjectSpace(b.cf.Position)
			if (at - centre).Magnitude < 4.5 then
				local soft = not onArm and (name:find("Arm") ~= nil or name:find("Hand") ~= nil)
				table.insert(boxes, { at = at, h = b.size / 2 - Vector3.one * W.MARGIN, soft = soft })
			end
		end
	end
	local n = #pts
	local function inside(d: Vector3): (number, number)
		local hard, soft = 0, 0
		for _, p in pts do
			local q = p + d
			for _, b in boxes do
				local r = q - b.at
				if math.abs(r.X) < b.h.X and math.abs(r.Y) < b.h.Y and math.abs(r.Z) < b.h.Z then
					if b.soft then soft += 1 else hard += 1 end
					break
				end
			end
		end
		return hard, soft
	end
	local centreX = not NO_CENTRE_X[kind]
	local centreZ = not BACK[kind]
	local function cost(d: Vector3): number
		local c = centre + d
		local hard, soft = inside(d)
		return (hard * HARD + soft * SOFT) / n + (if centreX then 4 * math.abs(c.X) else 0) + (if centreZ then math.abs(c.Z) else 0) + (HOLD_Y[kind] or 0.3) * math.abs(d.Y)
	end
	local bestD = fixed or Vector3.zero
	if not fixed then
		local best = math.huge
		local steps = 0
		for x = -0.5, 0.5001, 0.1 do
			for y = -0.8, 0.8001, 0.1 do
				for z = -0.5, 0.5001, 0.1 do
					local d = Vector3.new(x, y, z)
					local c = cost(d)
					if c < best then best, bestD = c, d end
					steps += 1
					if steps % 120 == 0 then task.wait() end
				end
			end
		end
		local base = bestD
		for x = -0.05, 0.0501, 0.025 do
			for y = -0.05, 0.0501, 0.025 do
				for z = -0.05, 0.0501, 0.025 do
					local d = base + Vector3.new(x, y, z)
					local c = cost(d)
					if c < best then best, bestD = c, d end
				end
			end
		end
	end
	piece:SetAttribute("Offset", CFrame.new(bestD) * offset)
	local hard, soft = inside(bestD)
	piece:SetAttribute("Clip", math.floor(hard / n * 1000 + 0.5) / 10) -- % of its points inside the torso / head / legs
	piece:SetAttribute("ArmTouch", math.floor(soft / n * 1000 + 0.5) / 10) -- % touching a resting arm
	return hard / n, bestD, soft / n
end

-- Seat every armor piece, extra and gear item; returns a report line per piece.
function W.SeatAll()
	local rig = body()
	local report = {}
	local function line(m, p, ok, a, d, s)
		table.insert(report, m.Name .. "/" .. p.Name .. (if ok then string.format(" clip %.1f%% arm %.1f%% moved (%.2f, %.2f, %.2f)", a * 100, s * 100, d.X, d.Y, d.Z) else " ERR " .. tostring(a)))
	end
	for _, folder in { "Armor", "Extras", "Gear" } do
		for _, m in ReplicatedStorage.WearKit[folder]:GetChildren() do
			local moved = {}
			-- left and middle pieces first, then right pieces copy their left twin, mirrored
			for _, p in m:GetChildren() do
				if p:IsA("MeshPart") and not (SIDED[p.Name:sub(1, -2)] and p.Name:sub(-1) == "R") then
					local ok, a, d, s = pcall(seat, p, rig)
					if ok then moved[p.Name] = d end
					line(m, p, ok, a, d, s)
				end
			end
			for _, p in m:GetChildren() do
				if p:IsA("MeshPart") and SIDED[p.Name:sub(1, -2)] and p.Name:sub(-1) == "R" then
					local twin = moved[p.Name:sub(1, -2) .. "L"]
					local ok, a, d, s = pcall(seat, p, rig, if twin then Vector3.new(-twin.X, twin.Y, twin.Z) else nil)
					line(m, p, ok, a, d, s)
				end
			end
		end
	end
	return report
end

-- HELMETS (2026-11-20, owner: "make sure helmet placement is correct and on the head correctly"): the clipping search
-- pushed helmets up off the head (their inside touches the head everywhere). A helmet is placed by its own shape
-- instead: the inside of its dome (the lowest surface above the middle of the helmet, straight over the head) rests
-- on the top of the head, centred left-right and front-back on the head.
W.HELMET_GAP = 0.03
function W.FitHelmets()
	local rig = body()
	local headTop = rig.Head.size.Y / 2
	local report = {}
	local function fit(piece: BasePart)
		if piece:GetAttribute("Bone") ~= "Head" then return end
		local offset: CFrame = piece:GetAttribute("Offset")
		local pts = meshPoints(piece :: MeshPart)
		-- points in head space with the helmet at its current spot
		local lo, hi = Vector3.one * 1e9, -Vector3.one * 1e9
		local world = {}
		for i, v in pts do
			local q = offset * v
			world[i] = q
			lo = lo:Min(q)
			hi = hi:Max(q)
		end
		local mid = (lo + hi) / 2
		-- the inner ceiling: in a narrow column over the middle, the lowest point above the helmet's middle height
		local ceiling = math.huge
		for _, q in world do
			if math.abs(q.X - mid.X) < 0.3 and math.abs(q.Z - mid.Z) < 0.3 and q.Y > mid.Y then
				ceiling = math.min(ceiling, q.Y)
			end
		end
		if ceiling == math.huge then ceiling = hi.Y - 0.15 end
		local move = Vector3.new(-mid.X, headTop + W.HELMET_GAP - ceiling, -mid.Z)
		piece:SetAttribute("Offset", CFrame.new(move) * offset)
		table.insert(report, string.format("%s/%s moved (%.2f, %.2f, %.2f)", piece.Parent and piece.Parent.Name or "?", piece.Name, move.X, move.Y, move.Z))
	end
	for _, folder in { "Armor", "Extras" } do
		for _, m in ReplicatedStorage.WearKit[folder]:GetChildren() do
			for _, p in m:GetChildren() do
				if p:IsA("MeshPart") then fit(p) end
			end
		end
	end
	return report
end

-- BOOTS (2026-11-21, owner: "make sure foot placement for the armors is correct"): most greaves are a shin guard and
-- a boot in one piece. The clipping search counted the foot as body to keep out of, so every boot slid down and
-- back to dodge it: soles 0.4-0.7 studs under the floor, the foot sticking out of the front. A greave that reaches
-- down to the foot is now placed by its own shape instead: the sole stands on the ground (W.BOOT_LIFT above the
-- bottom of the foot), centred on the leg both ways (the library boots are tubes round the shin and ankle; lining
-- up a toe pushed them behind the heel).
-- Shin-only pieces (the monk's wraps end above the foot) are left where the search put them.
W.BOOT_LIFT = 0.02
function W.FitBoots()
	local rig = body()
	local report = {}
	for _, m in ReplicatedStorage.WearKit.Armor:GetChildren() do
		for _, p in m:GetChildren() do
			local boneName = p:GetAttribute("Bone")
			if not (p:IsA("MeshPart") and type(boneName) == "string" and boneName:find("LowerLeg")) then continue end
			local leg = rig[boneName]
			local foot = rig[boneName:gsub("LowerLeg", "Foot")]
			if not (leg and foot) then continue end
			-- the foot in the lower leg's space
			local footCf = leg.cf:ToObjectSpace(foot.cf)
			local sole = footCf.Position.Y - foot.size.Y / 2
			local footTop = footCf.Position.Y + foot.size.Y / 2
			local offset: CFrame = p:GetAttribute("Offset")
			local lo, hi = Vector3.one * 1e9, -Vector3.one * 1e9
			local world = {}
			for i, v in meshPoints(p :: MeshPart) do
				local q = offset * v
				world[i] = q
				lo = lo:Min(q)
				hi = hi:Max(q)
			end
			if lo.Y > footTop then
				table.insert(report, m.Name .. "/" .. p.Name .. " shin only, kept")
				continue
			end
			local move = Vector3.new(-(lo.X + hi.X) / 2, sole + W.BOOT_LIFT - lo.Y, footCf.Position.Z - (lo.Z + hi.Z) / 2)
			p:SetAttribute("Offset", CFrame.new(move) * offset)
			table.insert(report, string.format("%s/%s moved (%.2f, %.2f, %.2f)", m.Name, p.Name, move.X, move.Y, move.Z))
		end
	end
	return report
end

-- a single library model fitted onto one body part: centre `at` (body-part space), width / height target
local function fitOne(path: string, rig, boneName: string, opts): Model
	local source = lib(path)
	local m = source:Clone()
	local cf, size = m:GetBoundingBox()
	local k = opts.width and (opts.width / size.X) or (opts.height / size.Y)
	-- scaled about the box centre by hand (Model:ScaleTo ignores a pivot set on a model with a PrimaryPart)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local r = CFrame.new(cf.Position):ToObjectSpace(p.CFrame)
			p.Size *= k
			p.CFrame = CFrame.new(cf.Position) * CFrame.new(r.Position * k) * r.Rotation
		end
	end
	local bone = rig[boneName]
	local model = Instance.new("Model")
	model.Name = source.Name
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			-- library space (front +Z, centred) -> body-part space
			local rel = CFrame.new(cf.Position):ToObjectSpace(p.CFrame)
			local placed = CFrame.new(opts.at) * (opts.turn or CFrame.identity) * TURN * rel
			local c = p:Clone()
			c:ClearAllChildren()
			finish(c, boneName, placed, bone.size)
			c.Parent = model
		end
	end
	m:Destroy()
	return model
end

function W.Build()
	local rig = body()
	local kit = ReplicatedStorage:FindFirstChild("WearKit") or Instance.new("Folder")
	kit.Name = "WearKit"
	kit:ClearAllChildren()
	local armor = Instance.new("Folder")
	armor.Name = "Armor"
	armor.Parent = kit
	local made, failed = 0, {}
	for name, path in W.SETS do
		local ok, err = pcall(function() fitSet(name, path, rig).Parent = armor end)
		if ok then made += 1 else table.insert(failed, name .. ": " .. tostring(err)) end
	end
	-- the Heavy set's helmet shows where a helmet sits on the head: standalone helmets copy it
	local heavy = armor:FindFirstChild("Heavy")
	local hp = heavy and heavy:FindFirstChild("Helmet")
	local headAt = if hp then (hp:GetAttribute("Offset") :: CFrame).Position else Vector3.new(0, 0.25, 0)
	local headW = if hp then hp.Size.X else rig.Head.size.X * 1.3
	local ut = rig.UpperTorso.size
	local lt = rig.LowerTorso.size
	local extras = Instance.new("Folder")
	extras.Name = "Extras"
	extras.Parent = kit
	local gear = Instance.new("Folder")
	gear.Name = "Gear"
	gear.Parent = kit
	local list = {
		{ extras, "Helmets/HelmetOpen", "Head", { width = headW * 1.05, at = headAt } },
		{ extras, "Helmets/HelmetWinged", "Head", { width = headW * 1.35, at = headAt + Vector3.new(0, 0.1, 0) } },
		{ extras, "Wear/Cape", "UpperTorso", { width = ut.X * 1.25, at = Vector3.new(0, -0.55, ut.Z / 2 + 0.25) } },
		{ extras, "Wear/BackBanner", "UpperTorso", { height = 5.2, at = Vector3.new(0.25, 1.2, ut.Z / 2 + 0.35) } },
		{ extras, "Wear/UtilityBelt", "LowerTorso", { width = lt.X * 1.3, at = Vector3.new(0, 0, 0) } },
		{ gear, "Gear/BackpackT1", "UpperTorso", { width = ut.X * 0.8, at = Vector3.new(0, -0.15, ut.Z / 2 + 0.45) } },
		{ gear, "Gear/BackpackT2", "UpperTorso", { width = ut.X * 0.95, at = Vector3.new(0, -0.1, ut.Z / 2 + 0.55) } },
		{ gear, "Ranged/Quiver", "UpperTorso", { height = 2.8, at = Vector3.new(0.45, 0.35, ut.Z / 2 + 0.35), turn = CFrame.Angles(0, 0, math.rad(-28)) } },
	}
	for _, e in list do
		local ok, err = pcall(function() fitOne(e[2], rig, e[3], e[4]).Parent = e[1] end)
		if ok then made += 1 else table.insert(failed, e[2] .. ": " .. tostring(err)) end
	end
	kit.Parent = ReplicatedStorage
	W.SeatAll() -- each piece moved to where it clips least, centred
	W.FitHelmets() -- helmets sit on the head by their own shape
	W.FitBoots() -- boots stand on the ground around the foot
	return made, failed
end

return W
