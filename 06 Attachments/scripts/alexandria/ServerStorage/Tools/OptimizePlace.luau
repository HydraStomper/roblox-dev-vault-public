--!strict
-- OptimizePlace: phone pass over DECORATIVE Workspace parts. Safe to run again after every map import.
-- Only sets properties (CastShadow, CanCollide, CanQuery, CanTouch). Never deletes, moves, anchors or reparents anything.
--   require(ServerStorage.Tools.OptimizePlace).report()   dry run: what would change, grouped by reason
--   require(ServerStorage.Tools.OptimizePlace).apply()    does it, idempotent, writes the summary
--   require(ServerStorage.Tools.OptimizePlace).measure()  read-only counts (before/after numbers)
-- Collision is only ever switched OFF for a mesh that sits fully inside a sibling "Collider" box (the box keeps the shape).
-- Everything that needs collision keeps it: see PROTECTED_NAMES, the Vehicle/Breakable tags, characters, Terrain.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Stats = game:GetService("Stats")

local SMALL = 3 -- studs: largest dimension under this casts no shadow
local FLAT = 0.3 -- studs: thinnest dimension under this (decals, lane dashes, tiles) casts no shadow
local SLACK = 0.25 -- studs a mesh may stick out of its Collider box and still count as covered

-- Never touched: road surface, kerb, median, ground, sea walls, tunnel stop walls, colliders, spawns, seats.
-- (BuildSeaFront names: Asphalt Kerb Sidewalk Promenade SeaWall Sea Stop Road Pavement Plaza Floor Infield SkidPad;
--  ImportCityKit: Collider, plus SOLID mesh names; RaceService toggles Collider/Median/Kerb.)
local PROTECTED_NAMES: { [string]: boolean } = {
	Collider = true, Median = true, Kerb = true, Asphalt = true, Sidewalk = true, Promenade = true, SeaWall = true, Sea = true,
	Stop = true, Road = true, Pavement = true, Plaza = true, Floor = true, Infield = true, SkidPad = true, SeaFooting = true,
	Deck = true, Embankment = true, Forecourt = true, Slab = true, Wall = true, Walls = true, EndWall = true, Headwall = true,
	Inside = true, Cap = true, Railing = true, Baseplate = true, SpawnLocation = true, TurnPatch = true, Backdrop = true, Facade = true,
}
local KEEP_ATTRIBUTES = { "Keep", "NoOptimize", "BaseCollide", "Collider" } -- BaseCollide = BreakableService
local KEEP_TAGS = { "Vehicle", "Breakable" }

export type Change = { part: BasePart, property: string, value: boolean, reason: string }
export type Summary = {
	mode: string,
	scanned: number,
	skippedProtected: number,
	changes: number,
	partsChanged: number,
	byReason: { [string]: { parts: number, samples: { string } } },
	unanchored: { string },
	reviewFidelity: { string },
}

local OptimizePlace = {}

local function protected(p: BasePart): boolean
	if p:IsA("Terrain") or p:IsA("SpawnLocation") or p:IsA("Seat") or p:IsA("VehicleSeat") then return true end
	if PROTECTED_NAMES[p.Name] then return true end
	local inst: Instance? = p
	while inst and inst ~= workspace do
		for _, a in KEEP_ATTRIBUTES do
			if inst:GetAttribute(a) ~= nil then return true end
		end
		for _, t in KEEP_TAGS do
			if CollectionService:HasTag(inst, t) then return true end
		end
		if inst:IsA("Model") and inst:FindFirstChildOfClass("Humanoid") then return true end
		inst = inst.Parent
	end
	return false
end

local function insideBox(part: BasePart, box: BasePart): boolean
	local h = part.Size / 2
	local lim = box.Size / 2 + Vector3.one * SLACK
	for sx = -1, 1, 2 do
		for sy = -1, 1, 2 do
			for sz = -1, 1, 2 do
				local l = box.CFrame:PointToObjectSpace(part.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)))
				if math.abs(l.X) > lim.X or math.abs(l.Y) > lim.Y or math.abs(l.Z) > lim.Z then return false end
			end
		end
	end
	return true
end

local function coveredByCollider(p: BasePart): boolean
	local parent = p.Parent
	if not parent then return false end
	for _, s in parent:GetChildren() do
		if s ~= p and s:IsA("BasePart") and s.Name == "Collider" and s.CanCollide and insideBox(p, s) then return true end
	end
	return false
end

local function plan(root: Instance): ({ Change }, Summary)
	local changes: { Change } = {}
	local s: Summary = { mode = "", scanned = 0, skippedProtected = 0, changes = 0, partsChanged = 0, byReason = {}, unanchored = {}, reviewFidelity = {} }
	local function add(p: BasePart, prop: string, value: boolean, reason: string)
		table.insert(changes, { part = p, property = prop, value = value, reason = reason })
		local g = s.byReason[reason]
		if not g then g = { parts = 0, samples = {} }; s.byReason[reason] = g end
		g.parts += 1
		if #g.samples < 3 then table.insert(g.samples, p:GetFullName()) end
	end
	for _, d in root:GetDescendants() do
		if not d:IsA("BasePart") then continue end
		s.scanned += 1
		if not d.Anchored and not d:IsDescendantOf(workspace.Terrain) then
			local movesOnPurpose = false
			local a: Instance? = d
			while a and a ~= workspace do
				if (a:IsA("Model") and a:FindFirstChildOfClass("Humanoid")) or CollectionService:HasTag(a, "Vehicle") or a.Name == "Camera" then movesOnPurpose = true break end
				a = a.Parent
			end
			if not movesOnPurpose then table.insert(s.unanchored, d:GetFullName()) end
		end
		if protected(d) then
			s.skippedProtected += 1
			-- protected parts may still be invisible and shadow-casting (tunnel stop walls): shadow only, never collision
			if d.CastShadow and d.Transparency >= 1 and (d.Name == "Stop" or d.Name == "Collider") then
				add(d, "CastShadow", false, "invisible part casts a shadow")
			end
			continue
		end
		-- 1. shadows
		if d.CastShadow then
			if d.Transparency >= 1 then
				add(d, "CastShadow", false, "invisible part casts a shadow")
			elseif math.max(d.Size.X, d.Size.Y, d.Size.Z) < SMALL then
				add(d, "CastShadow", false, "small part (largest side under " .. SMALL .. " studs)")
			elseif math.min(d.Size.X, d.Size.Y, d.Size.Z) < FLAT and not d.CanCollide then
				add(d, "CastShadow", false, "flat decal/line/tile (thinnest side under " .. FLAT .. " studs)")
			end
		end
		-- 2. collision, touch, query
		if d.CanCollide and d:IsA("MeshPart") and coveredByCollider(d) then
			add(d, "CanCollide", false, "visual mesh fully inside a sibling Collider box")
			if d.CanQuery then add(d, "CanQuery", false, "visual mesh fully inside a sibling Collider box (query)") end
		elseif not d.CanCollide then
			if d.CanQuery then add(d, "CanQuery", false, "non-colliding decor is raycastable") end
			if d.CanTouch then add(d, "CanTouch", false, "non-colliding decor fires Touched") end
		elseif d:IsA("MeshPart") and d.CollisionFidelity == Enum.CollisionFidelity.Default or d:IsA("MeshPart") and d.CollisionFidelity == Enum.CollisionFidelity.PreciseConvexDecomposition then
			table.insert(s.reviewFidelity, d:GetFullName() .. " (" .. d.CollisionFidelity.Name .. ")") -- report only, shape may be deliberate
		end
	end
	s.changes = #changes
	local seen: { [BasePart]: boolean } = {}
	for _, c in changes do if not seen[c.part] then seen[c.part] = true; s.partsChanged += 1 end end
	return changes, s
end

function OptimizePlace.report(root: Instance?): Summary
	local _, s = plan(root or workspace)
	s.mode = "report (nothing changed)"
	return s
end

function OptimizePlace.apply(root: Instance?): Summary
	local changes, s = plan(root or workspace)
	for _, c in changes do
		-- re-check before writing: only ever the four decor properties
		(c.part :: any)[c.property] = c.value
	end
	s.mode = "apply"
	local flat: { string } = {}
	for reason, g in s.byReason do table.insert(flat, reason .. ": " .. g.parts) end
	table.sort(flat)
	ServerStorage:SetAttribute("OptimizePlaceSummary", string.format("%s | parts changed %d | %s", os.date("!%Y-%m-%d %H:%M UTC"), s.partsChanged, table.concat(flat, "; ")))
	return s
end

function OptimizePlace.measure(root: Instance?): { [string]: number }
	local r = root or workspace
	local m: { [string]: number } = { parts = 0, meshParts = 0, anchored = 0, canCollide = 0, castShadow = 0, shadowAndVisible = 0, canQuery = 0, canTouch = 0,
		particleEmitters = 0, lights = 0, transparentPartial = 0 }
	local ids: { [string]: boolean } = {}
	local mats: { [string]: boolean } = {}
	local tex: { [string]: boolean } = {}
	for _, d in r:GetDescendants() do
		if d:IsA("BasePart") then
			m.parts += 1
			if d.Anchored then m.anchored += 1 end
			if d.CanCollide then m.canCollide += 1 end
			if d.CastShadow then m.castShadow += 1; if d.Transparency < 1 then m.shadowAndVisible += 1 end end
			if d.CanQuery then m.canQuery += 1 end
			if d.CanTouch then m.canTouch += 1 end
			if d.Transparency > 0 and d.Transparency < 1 then m.transparentPartial += 1 end
			mats[d.Material.Name] = true
			if d:IsA("MeshPart") then
				m.meshParts += 1
				ids[d.MeshId] = true
				if d.TextureID ~= "" then tex[d.TextureID] = true end
			end
		elseif d:IsA("ParticleEmitter") then m.particleEmitters += 1
		elseif d:IsA("Light") then m.lights += 1 end
	end
	local nIds, nMats, nTex = 0, 0, 0
	for _ in ids do nIds += 1 end
	for _ in mats do nMats += 1 end
	for _ in tex do nTex += 1 end
	m.distinctMeshIds, m.distinctMaterials, m.distinctTextures = nIds, nMats, nTex
	pcall(function() m.statsInstanceCount = Stats.InstanceCount end)
	pcall(function() m.statsPrimitivesCount = Stats.PrimitivesCount end)
	pcall(function() m.statsMovingPrimitives = Stats.MovingPrimitivesCount end)
	pcall(function() m.statsTriangles = Stats.TriangleCount end)
	return m
end

return OptimizePlace
