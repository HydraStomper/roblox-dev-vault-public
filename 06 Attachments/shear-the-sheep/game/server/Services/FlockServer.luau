--!strict
-- FlockServer: the sheep and the Mega Ram as light data. No models on the server: one Configuration per sheep carries attributes,
-- and clients draw and lerp. Only open pastures are simulated. A pasture that is fully sheared freezes.
-- Attributes: P pasture, T type, M mutation (fixed); X Y Z where it is heading, V speed, Fc face this user, W wool left, H yaw (Mega).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local RunManager = require(script.Parent.RunManager)

local Flock = {}

export type Sheep = {
	id: number, p: number, t: number, m: number, cfg: Configuration,
	x: number, y: number, z: number, -- where it left from
	tx: number, ty: number, tz: number, -- where it is going
	t0: number, t1: number, -- walk start and end times
	nextAt: number, stopped: boolean, hp: buffer, tufts: number, left: number, radius: number, hx: number, hz: number,
}

Flock.Sheep = {} :: { [number]: Sheep }
Flock.ByPasture = {} :: { [number]: { Sheep } }
Flock.Offsets = {} :: { [number]: { Vector3 } } -- type -> tuft offsets from the sheep's pivot
Flock.Radius = {} :: { [number]: number }

local folder: Folder
local RS = Random.new()
local rayParams = RaycastParams.new()

local function tuftOffsets(t: number): { Vector3 }
	local tmpl = ReplicatedStorage.Assets.Sheep:FindFirstChild("Sheep_" .. Config.Sheep[t].id) :: Model
	local pivot = tmpl:GetPivot()
	local list = (tmpl:FindFirstChild("Tufts") :: Folder):GetChildren()
	table.sort(list, function(a, b) return a.Name < b.Name end)
	local out = table.create(#list)
	for i, part in list do out[i] = pivot:PointToObjectSpace((part :: BasePart).Position) end
	return out
end

function Flock.Pos(s: Sheep, now: number): (number, number, number)
	if now >= s.t1 then return s.tx, s.ty, s.tz end
	local k = (now - s.t0) / math.max(s.t1 - s.t0, 0.01)
	return s.x + (s.tx - s.x) * k, s.y + (s.ty - s.y) * k, s.z + (s.tz - s.z) * k
end

function Flock.PosV(s: Sheep): Vector3
	local x, y, z = Flock.Pos(s, os.clock())
	return Vector3.new(x, y, z)
end

local function groundY(x: number, z: number, fallback: number): number
	local hit = workspace:Raycast(Vector3.new(x, fallback + 80, z), Vector3.new(0, -260, 0), rayParams)
	return if hit then hit.Position.Y else fallback
end

local function setHeading(s: Sheep, x: number, y: number, z: number, speed: number)
	s.cfg:SetAttribute("X", math.floor(x * 10) / 10)
	s.cfg:SetAttribute("Y", math.floor(y * 10) / 10)
	s.cfg:SetAttribute("Z", math.floor(z * 10) / 10)
	s.cfg:SetAttribute("V", speed)
end

local function stopAt(s: Sheep, now: number)
	local x, y, z = Flock.Pos(s, now)
	s.x, s.y, s.z, s.tx, s.ty, s.tz = x, y, z, x, y, z
	s.t0, s.t1 = now, now
	setHeading(s, x, y, z, 40)
end

local function bounds(p: number): any
	return Flock.Bounds[p]
end

-- Sheep have no physics, so walks are checked against the pasture's solid things, read once as circles.
Flock.Obstacles = {} :: { [number]: { { number } } }
local function blocked(p: number, r: number, a: Vector3, b: Vector3): boolean
	local dx, dz = b.X - a.X, b.Z - a.Z
	local len2 = math.max(dx * dx + dz * dz, 0.01)
	for _, o in Flock.Obstacles[p] do
		local k = math.clamp(((o[1] - a.X) * dx + (o[2] - a.Z) * dz) / len2, 0, 1)
		local ex, ez = a.X + dx * k - o[1], a.Z + dz * k - o[2]
		if ex * ex + ez * ez < (o[3] + r) ^ 2 then return true end
	end
	return false
end

local function readObstacles(p: number, pf: Folder)
	local list = {}
	local function add(pos: Vector3, r: number) table.insert(list, { pos.X, pos.Z, r }) end
	local working = pf:FindFirstChild("Working")
	for _, m in (working and working:GetChildren() or {}) do
		if m:IsA("Model") and not string.find(m.Name, "Pad") and m.Name ~= "FarmBridge" then
			local e = m:GetExtentsSize()
			add(m:GetPivot().Position, math.max(e.X, e.Z) * 0.5)
		end
	end
	-- the Gear Shed's spot in this field (owner, Update 4: it stands in the newest field), so no sheep wanders into it
	local shed = workspace:FindFirstChild("GearShed") :: Model?
	local shedAt = shed and shed:GetAttribute("At" .. p) :: CFrame?
	if shed and shedAt then
		local _, size = shed:GetBoundingBox()
		add(shedAt.Position, math.max(size.X, size.Z) * 0.5 + 2)
	end
	local nature = pf:FindFirstChild("Nature")
	for _, d in (nature and nature:GetChildren() or {}) do
		if d:IsA("BasePart") then
			if d.Name == "TrunkCollider" then
				add(d.Position, d.Size.X * 0.5 + 1)
			elseif string.sub(d.Name, 1, 4) == "Rock" or d.Name == "Haystack" or d.Name == "HayBale" or d.Name == "IcePond" then
				add(d.Position, math.max(d.Size.X, d.Size.Z) * 0.5)
			end
		end
	end
	Flock.Obstacles[p] = list
end

-- Owner, 2026-11-05: sheep stay spread out. Each one wanders round its own home spot and never drifts toward the others.
local function pickTarget(s: Sheep, now: number)
	local cfg = Config.Wander
	local x, y, z = Flock.Pos(s, now)
	local here = Vector3.new(x, y, z)
	local b = bounds(s.p)
	local scale = math.max(1, Config.Sheep[s.t].scale * 0.7)
	local home = cfg.homeRange * scale
	for _ = 1, 3 do
		local d = RS:NextNumber(cfg.walkMin, cfg.walkMax) * scale
		local a = RS:NextNumber(0, 2 * math.pi)
		local fx, fz = x + math.cos(a) * d, z + math.sin(a) * d
		local ox, oz = fx - s.hx, fz - s.hz
		local out = math.sqrt(ox * ox + oz * oz)
		if out > home then
			-- too far from home: this walk heads back toward it
			fx, fz = s.hx + ox / out * home * 0.8, s.hz + oz / out * home * 0.8
		end
		fx, fz = math.clamp(fx, b.x0, b.x1), math.clamp(fz, b.z0, b.z1)
		local fy = groundY(fx, fz, y)
		local there = Vector3.new(fx, fy, fz)
		local wet = s.p == 3 and fy < 0.6 -- the stream
		if (there - here).Magnitude > 2 and not wet and not blocked(s.p, s.radius * 0.6, here, there) then
			local speed = Config.Sheep[s.t].speed
			s.x, s.y, s.z, s.tx, s.ty, s.tz = x, y, z, fx, fy, fz
			s.t0 = now
			s.t1 = now + (there - here).Magnitude / speed
			setHeading(s, fx, fy, fz, speed)
			s.nextAt = s.t1 + RS:NextNumber(cfg.grazeMin, cfg.grazeMax)
			return
		end
	end
	s.nextAt = now + RS:NextNumber(cfg.grazeMin, cfg.grazeMax)
end

-- Task A, Phase 1: the moods (MoodServer) move sheep with these. TryWalk starts a walk to x, z at a speed and says false if the way is blocked.
function Flock.TryWalk(s: Sheep, now: number, fx: number, fz: number, speed: number): boolean
	local x, y, z = Flock.Pos(s, now)
	local b = bounds(s.p)
	fx, fz = math.clamp(fx, b.x0, b.x1), math.clamp(fz, b.z0, b.z1)
	local fy = groundY(fx, fz, y)
	local here, there = Vector3.new(x, y, z), Vector3.new(fx, fy, fz)
	if (there - here).Magnitude < 3 or (s.p == 3 and fy < 0.6) or blocked(s.p, s.radius * 0.6, here, there) then return false end
	s.x, s.y, s.z, s.tx, s.ty, s.tz = x, y, z, fx, fy, fz
	s.t0 = now
	s.t1 = now + (there - here).Magnitude / speed
	setHeading(s, fx, fy, fz, speed)
	s.nextAt = s.t1 + RS:NextNumber(Config.Wander.grazeMin, Config.Wander.grazeMax)
	return true
end

function Flock.Halt(s: Sheep, now: number)
	stopAt(s, now)
end

Flock.MoodStep = nil :: ((s: Sheep, now: number, pos: Vector3) -> boolean)?

-- ---- who is near
local function nearestPlayer(pos: Vector3, range: number): (Player?, number)
	local best, bd = nil, range
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local d = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z).Magnitude
			if d < bd then best, bd = plr, d end
		end
	end
	return best, bd
end

local function tick(now: number)
	local cfg = Config.Wander
	for p = 1, 8 do
		if RunManager.IsOpen(p) and RunManager.Run.left[p] > 0 or (p == 8 and RunManager.IsOpen(8)) then
			for _, s in Flock.ByPasture[p] do
				local x, y, z = Flock.Pos(s, now)
				local pos = Vector3.new(x, y, z)
				local mood = Flock.MoodStep
				if mood and mood(s, now, pos) then
					continue -- a mood has this sheep this tick (running off, charging, asleep)
				end
				local plr = nearestPlayer(pos, cfg.stopRange + s.radius)
				if plr then
					if not s.stopped then
						s.stopped = true
						stopAt(s, now)
						s.cfg:SetAttribute("Fc", plr.UserId)
					end
					s.nextAt = now + RS:NextNumber(1, 3)
				else
					if s.stopped then
						s.stopped = false
						s.cfg:SetAttribute("Fc", 0)
					end
					if now >= s.nextAt then pickTarget(s, now) end
				end
			end
		end
	end
end

-- ---- building
local function addSheep(id: number, p: number, t: number, m: number, pos: Vector3, mask: string?)
	local cfg = Instance.new("Configuration")
	cfg.Name = tostring(id)
	cfg:SetAttribute("P", p)
	cfg:SetAttribute("T", t)
	cfg:SetAttribute("M", m)
	cfg:SetAttribute("X", pos.X)
	cfg:SetAttribute("Y", pos.Y)
	cfg:SetAttribute("Z", pos.Z)
	cfg:SetAttribute("V", 4)
	cfg:SetAttribute("Fc", 0)
	local def = Config.Sheep[t]
	local n = #Flock.Offsets[t]
	local hp = buffer.create(n)
	local left = n
	if mask then
		for i = 1, n do
			if Flock.MaskGet(mask, i) then
				left -= 1
			else
				buffer.writeu8(hp, i - 1, def.hp)
			end
		end
	else
		for i = 0, n - 1 do buffer.writeu8(hp, i, def.hp) end
	end
	cfg:SetAttribute("W", left)
	cfg.Parent = folder
	local s: Sheep = {
		id = id, p = p, t = t, m = m, cfg = cfg, x = pos.X, y = pos.Y, z = pos.Z, tx = pos.X, ty = pos.Y, tz = pos.Z,
		t0 = 0, t1 = 0, nextAt = os.clock() + RS:NextNumber(0, 6), stopped = false, hp = hp, tufts = n, left = left,
		radius = Flock.Radius[t], hx = pos.X, hz = pos.Z,
	}
	Flock.Sheep[id] = s
	table.insert(Flock.ByPasture[p], s)
end

-- Admin panel: one more sheep at a spot, or a sheep given a mutation.
local spawned = 400
function Flock.Spawn(p: number, t: number, m: number, at: Vector3)
	spawned += 1
	addSheep(spawned, p, t, m, at)
	local s = Flock.Sheep[spawned]
	s.nextAt = os.clock() + 30
	RunManager.Run.left[p] += 1
end

function Flock.Mutate(s: Sheep, m: number)
	s.m = m
	s.cfg:SetAttribute("M", m)
end

local CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
-- Removed tufts as text, 6 tufts to a letter. nil means nothing removed.
function Flock.MaskOf(s: Sheep): string?
	if s.left == s.tufts then return nil end
	local parts = {}
	for i = 0, s.tufts - 1, 6 do
		local v = 0
		for b = 0, 5 do
			if i + b < s.tufts and buffer.readu8(s.hp, i + b) == 0 then v += 2 ^ b end
		end
		table.insert(parts, string.sub(CHARS, v + 1, v + 1))
	end
	return table.concat(parts)
end

function Flock.MaskGet(mask: string, i: number): boolean
	local c = string.sub(mask, math.floor((i - 1) / 6) + 1, math.floor((i - 1) / 6) + 1)
	local v = (string.find(CHARS, c, 1, true) or 1) - 1
	return bit32.btest(v, 2 ^ ((i - 1) % 6))
end

function Flock.SaveMasks()
	local out = {}
	for id, s in Flock.Sheep do
		local m = Flock.MaskOf(s)
		if m then out[tostring(id)] = m end
	end
	RunManager.Run.masks = out
end

-- Where you walk in: the gate from the pasture before, or its zone's middle if there is none
function Flock.Entry(p: number): Vector3
	local before = workspace.Farm:FindFirstChild(Config.Pastures[p - 1].folder)
	local gates = before and before:FindFirstChild("Gates")
	local g = gates and gates:FindFirstChildWhichIsA("Model")
	if g then return (g :: Model):GetPivot().Position end
	local pf = workspace.Farm:FindFirstChild(Config.Pastures[p].folder) :: Folder
	return (pf:FindFirstChild("SheepZone") :: BasePart).Position
end

local function rollMutation(r: Random, luck: number): number
	for i = #Config.Mutations, 2, -1 do
		if r:NextNumber() < Config.Mutations[i].chance * luck then return i end
	end
	return 1
end

-- The pasture's spawn spots, picked so each new one is as far from the others as it can be. That spreads any count evenly.
local function spreadSpots(spots: { Instance }, n: number, from: Vector3): { Vector3 }
	local pts = {}
	for _, spot in spots do table.insert(pts, (spot :: Attachment).WorldPosition) end
	table.sort(pts, function(a, b) return (a - from).Magnitude < (b - from).Magnitude end)
	local best = { [1] = pts[1] }
	local dist = {}
	for i, q in pts do dist[i] = (q - pts[1]).Magnitude end
	for k = 2, math.min(n, #pts) do
		local far, at = -1, 1
		for i, d in dist do
			if d > far then far, at = d, i end
		end
		best[k] = pts[at]
		for i, q in pts do dist[i] = math.min(dist[i], (q - pts[at]).Magnitude) end
	end
	table.sort(best, function(a, b) return (a - from).Magnitude < (b - from).Magnitude end)
	return best
end

local function build()
	local run = RunManager.Run
	local r = Random.new(run.seed)
	local id = 0
	Flock.Bounds = {}
	for p, def in Config.Pastures do
		Flock.ByPasture[p] = {}
		local pf = workspace.Farm:FindFirstChild(def.folder) :: Folder
		local zone = pf:FindFirstChild("SheepZone") :: BasePart
		Flock.Bounds[p] = {
			x0 = zone.Position.X - zone.Size.X / 2 + 12, x1 = zone.Position.X + zone.Size.X / 2 - 12,
			z0 = zone.Position.Z - zone.Size.Z / 2 + 12, z1 = zone.Position.Z + zone.Size.Z / 2 - 12,
		}
		readObstacles(p, pf)
		local spots = (pf:FindFirstChild("SheepSpawns") :: BasePart):GetChildren()
		table.sort(spots, function(a, b) return a.Name < b.Name end)
		local types = {}
		for _, m in def.mix do
			for _ = 1, m[2] do table.insert(types, m[1]) end
		end
		-- the smallest sheep stand nearest the way in, so a field starts easy and grows. In the first field that is between the spawn and the press,
		-- so the first wool is on the way to the first coin.
		local entry
		if p == 1 then
			local spawnAt = (workspace.Farm:FindFirstChild("SpawnLocation") :: BasePart).Position
			local pad = (pf:FindFirstChild("Working") :: Folder):FindFirstChild("DropPad1") :: Model
			entry = spawnAt:Lerp(pad:GetPivot().Position, 0.5)
		else
			entry = Flock.Entry(p)
		end
		-- no sheep starts inside a building. In the first field (the tutorial) none starts hidden behind one as seen from the spawn,
		-- so the guide arrow never points through a wall (owner, 2026-11-09).
		local view: RaycastParams? = nil
		local eye = Vector3.zero
		if p == 1 then
			local walls = {}
			for _, m in (pf:FindFirstChild("Working") :: Folder):GetChildren() do
				if not string.find(m.Name, "Pad") then table.insert(walls, m) end
			end
			view = RaycastParams.new()
			view.FilterType = Enum.RaycastFilterType.Include
			view.FilterDescendantsInstances = walls
			eye = (workspace.Farm:FindFirstChild("SpawnLocation") :: BasePart).Position + Vector3.new(0, 4, 0)
		end
		local clear = {}
		for _, spot in spots do
			local at = (spot :: Attachment).WorldPosition
			local ok = true
			for _, o in Flock.Obstacles[p] do
				if (at.X - o[1]) ^ 2 + (at.Z - o[2]) ^ 2 < (o[3] + 4) ^ 2 then ok = false end
			end
			if ok and view then
				local to = at + Vector3.new(0, 3, 0)
				ok = workspace:Raycast(eye, to - eye, view) == nil
			end
			if ok then table.insert(clear, spot) end
		end
		-- every sheep in the mix is placed, because the gate counts them all. Spots are shared only if a field has too few.
		if #types > 0 then
			local homes = spreadSpots(clear, #types, entry)
			for i, t in types do
				id += 1
				local k = (i - 1) % #homes + 1
				local at = homes[k] + (if i > #homes then Vector3.new(r:NextNumber(-4, 4), 0, r:NextNumber(-4, 4)) else Vector3.zero)
				addSheep(id, p, t, rollMutation(r, run.luck or 1), at, run.masks[tostring(id)])
			end
		end
		task.wait()
	end
	local mega = workspace.Farm.Pasture8_GoldenSummit:FindFirstChild("MegaRam") :: Model
	Flock.Mega = mega
	local megaT = Config.SheepByName.MegaRam
	addSheep(Config.MegaId, 8, megaT, 1, mega:GetPivot().Position, run.masks[tostring(Config.MegaId)])
	Flock.Sheep[Config.MegaId].stopped = true
	-- the Mega Ram does not wander like the rest: it walks its lap (MegaServer)
	local list = Flock.ByPasture[8]
	table.remove(list, #list)
	mega.Parent = nil
end

function Flock.Init()
	folder = Instance.new("Folder")
	folder.Name = "Flock"
	folder.Parent = ReplicatedStorage
	for t = 1, #Config.Sheep do
		Flock.Offsets[t] = tuftOffsets(t)
		local tmpl = ReplicatedStorage.Assets.Sheep:FindFirstChild("Sheep_" .. Config.Sheep[t].id) :: Model
		local e = tmpl:GetExtentsSize()
		Flock.Radius[t] = math.max(e.X, e.Z) / 2
	end
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = { workspace.Farm.Ground }
end

function Flock.Start()
	local function go()
		build()
		task.spawn(function()
			local step = Config.Wander.tick
			while true do
				task.wait(step)
				tick(os.clock())
			end
		end)
	end
	if RunManager.Run.begun then go() else RunManager.Started:Connect(go) end
end

return Flock
