--!strict
-- BikeService (server, mode Bike): Sea Road Dash, the endless bike run on the sea road.
-- GO -> a bike (ServerStorage.Bikes: the one chosen in the garage, else Commuter) appears on the road at the start and the
-- rider sits on it. The rider holds GAS, steers, brakes and pulls wheelies through the
-- traffic. At the far end the road goes into a dark tunnel and the client moves the bike back to the start tunnel,
-- so the road never ends.
-- The server owns the score: distance from the bike's own speed along the road (capped at the bike's top speed),
-- close passes from TrafficService (checked on the server, x1..x3 chain), wheelie seconds: the client only claims them
-- and the server pays at most what it can see (MAX_WHEELIE_SHARE of the seconds the bike really moved, and WHEELIE_RUN_CAP). A crash (the client's word: it touched a car, or the rider got off, or the bike fell) ends the run:
-- a soft tumble with stars, then the result card and GO AGAIN. Coins for the run, best saved as bikeBest (not for a
-- player who used the admin panel: AdminTouched).
-- Remote "Bike": client -> { action = "start" } | { action = "crash", wheelie = seconds }
--               server -> { type = "Started" } | { type = "Pass", points, chain } | { type = "Result", ... }
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local VehicleConfig = require(ReplicatedStorage.Shared.VehicleConfig)
local RoadSpec = require(ReplicatedStorage.Shared.RoadSpec)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)
local Leaderboard = require(script.Parent.LeaderboardService)

local BikeService = {}
-- QuestService sets this: quest/badge events (player, "run", points)
BikeService.onEvent = nil :: ((player: Player, kind: string, value: number) -> ())?
local START_PIECE = 2
local LANE_X = RoadSpec.LANE_MID -- between the middle lane and the kerb lane
local STUDS_PER_METRE = 4
local PASS_POINTS = 50 -- x the chain
local WHEELIE_POINTS = 20 -- a second
local COINS_PER_POINTS = 40 -- 1 coin for every 40 points
local MAX_COINS = 80
local MAX_WHEELIE_SHARE = 0.5 -- of the seconds the bike really moved (server-measured)
local WHEELIE_RUN_CAP = 25 -- seconds paid per run, however long the claim
local MOVING_SPEED = 15 -- studs/s along the road that counts as moving
local MIN_RUN = 1.5 -- seconds before a crash counts (getting on the bike can wobble)

type Run = { bike: Model, hull: BasePart, start: number, dist: number, passPts: number, passes: number, over: boolean, top: number, moving: number }
local runs: { [Player]: Run } = {}
local pieces: { CFrame } = {}
local lastPiece = 0
local traffic: any
local remote: RemoteEvent
local folder: Folder

local function scan()
	local road = Workspace:FindFirstChild("SeaFrontSlice") and (Workspace :: any).SeaFrontSlice:FindFirstChild("Road")
	if not road then return end
	for _, m in road:GetChildren() do
		local i = m:GetAttribute("Index")
		if typeof(i) == "number" and m:IsA("Model") then pieces[i] = m:GetPivot(); lastPiece = math.max(lastPiece, i) end
	end
end

-- the way the road runs (forward) at a point
local function roadDir(pos: Vector3): Vector3
	local best, bd = pieces[1], math.huge
	for _, cf in pieces do
		local d = (cf.Position - pos).Magnitude
		if d < bd then best, bd = cf, d end
	end
	return if best then best.LookVector else Vector3.xAxis
end

-- the road piece with the most clear lane ahead right now (cars move on server time), so a run starts in clear road
local function startPiece(): number
	if not traffic then return START_PIECE end
	local t = Workspace:GetServerTimeNow() + 0.6
	local best, bestGap = START_PIECE, -1
	for i = START_PIECE, lastPiece - 4 do
		local cf = pieces[i]
		local gap = if cf then traffic.clearGap(cf * CFrame.new(LANE_X, 0, 0), t, 80, 2.5) else -1
		if gap > bestGap then best, bestGap = i, gap end
	end
	return best
end

local function clear(player: Player)
	local run = runs[player]
	if run and run.bike.Parent then run.bike:Destroy() end
	runs[player] = nil
end

local function humanoidOf(player: Player): Humanoid?
	local c = player.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function start(player: Player)
	local old = runs[player]
	if old and not old.over then return end
	clear(player)
	local hum = humanoidOf(player)
	-- the bike chosen in the Free Roam garage if it is one, else the Commuter everyone has
	local data = PlayerData.Get(player)
	local bikes = ServerStorage:FindFirstChild("Bikes")
	local template = bikes and (bikes:FindFirstChild(if data then data.taxi else "") or bikes:FindFirstChild("Commuter"))
	if not hum or hum.Health <= 0 or not template or not pieces[START_PIECE] then return end
	local bike = template:Clone() :: Model
	bike.Name = player.Name .. "_Bike"
	bike:SetAttribute("Owner", player.UserId)
	local piece = startPiece()
	bike:SetAttribute("StartPiece", piece)
	bike:PivotTo(pieces[piece] * CFrame.new(LANE_X, 2.5, 0))
	bike.Parent = folder
	local seat = bike:FindFirstChild("DriveSeat") :: VehicleSeat
	local hull = bike.PrimaryPart :: BasePart
	if hum.Sit then hum.Sit = false end
	task.wait(0.1)
	seat:Sit(hum)
	local cfg = VehicleConfig.get(bike:GetAttribute("Config") :: string)
	runs[player] = { bike = bike, hull = hull, start = os.clock(), dist = 0, passPts = 0, passes = 0, over = false,
		top = if cfg then cfg.topSpeed else 100, moving = 0 }
	remote:FireClient(player, { type = "Started" })
end

local function finish(player: Player, wheelie: number)
	local run = runs[player]
	if not run or run.over then return end
	run.over = true
	-- the client's number is only a claim: the server pays no more than a share of the time it saw the bike moving
	wheelie = math.clamp(wheelie, 0, math.min(run.moving * MAX_WHEELIE_SHARE, WHEELIE_RUN_CAP))
	local metres = math.floor(run.dist / STUDS_PER_METRE)
	local points = metres + run.passPts + math.floor(wheelie * WHEELIE_POINTS)
	local coins = math.min(MAX_COINS, points // COINS_PER_POINTS)
	if coins > 0 then PlayerData.AddCoins(player, coins) end
	Leaderboard.submit(player, "bike", points)
	if BikeService.onEvent then BikeService.onEvent(player, "run", points) end
	local data = PlayerData.Get(player)
	local best = if data then data.bikeBest :: number else 0
	local newBest = false
	if points > best and data and player:GetAttribute("AdminTouched") ~= true then
		PlayerData.Set(player, "bikeBest", points)
		best = points
		newBest = true
	end
	-- the soft tumble: the rider slides off, the bike tips over gently and is gone after a moment
	local hum = humanoidOf(player)
	if hum then hum.Sit = false end
	local hull = run.hull
	if hull.Parent then
		local v = hull.AssemblyLinearVelocity
		hull.AssemblyLinearVelocity = Vector3.new(v.X * 0.3, 8, v.Z * 0.3)
		hull.AssemblyAngularVelocity = hull.CFrame.LookVector * 3
	end
	local bike = run.bike
	task.delay(2.5, function() if bike.Parent then bike:Destroy() end end)
	remote:FireClient(player, { type = "Result", points = points, metres = metres, passes = run.passes, wheelie = math.floor(wheelie * 10) / 10,
		coins = coins, best = best, newBest = newBest, total = PlayerData.Coins(player) })
end

local function onPass(player: Player, chain: number)
	local run = runs[player]
	if not run or run.over then return end
	local pts = PASS_POINTS * chain
	run.passPts += pts
	run.passes += 1
	remote:FireClient(player, { type = "Pass", points = pts, chain = chain })
end

local function step(dt: number)
	for player, run in runs do
		if run.over then continue end
		local hull = run.hull
		local hum = humanoidOf(player)
		-- off the bike without a crash message (jumped off, reset, left): the run ends here
		if not hull.Parent or not hum or hum.SeatPart == nil and os.clock() - run.start > MIN_RUN or hull.Position.Y < -40 then
			finish(player, 0)
			continue
		end
		local forward = hull.AssemblyLinearVelocity:Dot(roadDir(hull.Position))
		run.dist += math.clamp(forward, 0, run.top * 1.15) * dt
		if forward > MOVING_SPEED then run.moving += dt end
	end
end

function BikeService.Init()
	remote = Remotes.Init({ "Bike" }):FindFirstChild("Bike") :: RemoteEvent
	folder = Instance.new("Folder")
	folder.Name = "Bikes"
	folder.Parent = Workspace
	local ok, Admin = pcall(require, script.Parent:FindFirstChild("AdminService") :: ModuleScript)
	if ok then
		Admin.Register("bikebest", "BEST TO 0", function(p: Player)
			PlayerData.Set(p, "bikeBest", 0)
			return "Best is 0"
		end)
		Admin.Register("bike500", "+500 M", function(p: Player)
			local run = runs[p]
			if not run or run.over then return "Not riding" end
			run.dist += 500 * STUDS_PER_METRE
			return "+500 m"
		end)
	end
end

function BikeService.Start()
	scan()
	-- players stand on the pavement beside the start; the old test spawn is switched off
	for _, s in Workspace:GetChildren() do
		if s:IsA("SpawnLocation") then s.Enabled = false end
	end
	if pieces[START_PIECE] then
		local s = Instance.new("SpawnLocation")
		s.Name = "BikeSpawn"
		s.Size = Vector3.new(8, 1, 8)
		s.CFrame = pieces[START_PIECE] * CFrame.new(RoadSpec.SIDEWALK_PIVOT, 0.8, 0)
		s.Anchored = true; s.CanCollide = false; s.CanQuery = false; s.Transparency = 1; s.Duration = 0
		local decal = s:FindFirstChildOfClass("Decal")
		if decal then decal:Destroy() end
		s.Parent = Workspace
	end
	-- the far tunnel's wall stops taxis in Free Roam; here the bike rides on into the dark and loops back
	local stop: any = Workspace:FindFirstChild("SeaFrontSlice") and (Workspace :: any).SeaFrontSlice:FindFirstChild("Edge")
	stop = stop and stop:FindFirstChild("TunnelEast")
	stop = stop and stop:FindFirstChild("Stop")
	if stop and stop:IsA("BasePart") then stop.CanCollide = false end
	local ok, TrafficService = pcall(require, script.Parent:FindFirstChild("TrafficService") :: ModuleScript)
	if ok then
		TrafficService.onPass = onPass
		traffic = TrafficService
	end
	RemoteGuard.Bind(remote, {
		minInterval = 0.3,
		validate = function(_, msg: any)
			return type(msg) == "table" and RemoteGuard.IsString(msg.action, 10) and (msg.wheelie == nil or RemoteGuard.IsNumber(msg.wheelie, 0, 3600))
		end,
		handler = function(player: Player, msg: any)
			if msg.action == "start" then
				start(player)
			elseif msg.action == "crash" then
				local run = runs[player]
				if run and os.clock() - run.start >= MIN_RUN then finish(player, msg.wheelie or 0) end
			end
		end,
	})
	RunService.Heartbeat:Connect(step)
	Players.PlayerRemoving:Connect(clear)
end

return BikeService
