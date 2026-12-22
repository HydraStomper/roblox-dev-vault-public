--!strict
-- RaceService (server, mode Racing): GREY BOX practice against the clock on the sea road.
-- The circuit: east up the city side, a U-turn through a gap opened in the median at the far end, west back down
-- the sea side, a U-turn at the near end, and over the start line again. Seven gates in order (big yellow arches;
-- the one to drive through next glows green on the player's own screen). A lap counts only through every gate in
-- order, timed by the server. 8 supercars to choose from: the same car and the same speed, only the paint differs.
-- Laps roll on until the player quits or gets out. +10 coins a lap, +20 for a new best; best lap saved as raceBest
-- (seconds; not for a player who used the admin panel).
-- Art: gate arches, the wide U-turn arch, the start gantry and tyre walls come from ServerStorage.CityKit (R01-R04, owner's
-- yes 2026-11-13); without them the grey-box arches are built. The gantry has five start lamps (StartLamp1-5, see-through
-- here); RaceController lights them on the racer's own screen during the countdown.
-- RACE vs BOTS (Phase 11): { action = "start", mode = "race", diff = "EASY"|"MEDIUM"|"HARD" } puts 3 computer racers on the
-- grid (Shared.RaceBots: a distance along the circuit, not physics cars) for 3 laps. The server moves them (speed =
-- difficulty x U-turn profile; EASY/MEDIUM slow down now and then; a bot far AHEAD of the player eases off, never the
-- other way round), decides the position, and pays the prize ONCE when the player's 3rd lap is through the finish.
-- The player's gate/speed checks stay: any rejected lap, or an admin-panel player, means no prize and no board entry.
-- Race laps pay no lap coins and do not touch the best lap; practice (no mode) is unchanged.
-- CIRCUITS (2026-11-14): Shared.RaceCircuits lists 4 circuits of the same shape on the sea road. Circuit 1 is the old one and
-- is always built (folder RaceTrack1); the others are built when someone starts on them (folder RaceTrack<id>, their two
-- median gaps opened) and taken down again when nobody is on them. Circuit 1 keeps raceBest and the "race" board; the others
-- keep their best lap in raceBests[id] (attribute RaceBest<id>) and have no board yet.
-- RAINBOW ROAD (circuit 5, sky = true): its own road in the sky (Shared.RainbowRoad), built with walls and 8 gates when someone
-- starts on it, taken down like the others. A car that falls off is put back at the last gate it drove through.
-- Remote "Race": client -> { action = "start", look = 1..8, circuit = 1..4?, mode = "race"?, diff = "EASY"|"MEDIUM"|"HARD"? } | { action = "quit" }
--                server -> { type = "Countdown", circuit, track } | { type = "Go" } | { type = "Gate", next, total } | { type = "Lap", ... } | { type = "Ended" }
--                       | { type = "BotsInit", ... } | { type = "Bots", t, s, m, place, lap } | { type = "Finish", place, coins, bonus, ... }
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local VehicleConfig = require(ReplicatedStorage.Shared.VehicleConfig)
local PlayerData = require(script.Parent.PlayerData)
local Leaderboard = require(script.Parent.LeaderboardService)
local RaceBots = require(ReplicatedStorage.Shared.RaceBots)
local RoadSpec = require(ReplicatedStorage.Shared.RoadSpec)
local RaceCircuits = require(ReplicatedStorage.Shared.RaceCircuits)
-- Not included in the public vault: Shared.RainbowRoad held the sky circuit's centre line (traced from a
-- model that can't be shared). Give it your own `points`, `TURNS`, `WIDTH`, `FLOOR`, `BOT_PACE`, `lane` and `frame`.
local RainbowRoad = require(ReplicatedStorage.Shared.RainbowRoad)

local RaceService = {}
-- QuestService sets this: quest/badge events (player, "lap", 1) and (player, "race", place)
RaceService.onEvent = nil :: ((player: Player, kind: string, value: number) -> ())?
local LOOKS = {
	Color3.fromRGB(220, 40, 40), Color3.fromRGB(30, 110, 230), Color3.fromRGB(120, 210, 40), Color3.fromRGB(240, 190, 30),
	Color3.fromRGB(240, 240, 245), Color3.fromRGB(30, 34, 50), Color3.fromRGB(255, 130, 20), Color3.fromRGB(240, 90, 170),
}
local LAP_COINS, BEST_COINS = 10, 20
local MIN_LAP = 8 -- seconds: anything faster is not a real lap
-- plausibility (the car is owned by the client, so the server checks what it can see; only clearly impossible laps fail)
local SPEED_SLACK = 1.6 -- x the car's top speed: bumps, ramps and boost never reach this
local JUMP_SLACK = 20 -- studs of extra room per step before a jump counts as a teleport
local LEG_SLACK = 30 -- studs: gate regions are wide, so the car can trigger a gate off its centre

-- bots (placeholder prizes, checked with design/alexandria_race_sim.py): speed = share of the 100 % pace; miss = slow-downs
-- ({ slow = speed factor, dur = seconds range, gap = seconds between them }); prizes = 1st, 2nd, 3rd, 4th
type Diff = { speed: number, prizes: { number }, slow: number?, dur: { number }?, gap: { number }? }
local DIFFS: { [string]: Diff } = {
	EASY = { speed = 0.78, prizes = { 40, 25, 15, 10 }, slow = 0.5, dur = { 1, 1.6 }, gap = { 7, 12 } },
	MEDIUM = { speed = 0.92, prizes = { 90, 55, 30, 10 }, slow = 0.8, dur = { 0.7, 1 }, gap = { 14, 20 } },
	HARD = { speed = 1.24, prizes = { 160, 100, 55, 10 } },
}
local WIN_BOARD = { EASY = "winE", MEDIUM = "winM", HARD = "winH" }
local FIRST_WIN_BONUS = 0.5 -- first win per difficulty per UTC day pays this much extra
local BOT_LANES = { RoadSpec.LANE_INNER, RoadSpec.LANE_OUTER, RoadSpec.LANE_MID } -- studs from the road centre; the player starts on the middle one, 30 studs behind the line
local BOT_GRID = { -52, -52, -74 } -- start distances behind the line (the player stands at -30)
local BOT_NAMES = { "BLAZE", "NITRO", "ZOOM" }
local RB_GAP, RB_SPAN, RB_MAX = 0.03, 0.3, 0.18 -- a bot more than 0.03 laps ahead of the player eases off (at most 18 %)

type Bot = { name: string, path: RaceBots.Path, s: number, mul: number, slowUntil: number, nextMiss: number, finishT: number? }
type Race = { diff: string, pp: RaceBots.Path, bots: { Bot }, s: number, laps: number, bad: boolean, done: boolean, lastSend: number, lastT: number }
type Gate = { cf: CFrame, half: Vector3 }
type Track = { c: RaceCircuits.Circuit, folder: Folder, gates: { Gate }, restore: { { part: BasePart, i: number } } }
type Run = { car: Model, hull: BasePart, nextGate: number, lapStart: number, racing: boolean, top: number, lastPos: Vector3, lastT: number,
	moved: number, legT: number, legFrom: number, bad: boolean, race: Race?, track: Track }
local botPaths: { [number]: { [number]: RaceBots.Path } } = {} -- [circuit][lane]
local botWire: { [number]: { [number]: { pts: { Vector3 }, turn: { number } } } } = {}
local tracks: { [number]: Track } = {}
local original: { [BasePart]: { cc: boolean, tr: number } } = {} -- a median part's look before any circuit opened it
local runs: { [Player]: Run } = {}
local pieces: { [number]: Model } = {}
local remote: RemoteEvent
-- the track being built: arch() and part() add to these two (set by buildTrack)
local gates: { Gate } = {}
local folder: Folder

local function piece(i: number): CFrame
	return pieces[i]:GetPivot()
end

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do (p :: any)[k] = v end
	p.Parent = folder
	return p
end

-- a copy of an art template from ServerStorage.CityKit, or nil (then the grey box is used)
local function art(name: string): Model?
	local kit = ServerStorage:FindFirstChild("CityKit")
	local t = kit and kit:FindFirstChild(name)
	return if t and t:IsA("Model") then t:Clone() else nil
end

-- words on a banner face: one or more labels side by side (x = left edge, w = width, both 0..1)
local function words(part: BasePart, face: Enum.NormalId, items: { { x: number, w: number, text: string } })
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.LightInfluence = 0.3
	for _, it in items do
		local t = Instance.new("TextLabel")
		t.Position = UDim2.fromScale(it.x, 0.12); t.Size = UDim2.fromScale(it.w, 0.76); t.BackgroundTransparency = 1
		t.TextScaled = true; t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.fromRGB(255, 205, 40); t.Text = it.text
		t.Parent = sg
	end
	sg.Parent = part
end

-- an arch across the road: two posts and a banner; the gate region is a box round it
local function arch(n: number, cf: CFrame, width: number, label: string)
	local tpl = if label == "START / FINISH" then art("R02_Gantry") elseif width > 40 then art("R04_GateWide") else art("R01_Gate")
	if tpl and tpl.PrimaryPart then
		tpl.Name = "Gate" .. n
		local start = label == "START / FINISH"
		-- the gantry's lamps face its -Z; turned round, they face the cars coming up to the line
		tpl:PivotTo(if start then cf * CFrame.Angles(0, math.pi, 0) else cf)
		local banner = tpl:FindFirstChild(if start then "Beam" else "Banner")
		if banner and banner:IsA("BasePart") then
			banner.Name = "Banner" -- RaceController finds the banner by this name to make the next gate glow
			banner:SetAttribute("BaseColor", banner.Color)
			if start then
				words(banner, Enum.NormalId.Front, { { x = 0.03, w = 0.26, text = "START" }, { x = 0.71, w = 0.26, text = "FINISH" } })
			else
				words(banner, Enum.NormalId.Front, { { x = 0.1, w = 0.8, text = label } })
				words(banner, Enum.NormalId.Back, { { x = 0.1, w = 0.8, text = label } })
			end
		end
		if start then
			local root = tpl.PrimaryPart :: BasePart
			for i = 1, 5 do
				local lamp = Instance.new("Part")
				lamp.Name = "StartLamp" .. i
				lamp.Shape = Enum.PartType.Cylinder
				lamp.Size = Vector3.new(0.2, 1.5, 1.5)
				lamp.CFrame = root.CFrame * CFrame.new(6.4 - (i - 1) * 3.2, 21, -2.5) * CFrame.Angles(0, math.rad(90), 0)
				lamp.Material = Enum.Material.Neon; lamp.Color = Color3.fromRGB(255, 40, 30); lamp.Transparency = 1
				lamp.Anchored = true; lamp.CanCollide = false; lamp.CanQuery = false; lamp.CanTouch = false; lamp.CastShadow = false
				lamp.Parent = tpl
			end
		end
		tpl.Parent = folder
		table.insert(gates, { cf = cf, half = Vector3.new(width / 2 + 1, 12, 9) })
		return
	end
	local model = Instance.new("Model")
	model.Name = "Gate" .. n
	local yel, blk = Color3.fromRGB(255, 205, 40), Color3.fromRGB(20, 20, 24)
	for _, x in { -width / 2, width / 2 } do
		local post = part({ Name = "Post", Size = Vector3.new(1.6, 16, 1.6), CFrame = cf * CFrame.new(x, 8, 0), Color = blk, CanCollide = false })
		post.Parent = model
	end
	local banner = part({ Name = "Banner", Size = Vector3.new(width + 1.6, 3, 1), CFrame = cf * CFrame.new(0, 15, 0), Color = yel, CanCollide = false,
		Material = Enum.Material.SmoothPlastic })
	banner.Parent = model
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.CanvasSize = Vector2.new(width * 30, 90)
		sg.Parent = banner
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = Enum.Font.FredokaOne
		t.TextColor3 = blk; t.Text = label
		t.Parent = sg
	end
	model.Parent = folder
	table.insert(gates, { cf = cf, half = Vector3.new(width / 2 + 1, 12, 9) })
end

local RAINBOW = { Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 150, 40), Color3.fromRGB(255, 225, 50), Color3.fromRGB(80, 220, 90),
	Color3.fromRGB(60, 170, 255), Color3.fromRGB(120, 90, 255), Color3.fromRGB(220, 90, 255) }
local SKY_GATES = 8

-- Rainbow Road: a band of colour between every two points of the centre line, a glowing wall each side, 8 gates
local function buildSky()
	local road = Instance.new("Model")
	road.Name = "Road"
	road.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- a fast car must never reach road that has not streamed in
	local pts = RainbowRoad.points
	local w = RainbowRoad.WIDTH
	for i, a in pts do
		local b = pts[i % #pts + 1]
		local len = (b - a).Magnitude + 3 -- overlap so bends and slope changes leave no gap
		local cf = CFrame.lookAt((a + b) / 2, b)
		local p = part({ Name = "Band", Size = Vector3.new(w, 2, len), CFrame = cf * CFrame.new(0, -1, 0), Color = RAINBOW[(i - 1) % #RAINBOW + 1],
			Material = Enum.Material.SmoothPlastic })
		p.Parent = road
		for _, x in { -w / 2 - 0.5, w / 2 + 0.5 } do
			local wall = part({ Name = "Wall", Size = Vector3.new(1, 5, len), CFrame = cf * CFrame.new(x, 1.5, 0), Color = Color3.fromRGB(255, 245, 190),
				Material = Enum.Material.Neon, CastShadow = false })
			wall.Parent = road
		end
	end
	road.Parent = folder
	for n = 1, SKY_GATES do
		local i = if n == SKY_GATES then 1 else math.floor(n * #pts / SKY_GATES) + 1
		arch(n, RainbowRoad.frame(i), RainbowRoad.WIDTH + 2, if n == SKY_GATES then "START / FINISH" else "GATE " .. n)
	end
end

-- one circuit's gates, U-turn gaps and tyre walls in its own folder (RaceTrack<id>)
local function buildTrack(c: RaceCircuits.Circuit): Track
	local t: Track = { c = c, folder = Instance.new("Folder"), gates = {}, restore = {} }
	t.folder.Name = "RaceTrack" .. c.id
	folder, gates = t.folder, t.gates
	if c.sky then
		buildSky()
		t.folder.Parent = Workspace
		tracks[c.id] = t
		return t
	end
	-- open the median at both ends for the U-turns, with a flat patch of road where it was (put back by dropTrack)
	for _, i in { c.near, c.far } do
		for _, d in pieces[i]:GetDescendants() do
			if d:IsA("BasePart") and (d.Name == "Collider" or d.Name == "Median" or d.Name == "Kerb")
				and math.abs(piece(i):PointToObjectSpace(d.Position).X) < 5 then
				if not original[d] then original[d] = { cc = d.CanCollide, tr = d.Transparency } end
				table.insert(t.restore, { part = d, i = i })
				d.CanCollide = false
				d.Transparency = 1
			end
		end
		part({ Name = "TurnPatch", Size = Vector3.new(12, 0.2, 64), CFrame = piece(i) * CFrame.new(0, -0.08, 0), Color = Color3.fromRGB(60, 62, 70),
			Material = Enum.Material.Asphalt })
	end
	-- gates in driving order; the last one is the start/finish line
	local half = RoadSpec.GATE_WIDTH / 2
	local gc = RoadSpec.GATE_CENTRE
	arch(1, piece(c.g[1]) * CFrame.new(gc, 0, 0), half * 2, "GATE 1")
	arch(2, piece(c.g[2]) * CFrame.new(gc, 0, 0), half * 2, "GATE 2")
	arch(3, piece(c.far) * CFrame.Angles(0, math.rad(90), 0), 60, "TURN")
	arch(4, piece(c.g[2]) * CFrame.new(-gc, 0, 0) * CFrame.Angles(0, math.pi, 0), half * 2, "GATE 4")
	arch(5, piece(c.g[1]) * CFrame.new(-gc, 0, 0) * CFrame.Angles(0, math.pi, 0), half * 2, "GATE 5")
	arch(6, piece(c.near) * CFrame.Angles(0, math.rad(90), 0), 60, "TURN")
	arch(7, piece(c.start) * CFrame.new(gc, 0, 0), half * 2, "START / FINISH")
	-- the turn gates sit lengthways over the median gap: make their region cover the whole gap
	gates[3].half = Vector3.new(34, 12, 8)
	gates[6].half = Vector3.new(34, 12, 8)
	-- tyre walls on the median just past each U-turn gap, to guide the turn
	for _, i in { c.near, c.far } do
		for _, z in { -40, 40 } do
			local wall = art("R03_TyreWall")
			if wall then
				wall:PivotTo(piece(i) * CFrame.new(0, 0.6, z) * CFrame.Angles(0, math.rad(90), 0))
				wall.Parent = folder
			end
		end
	end
	t.folder.Parent = Workspace
	tracks[c.id] = t
	return t
end

-- take a circuit down when nobody races on it (circuit 1 always stays)
local function dropTrack(id: number)
	local t = tracks[id]
	if id == 1 or not t then return end
	for _, r in runs do
		if r.track == t then return end
	end
	tracks[id] = nil
	for _, r in t.restore do
		local shared = false -- another live circuit turns on this piece too: leave its gap open
		for _, o in tracks do
			if o.c.near == r.i or o.c.far == r.i then shared = true end
		end
		local o = original[r.part]
		if not shared and o then
			r.part.CanCollide = o.cc
			r.part.Transparency = o.tr
			original[r.part] = nil
		end
	end
	t.folder:Destroy()
end

local function build(): boolean
	local road = Workspace:FindFirstChild("SeaFrontSlice") and (Workspace :: any).SeaFrontSlice:FindFirstChild("Road")
	if not road then return false end
	for _, m in road:GetChildren() do
		local i = m:GetAttribute("Index")
		if typeof(i) == "number" and m:IsA("Model") then pieces[i] = m end
	end
	for _, c in RaceCircuits do
		if c.sky then continue end
		for _, i in { c.near, c.start, c.far, c.g[1], c.g[2] } do
			if not pieces[i] then return false end
		end
	end
	local first = RaceCircuits[1]
	buildTrack(first)
	-- players stand on the pavement by circuit 1's start
	for _, s in Workspace:GetChildren() do
		if s:IsA("SpawnLocation") then s.Enabled = false end
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "RaceSpawn"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = piece(first.start) * CFrame.new(RoadSpec.SIDEWALK_PIVOT, 0.8, 10)
	spawn.Anchored = true; spawn.CanCollide = false; spawn.CanQuery = false; spawn.Transparency = 1; spawn.Duration = 0
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then decal:Destroy() end
	spawn.Parent = Workspace
	return true
end

local function inside(g: Gate, pos: Vector3): boolean
	local rel = g.cf:PointToObjectSpace(pos)
	return math.abs(rel.X) < g.half.X and math.abs(rel.Y - 4) < g.half.Y and math.abs(rel.Z) < g.half.Z
end

local function stop(player: Player, tell: boolean)
	local run = runs[player]
	runs[player] = nil
	if run then
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		if hum and hum.SeatPart and hum.SeatPart:IsDescendantOf(run.car) then hum.Sit = false end
		task.delay(0.2, function()
			if run.car.Parent then run.car:Destroy() end
			dropTrack(run.track.c.id)
		end)
	end
	if tell then remote:FireClient(player, { type = "Ended" }) end
end

-- best practice lap on a circuit: circuit 1 in raceBest (as before), the others in raceBests[id] (attribute RaceBest<id>)
local function bestLap(player: Player, cid: number): number
	local data = PlayerData.Get(player)
	if not data then return 0 end
	if cid == 1 then return data.raceBest :: number end
	local all = data.raceBests
	return if type(all) == "table" and type(all[tostring(cid)]) == "number" then all[tostring(cid)] else 0
end

local function setBest(player: Player, cid: number, t: number)
	local data = PlayerData.Get(player)
	if not data then return end
	if cid == 1 then
		PlayerData.Set(player, "raceBest", t)
		return
	end
	local all = if type(data.raceBests) == "table" then data.raceBests else {}
	all[tostring(cid)] = t -- string keys: a DataStore table must not mix number keys with gaps
	PlayerData.Set(player, "raceBests", all)
	player:SetAttribute("RaceBest" .. cid, t)
end

local function standing(race: Race): number
	local mine = race.s / race.pp.length
	local place = 1
	for _, b in race.bots do
		if b.finishT or b.s / b.path.length > mine then place += 1 end
	end
	return place
end

local function snapshot(player: Player, race: Race)
	local s, m = {}, {}
	for i, b in race.bots do
		s[i] = b.s
		m[i] = b.mul
	end
	remote:FireClient(player, { type = "Bots", t = Workspace:GetServerTimeNow(), s = s, m = m, place = standing(race), lap = math.min(RaceBots.LAPS, race.laps + 1) })
end

local function between(range: { number }): number
	return range[1] + math.random() * (range[2] - range[1])
end

-- the bots' share of a step: progress of the player along the circuit, then every bot moves along its path
local function stepRace(player: Player, run: Run, race: Race, now: number)
	local dt = math.min(now - race.lastT, 0.1)
	race.lastT = now
	local pp = race.pp
	local here = RaceBots.project(pp, run.hull.Position, race.s)
	race.s = math.max(race.s, here + math.floor((race.s - here) / pp.length + 0.5) * pp.length)
	local d = DIFFS[race.diff]
	local mine = race.s / pp.length
	for _, b in race.bots do
		local mul = d.speed * (if run.track.c.sky then RainbowRoad.BOT_PACE else 1)
		if d.slow and d.dur and d.gap then
			if now >= b.nextMiss then
				b.slowUntil = now + between(d.dur)
				b.nextMiss = b.slowUntil + between(d.gap)
			end
			if now < b.slowUntil then mul *= d.slow end
		end
		local ahead = b.s / b.path.length - mine
		if ahead > RB_GAP then mul *= 1 - RB_MAX * math.min(1, (ahead - RB_GAP) / RB_SPAN) end
		b.mul = mul
		b.s += b.path.base * mul * RaceBots.factor(b.path, b.s) * dt
		if not b.finishT and b.s >= RaceBots.LAPS * b.path.length then b.finishT = now end
	end
	if now - race.lastSend >= 0.5 then
		race.lastSend = now
		snapshot(player, race)
	end
end

-- the player's 3rd lap is through the line: place = 1 + the bots that finished first; prize paid here, once
local function finishRace(player: Player, run: Run, race: Race)
	if race.done then return end
	race.done = true
	local place = 1
	for _, b in race.bots do
		if b.finishT then place += 1 end
	end
	local admin = player:GetAttribute("AdminTouched") == true
	local valid = not race.bad and not admin
	local coins, bonus = 0, 0
	local data = PlayerData.Get(player)
	if valid and data then
		coins = DIFFS[race.diff].prizes[place]
		if place == 1 then
			local day = os.time() // 86400
			local days: { [string]: number } = if type(data.raceDay) == "table" then data.raceDay else {}
			if days[race.diff] ~= day then
				bonus = math.floor(coins * FIRST_WIN_BONUS)
				days[race.diff] = day
				PlayerData.Set(player, "raceDay", days)
			end
			Leaderboard.submit(player, WIN_BOARD[race.diff], 1)
		end
		PlayerData.AddCoins(player, coins + bonus)
		if RaceService.onEvent then RaceService.onEvent(player, "race", place) end
	end
	local others = table.clone(race.bots)
	table.sort(others, function(a: Bot, b: Bot)
		if (a.finishT ~= nil) ~= (b.finishT ~= nil) then return a.finishT ~= nil end
		if a.finishT and b.finishT then return a.finishT < b.finishT end
		return a.s / a.path.length > b.s / b.path.length
	end)
	local order = {}
	for _, b in others do table.insert(order, b.name) end
	table.insert(order, place, "YOU")
	remote:FireClient(player, { type = "Finish", diff = race.diff, place = place, coins = coins, bonus = bonus, valid = valid,
		reason = if admin then "admin" elseif race.bad then "lap" else "", order = order })
	stop(player, false)
end

local function start(player: Player, look: number, cid: number, diff: string?)
	if runs[player] then return end
	local c = RaceCircuits[cid]
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local template = ServerStorage:FindFirstChild("TestVehicles") and (ServerStorage :: any).TestVehicles:FindFirstChild("Supercar")
	if not hum or hum.Health <= 0 or not template then return end
	local car = template:Clone() :: Model
	car.Name = player.Name .. "_RaceCar"
	car:SetAttribute("Owner", player.UserId)
	local paint = car:FindFirstChild("Paint")
	if paint and paint:IsA("BasePart") then paint.Color = LOOKS[math.clamp(look, 1, #LOOKS)] end
	local track = tracks[cid] or buildTrack(c)
	local sky = RainbowRoad.points
	local at = if c.sky then CFrame.lookAt(sky[#sky], sky[1]) * CFrame.new(0, 3, 0) -- the last point, tilted up the slope to the line
		else piece(c.start) * CFrame.new(RoadSpec.GATE_CENTRE, 2.5, 30)
	pcall(function() player:RequestStreamAroundAsync(at.Position, 5) end) -- the circuit may be far from where the player stands
	car:PivotTo(at)
	car.Parent = track.folder
	local hull = car.PrimaryPart :: BasePart
	local seat = car:FindFirstChild("DriveSeat") :: VehicleSeat
	if hum.Sit then hum.Sit = false end
	task.wait(0.1)
	seat:Sit(hum)
	local cfg = VehicleConfig.get(car:GetAttribute("Config") :: string)
	local last = #track.gates -- the start/finish gate
	local run: Run = { car = car, hull = hull, nextGate = last, lapStart = 0, racing = false, top = if cfg then cfg.topSpeed else 110,
		lastPos = hull.Position, lastT = os.clock(), moved = 0, legT = os.clock(), legFrom = last, bad = false, track = track }
	runs[player] = run
	if diff then
		-- three of the other seven looks, on the grid behind the line (the player stands at -30)
		local bots: { Bot } = {}
		local grid, names, colors, wire = {}, {}, {}, {}
		for i = 1, #LOOKS do
			local n = #bots + 1
			if i ~= look and n <= 3 then
				local lane = BOT_LANES[n]
				table.insert(bots, { name = BOT_NAMES[n], path = botPaths[cid][lane], s = BOT_GRID[n], mul = 0, slowUntil = 0, nextMiss = math.huge })
				table.insert(names, BOT_NAMES[n]); table.insert(colors, LOOKS[i]); table.insert(grid, BOT_GRID[n])
				table.insert(wire, botWire[cid][lane])
			end
		end
		run.race = { diff = diff, pp = botPaths[cid][BOT_LANES[3]], bots = bots, s = -30, laps = 0, bad = false, done = false, lastSend = 0, lastT = os.clock() }
		remote:FireClient(player, { type = "BotsInit", diff = diff, names = names, colors = colors, grid = grid, paths = wire })
	end
	remote:FireClient(player, { type = "Countdown", total = #track.gates, circuit = cid, track = track.folder.Name })
	task.wait(0.5)
	hull.Anchored = true
	task.wait(3)
	if runs[player] ~= run then return end
	hull.Anchored = false
	pcall(function() hull:SetNetworkOwner(player) end) -- anchoring handed the car back to the server
	run.racing = true
	run.lastPos = hull.Position; run.lastT = os.clock(); run.legT = os.clock(); run.moved = 0; run.bad = false
	-- the first lap starts at the start line: the car is lined up just behind it
	run.nextGate = last
	run.lapStart = 0
	local race = run.race
	if race then
		race.lastT = os.clock()
		local gap = DIFFS[race.diff].gap
		for _, b in race.bots do b.nextMiss = if gap then os.clock() + between(gap) else math.huge end
	end
	remote:FireClient(player, { type = "Go" })
end

local function step()
	local now = os.clock()
	for player, run in runs do
		if not run.racing then continue end
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		if not run.car.Parent or not hum or hum.SeatPart == nil then
			stop(player, true)
			continue
		end
		-- off the rainbow: back on the road at the last gate, facing the right way (not a cheat: the leg is driven again)
		if run.track.c.sky and run.hull.Position.Y < RainbowRoad.FLOOR then
			run.car:PivotTo(run.track.gates[run.legFrom].cf * CFrame.new(0, 3, 0))
			run.hull.AssemblyLinearVelocity = Vector3.zero
			run.hull.AssemblyAngularVelocity = Vector3.zero
			run.lastPos = run.hull.Position; run.lastT = now
			continue
		end
		-- distance the car really drove: a jump far beyond top speed is a teleport and spoils this lap
		local pos = run.hull.Position
		local d = (pos - run.lastPos).Magnitude
		if d > run.top * SPEED_SLACK * (now - run.lastT) + JUMP_SLACK then run.bad = true else run.moved += d end
		run.lastPos = pos; run.lastT = now
		if run.race then stepRace(player, run, run.race, now) end
		local gates = run.track.gates
		local g = gates[run.nextGate]
		if not g or not inside(g, pos) then continue end
		-- this leg (previous gate -> this gate): it must be at least the road between them, and not faster than top speed
		local chord = (gates[run.legFrom].cf.Position - g.cf.Position).Magnitude - LEG_SLACK
		if chord > 0 and (run.moved < chord * 0.8 or now - run.legT < chord / (run.top * SPEED_SLACK)) then run.bad = true end
		if player:GetAttribute("AdminTouched") == true then run.bad = false end -- the admin skip is a test tool
		local fair = not run.bad
		run.bad = false; run.moved = 0; run.legT = now; run.legFrom = run.nextGate
		if run.nextGate == #gates then
			if run.lapStart > 0 then
				local t = now - run.lapStart
				local race = run.race
				if race then
					race.laps += 1
					if not fair or t < MIN_LAP then
						race.bad = true -- a race with a rejected lap pays nothing
						remote:FireClient(player, { type = "Rejected" })
					end
				elseif not fair then
					remote:FireClient(player, { type = "Rejected" }) -- friendly note; no coins, no raceBest
				elseif t >= MIN_LAP then
					local cid = run.track.c.id
					local best = bestLap(player, cid)
					local newBest = (best == 0 or t < best) and player:GetAttribute("AdminTouched") ~= true
					if newBest then
						best = math.floor(t * 100) / 100
						setBest(player, cid, best)
					end
					if cid == 1 then Leaderboard.submit(player, "race", math.floor(t * 100)) end -- the other circuits have no board yet
					local coins = LAP_COINS + (if newBest then BEST_COINS else 0)
					PlayerData.AddCoins(player, coins)
					if RaceService.onEvent then RaceService.onEvent(player, "lap", 1) end
					remote:FireClient(player, { type = "Lap", time = t, best = best, newBest = newBest, coins = coins })
				end
			end
			run.lapStart = now
			run.nextGate = 1
			if run.race and run.race.laps >= RaceBots.LAPS then
				finishRace(player, run, run.race)
				continue
			end
		else
			run.nextGate += 1
			if not fair then run.bad = true end -- carries to the finish line of this lap
		end
		remote:FireClient(player, { type = "Gate", next = run.nextGate, total = #gates, lapStart = run.lapStart > 0 })
	end
end

function RaceService.Init()
	remote = Remotes.Init({ "Race" }):FindFirstChild("Race") :: RemoteEvent
	local ok, Admin = pcall(require, script.Parent:FindFirstChild("AdminService") :: ModuleScript)
	if ok then
		Admin.Register("race_best", "BEST LAP RESET", function(p: Player)
			PlayerData.Set(p, "raceBest", 0)
			PlayerData.Set(p, "raceBests", {})
			for i = 2, #RaceCircuits do p:SetAttribute("RaceBest" .. i, 0) end
			return "Best lap cleared"
		end)
		Admin.Register("race_gate", "SKIP TO FINISH", function(p: Player)
			local run = runs[p]
			if not run then return "Not racing" end
			run.nextGate = #run.track.gates
			remote:FireClient(p, { type = "Gate", next = run.nextGate, total = #run.track.gates, lapStart = run.lapStart > 0 })
			return "Next gate: finish"
		end)
	end
end

function RaceService.Start()
	if not build() then
		warn("RaceService: no slice road; no circuit")
		return
	end
	-- bot circuits (one lane each) and the look-alike car clients draw the bots with
	for _, c in RaceCircuits do
		botPaths[c.id], botWire[c.id] = {}, {}
		for _, lane in BOT_LANES do
			local pts, turn
			if c.sky then
				pts, turn = RainbowRoad.lane(lane - RoadSpec.GATE_CENTRE), RainbowRoad.TURNS -- the mid lane is the road's centre
			else
				pts, turn = RaceBots.circuit(piece, lane, c.start, c.far, c.near)
			end
			botPaths[c.id][lane] = RaceBots.make(pts, turn)
			botWire[c.id][lane] = { pts = pts, turn = turn }
		end
	end
	local src = ServerStorage:FindFirstChild("TestVehicles") and (ServerStorage :: any).TestVehicles:FindFirstChild("Supercar")
	if src then
		local m = src:Clone()
		m.Name = "RaceBotCar"
		CollectionService:RemoveTag(m, "Vehicle")
		for _, d in m:GetDescendants() do
			if d:IsA("BaseScript") or d:IsA("Constraint") or d:IsA("VehicleSeat") or d:IsA("ParticleEmitter") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false
			end
		end
		m.Parent = ReplicatedStorage
	end
	RemoteGuard.Bind(remote, {
		minInterval = 0.5,
		validate = function(_, msg: any)
			if type(msg) ~= "table" or (msg.action ~= "start" and msg.action ~= "quit") then return false end
			if msg.look ~= nil and not RemoteGuard.IsNumber(msg.look, 1, #LOOKS) then return false end
			if msg.circuit ~= nil and not RemoteGuard.IsNumber(msg.circuit, 1, #RaceCircuits) then return false end
			return msg.mode == nil or (msg.mode == "race" and type(msg.diff) == "string" and DIFFS[msg.diff] ~= nil)
		end,
		handler = function(player: Player, msg: any)
			if msg.action == "start" then
				start(player, math.floor(msg.look or 1), math.floor(msg.circuit or 1), if msg.mode == "race" then msg.diff else nil)
			else
				stop(player, true)
			end
		end,
	})
	-- best laps of circuits 2+ as attributes once a player's data is in (circuit 1 is mirrored by PlayerData as RaceBest)
	local function mirrorBests(p: Player)
		if not p:GetAttribute("DataLoaded") then p:GetAttributeChangedSignal("DataLoaded"):Wait() end
		for i = 2, #RaceCircuits do p:SetAttribute("RaceBest" .. i, bestLap(p, i)) end
	end
	Players.PlayerAdded:Connect(mirrorBests)
	for _, p in Players:GetPlayers() do task.spawn(mirrorBests, p) end
	RunService.Heartbeat:Connect(step)
	Players.PlayerRemoving:Connect(function(p) stop(p, false) end)
end

return RaceService
