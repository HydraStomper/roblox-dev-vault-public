--!strict
-- TaxiService (server): the taxi job on the sea-front slice. One goal at a time per driver: a passenger waits on the
-- sidewalk or the promenade, the driver stops beside them, they walk over and sit in the front passenger seat, a
-- drop-off place is set, and the fare is paid on arrival. Also coins, fuel (drains with distance, fills at the fuel
-- station, a short free tow when the tank is empty) and the horn. The client (Controllers.TaxiController) draws the
-- markers, the arrow and the HUD from the "Taxi" remote; the server decides every pick-up, drop-off and payment.
-- About 1 fare in RARE_CHANCE is a special passenger (RARE: tourist with a map, wedding guest, VIP in a suit) with a
-- bigger fare, a sign over their head and a celebration on arrival. Fuel lasts twice as long with Pass_BigTank.
-- Quest/badge events go out through onEvent(player, kind, value): fare, farecoins, district, rare, refuel, drive (metres).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local TaxiConfig = require(ReplicatedStorage.Shared.TaxiConfig)
local RoadSpec = require(ReplicatedStorage.Shared.RoadSpec)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)
local Leaderboard = require(script.Parent.LeaderboardService)

local C = TaxiConfig
local WAVE = "rbxassetid://507770239" -- Roblox's R15 wave emote
local SIT = "rbxassetid://2506281703" -- R15 sit
local DOOR_SOUND = "rbxassetid://9113205539" -- car door close, 0.9 s (Pro Sound Effects, not yet auditioned; was a user upload 121381393291287)
local HORN_SOUND = "rbxassetid://9114402335" -- dual air horn, 0.7 s (Pro Sound Effects, not yet auditioned)

type Job = {
	phase: string, -- "find" (a passenger waits), "board" (walking to the car), "ride", "wait" (between jobs)
	passenger: Model?, spot: CFrame?, place: TaxiConfig.Place?, drop: Vector3?, fare: number, vehicle: Model?, t: number, rare: Rare?,
}
-- a special passenger: clothes, the sign over their head (and its glow colour) and the fare multiplier
type Rare = { key: string, label: string, mult: number, shirt: Color3, legs: Color3, glow: Color3 }
local RARE_CHANCE = 12
local RARE: { Rare } = {
	{ key = "Tourist", label = "TOURIST", mult = 2, shirt = Color3.fromRGB(255, 120, 60), legs = Color3.fromRGB(200, 180, 130), glow = Color3.fromRGB(255, 220, 120) },
	{ key = "Wedding", label = "JUST MARRIED", mult = 2.5, shirt = Color3.fromRGB(250, 250, 250), legs = Color3.fromRGB(250, 250, 250), glow = Color3.fromRGB(255, 120, 170) },
	{ key = "VIP", label = "VIP", mult = 3, shirt = Color3.fromRGB(25, 25, 30), legs = Color3.fromRGB(25, 25, 30), glow = Color3.fromRGB(255, 205, 40) },
}

local TaxiService = {}
-- QuestService sets this: quest/badge events (player, kind, value)
TaxiService.onEvent = nil :: ((player: Player, kind: string, value: number) -> ())?
-- tests: this player's next passenger is this special one ("Tourist", "Wedding", "VIP")
TaxiService.forceRare = {} :: { [Player]: string }
-- ConvoyService sets this: a ride starts ("start", with the drop-off) or is paid ("paid", with the fare)
TaxiService.onRide = nil :: ((player: Player, phase: string, rare: string?, vehicle: Model, drop: Vector3, fare: number) -> ())?
local function event(player: Player, kind: string, value: number)
	local hook = TaxiService.onEvent
	if hook then hook(player, kind, value) end
end
local remote: RemoteEvent
local jobs: { [Player]: Job } = {}
local pieces: { [number]: CFrame } = {}

-- TravelService asks before moving a player: true while a passenger walks to the car or rides in it
function TaxiService.Busy(player: Player): boolean
	local job = jobs[player]
	return job ~= nil and (job.phase == "board" or job.phase == "ride")
end
local people: Folder
local fuelSpot: CFrame? = nil
local districtPlaces: { TaxiConfig.Place } = {} -- stops in the districts behind the sea road (BuildDistrict)
local lastPos: { [Model]: Vector3 } = {}
local driven: { [Player]: number } = {} -- studs not yet reported as a "drive" event
local filled: { [Model]: number } = {} -- tank share added during this stop at the pumps
local dryTime: { [Model]: number } = {}

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

local function vehicleOf(player: Player): Model?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local model = seat and seat.Parent
	if seat and seat.Name == "DriveSeat" and model and model:IsA("Model") and CollectionService:HasTag(model, "Vehicle") then
		return model
	end
	return nil
end

local function isCar(model: Model): boolean
	local hull = model.PrimaryPart
	return hull ~= nil and (hull:FindFirstChild("WheelFL") ~= nil or hull:FindFirstChild("WheelF") ~= nil) -- a car, or a bike taxi
end

local function speedOf(model: Model): number
	local hull = model.PrimaryPart
	return if hull then flat(hull.AssemblyLinearVelocity).Magnitude else 0
end

local function coins(player: Player): IntValue?
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("Coins")
	return if c and c:IsA("IntValue") then c else nil
end

local function addCoins(player: Player, n: number)
	local c = coins(player)
	if c then c.Value = math.max(0, c.Value + math.floor(n + 0.5)) end
end

local function send(player: Player, msg: { [string]: any })
	msg.fuel = if fuelSpot then (fuelSpot * CFrame.new(0, 0, 14)).Position else nil -- for the "Get fuel" arrow
	remote:FireClient(player, msg)
end

local function sound(parent: Instance, id: string, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = id; s.Volume = volume; s.RollOffMaxDistance = 200; s.PlayOnRemove = false
	s.Parent = parent
	s:Play()
	s.Ended:Once(function() s:Destroy() end)
	task.delay(6, function() if s.Parent then s:Destroy() end end)
end

-- spots ------------------------------------------------------------------------------------------------------------
local function scanSlice(): boolean
	local slice = Workspace:FindFirstChild("SeaFrontSlice")
	local road = slice and slice:FindFirstChild("Road")
	if not road then return false end
	for _, m in road:GetChildren() do
		local i = m:GetAttribute("Index")
		if m:IsA("Model") and typeof(i) == "number" then pieces[i] = m:GetPivot() end
	end
	districtPlaces = {}
	for _, d in Workspace:GetChildren() do
		local stops = (d.Name:match("^District_") or d.Name == "CanalRoad") and d:FindFirstChild("TaxiStops")
		if not stops then continue end
		for _, s in stops:GetChildren() do
			local name, out = s:GetAttribute("PlaceName"), s:GetAttribute("Pavement")
			if s:IsA("BasePart") and typeof(name) == "string" and typeof(out) == "Vector3" then
				table.insert(districtPlaces, { name = name, piece = 0, side = "city", z = 0, pos = s.Position, out = out })
			end
		end
	end
	local fuel = slice:FindFirstChild("L09_FuelStation", true)
	if fuel and fuel:IsA("Model") then fuelSpot = fuel:GetPivot() end
	return next(pieces) ~= nil
end

-- a piece's local +X is the city side, -X the sea side
local function sideX(side: string, dist: number): number return if side == "city" then dist else -dist end

local function dropPoint(place: TaxiConfig.Place): Vector3?
	if place.pos then return place.pos end
	local cf = pieces[place.piece]
	return cf and (cf * CFrame.new(sideX(place.side, RoadSpec.TAXI_STOP), 0, place.z)).Position
end

-- range: how far from `near` the passenger may stand; ahead: a direction they should be in front of (first ride)
local function pickSpot(near: Vector3, range: { min: number, max: number }?, ahead: Vector3?): CFrame?
	local r = range or { min = 250, max = 1100 }
	local best: { CFrame } = {}
	local any: { CFrame } = {}
	for i = C.PICKUP_PIECES.min, C.PICKUP_PIECES.max do
		local cf = pieces[i]
		if not cf then continue end
		local side = if ahead then "city" elseif math.random() < 0.6 then "city" else "sea"
		local pos = (cf * CFrame.new(sideX(side, RoadSpec.TAXI_PASSENGER), 0.6, math.random(-24, 24))).Position
		local look = (cf * CFrame.new(0, 0.6, 0)).Position
		local spot = CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z))
		local d = flat(pos - near).Magnitude
		table.insert(any, spot)
		local inFront = not ahead or flat(pos - near):Dot(ahead) > 0
		if d > r.min and d < r.max and inFront then table.insert(best, spot) end
	end
	-- the districts' pavements too (a passenger waits by a stop; the first ride stays on the sea road)
	if not ahead then
		for _, p in districtPlaces do
			local out = p.out :: Vector3
			local spot = CFrame.lookAt(out, Vector3.new((p.pos :: Vector3).X, out.Y, (p.pos :: Vector3).Z))
			local d = flat(out - near).Magnitude
			table.insert(any, spot)
			if d > r.min and d < r.max then table.insert(best, spot) end
		end
	end
	local list = if #best > 0 then best else any
	return if #list > 0 then list[math.random(#list)] else nil
end

local function pickPlace(from: Vector3, range: { min: number, max: number }?): (TaxiConfig.Place?, Vector3?)
	local far: { TaxiConfig.Place } = {}
	local bestD, best = -1, nil
	local all = table.clone(C.PLACES)
	for _, p in districtPlaces do table.insert(all, p) end
	for _, p in all do
		local pt = dropPoint(p)
		if not pt then continue end
		local d = flat(pt - from).Magnitude
		if range then
			if d >= range.min and d <= range.max then table.insert(far, p) end
			if not best or math.abs(d - range.min) < bestD then bestD, best = math.abs(d - range.min), p end
		else
			if d >= C.MIN_RIDE then table.insert(far, p) end
			if d > bestD then bestD, best = d, p end
		end
	end
	local place = if #far > 0 then far[math.random(#far)] else best
	return place, if place then dropPoint(place) else nil
end

-- passengers -------------------------------------------------------------------------------------------------------
local SKINS = { Color3.fromRGB(234, 184, 146), Color3.fromRGB(200, 150, 110), Color3.fromRGB(160, 110, 75), Color3.fromRGB(110, 75, 50) }
local SHIRTS = { Color3.fromRGB(220, 60, 60), Color3.fromRGB(60, 120, 220), Color3.fromRGB(70, 170, 90), Color3.fromRGB(240, 170, 40),
	Color3.fromRGB(150, 80, 200), Color3.fromRGB(240, 240, 240), Color3.fromRGB(0, 160, 170) }
local LEGS = { Color3.fromRGB(50, 55, 70), Color3.fromRGB(90, 70, 50), Color3.fromRGB(40, 40, 44), Color3.fromRGB(70, 90, 130) }

local function play(model: Model, id: string, looped: boolean): AnimationTrack?
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	for _, t in animator:GetPlayingAnimationTracks() do t:Stop(0.2) end
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, track = pcall(function() return animator:LoadAnimation(a) end)
	if ok and track then track.Looped = looped; track:Play(0.2); return track end
	return nil
end

local function setParts(model: Model, f: (BasePart) -> ())
	for _, p in model:GetDescendants() do if p:IsA("BasePart") then f(p) end end
end

-- a special passenger's sign over the head, a sparkle, and the tourist's map
local function dressRare(m: Model, rare: Rare)
	local head = m:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(6, 1.4); sign.StudsOffset = Vector3.new(0, 2.6, 0); sign.AlwaysOnTop = true; sign.MaxDistance = 250
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne; t.TextScaled = true
	t.Text = "★ " .. rare.label .. " ★"; t.TextColor3 = rare.glow; t.TextStrokeTransparency = 0
	t.Parent = sign
	sign.Parent = head
	local glow = Instance.new("Sparkles")
	glow.SparkleColor = rare.glow
	glow.Parent = m:FindFirstChild("UpperTorso") or head
	local hand = m:FindFirstChild("RightHand")
	if rare.key == "Tourist" and hand and hand:IsA("BasePart") then
		local map = Instance.new("Part")
		map.Name = "Map"; map.Size = Vector3.new(1.4, 1, 0.05); map.Color = Color3.fromRGB(235, 220, 170)
		map.CanCollide = false; map.CanQuery = false; map.CanTouch = false; map.Massless = true; map.CollisionGroup = "Pedestrian"
		map.CFrame = hand.CFrame * CFrame.new(0, -0.3, -0.4)
		local w = Instance.new("WeldConstraint")
		w.Part0 = hand; w.Part1 = map; w.Parent = map
		map.Parent = m
	end
end

local function makePassenger(spot: CFrame, rare: Rare?): Model?
	local d = Instance.new("HumanoidDescription")
	local skin = SKINS[math.random(#SKINS)]
	d.HeadColor = skin; d.LeftArmColor = skin; d.RightArmColor = skin
	d.TorsoColor = SHIRTS[math.random(#SHIRTS)]
	local leg = LEGS[math.random(#LEGS)]
	d.LeftLegColor = leg; d.RightLegColor = leg
	if rare then
		d.TorsoColor = rare.shirt; d.LeftArmColor = rare.shirt; d.RightArmColor = rare.shirt
		d.LeftLegColor = rare.legs; d.RightLegColor = rare.legs
	end
	local ok, m = pcall(function() return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15) end)
	if not ok or not m then warn("TaxiService: passenger not made:", m) return nil end
	m.Name = "Passenger"
	setParts(m, function(p) p.CollisionGroup = "Pedestrian"; p.CanTouch = false end) -- cars pass through people
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	m:PivotTo(spot + Vector3.new(0, 3, 0))
	m.Parent = people
	if rare then dressRare(m, rare) end
	local hrp = m:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then pcall(function() hrp:SetNetworkOwner(nil) end) end
	task.delay(0.4, function() if m.Parent then play(m, WAVE, true) end end)
	return m
end

-- the front passenger seat: the driver's seat mirrored across the car
local function passengerSeat(vehicle: Model): CFrame?
	local hull = vehicle.PrimaryPart
	local seat = vehicle:FindFirstChild("DriveSeat")
	if not hull or not seat or not seat:IsA("BasePart") then return nil end
	local s = hull.CFrame:ToObjectSpace(seat.CFrame)
	if hull:FindFirstChild("WheelF") then return hull.CFrame * CFrame.new(0, s.Y + seat.Size.Y / 2 + 1.55, s.Z + 2) end -- a bike: behind the rider
	return hull.CFrame * CFrame.new(-s.X, s.Y + seat.Size.Y / 2 + 1.55, s.Z)
end

local function seatPassenger(m: Model, vehicle: Model)
	local hull = vehicle.PrimaryPart
	local at = passengerSeat(vehicle)
	local hrp = m:FindFirstChild("HumanoidRootPart")
	if not hull or not at or not hrp or not hrp:IsA("BasePart") then return end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then hum.PlatformStand = true end
	setParts(m, function(p) p.CanCollide = false; p.CanQuery = false; p.Massless = true end)
	m:PivotTo(at)
	local w = Instance.new("WeldConstraint")
	w.Name = "PassengerWeld"; w.Part0 = hull; w.Part1 = hrp; w.Parent = hrp
	m.Parent = vehicle
	play(m, SIT, true)
end

local function dropPassenger(m: Model, vehicle: Model?, place: TaxiConfig.Place?)
	local hrp = m:FindFirstChild("HumanoidRootPart")
	local w = hrp and hrp:FindFirstChild("PassengerWeld")
	if w then w:Destroy() end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local hull = vehicle and vehicle.PrimaryPart
	if hull and hrp and hrp:IsA("BasePart") then
		-- step out on the kerb side of the drop-off place
		local cf = place and pieces[place.piece]
		local out = if place and place.out then (place.out :: Vector3) + Vector3.new(0, 3, 0)
			elseif cf and place then (cf * CFrame.new(sideX(place.side, RoadSpec.TAXI_STEP_OUT), 3.6, place.z)).Position else hull.Position + hull.CFrame.RightVector * -8
		m.Parent = people
		setParts(m, function(p) p.Massless = false; p.CanCollide = p.Name == "UpperTorso" or p.Name == "LowerTorso" or p.Name == "Head" end)
		m:PivotTo(CFrame.new(out))
		if hum then hum.PlatformStand = false end
		play(m, WAVE, false)
		if hum and place and place.out and place.pos then
			local o, p = place.out :: Vector3, place.pos :: Vector3
			local away = o + Vector3.new(o.X - p.X, 0, o.Z - p.Z).Unit * 10
			task.delay(0.8, function() if hum.Parent then hum:MoveTo(away) end end)
		elseif hum and cf and place then
			local away = (cf * CFrame.new(sideX(place.side, 46), 0.6, place.z + 8)).Position
			task.delay(0.8, function() if hum.Parent then hum:MoveTo(away) end end)
		end
	end
	-- fade away after a few steps
	task.delay(2.5, function()
		setParts(m, function(p)
			if p.Transparency < 1 then TweenService:Create(p, TweenInfo.new(0.8), { Transparency = 1 }):Play() end
		end)
		task.delay(0.9, function() m:Destroy() end)
	end)
end

-- jobs -------------------------------------------------------------------------------------------------------------
local function firstRide(player: Player): boolean
	local data = PlayerData.Get(player)
	return data ~= nil and data.firstRide == true
end

local function newJob(player: Player, near: Vector3, ahead: Vector3?)
	local old = jobs[player]
	if old and old.passenger and old.phase == "find" then old.passenger:Destroy() end
	local first = firstRide(player)
	local spot = if first then pickSpot(near, C.FIRST_PICKUP, ahead) else pickSpot(near)
	if not spot then return end
	local forced = TaxiService.forceRare[player]
	TaxiService.forceRare[player] = nil
	local rare: Rare? = nil
	if forced then
		for _, r in RARE do if r.key == forced then rare = r end end
	elseif not first and math.random(RARE_CHANCE) == 1 then
		rare = RARE[math.random(#RARE)]
	end
	local job: Job = { phase = "find", spot = spot, fare = 0, t = 0, passenger = makePassenger(spot, rare), rare = rare }
	jobs[player] = job
	send(player, { type = "Goal", kind = "pickup", pos = spot.Position, rare = if rare then rare.label else nil })
end

local function clearJob(player: Player)
	local job = jobs[player]
	if job and job.passenger then
		if job.phase == "ride" then dropPassenger(job.passenger, job.vehicle, nil) else job.passenger:Destroy() end
	end
	jobs[player] = nil
end

local function stepJob(player: Player, job: Job, dt: number)
	local vehicle = vehicleOf(player)
	if job.phase == "wait" then
		job.t -= dt
		if job.t <= 0 and vehicle and vehicle.PrimaryPart then newJob(player, vehicle.PrimaryPart.Position) end
		return
	end
	-- the taxi this job belongs to is gone (the player chose another one): start over
	if job.vehicle and not job.vehicle.Parent then
		if job.passenger and job.passenger.Parent then job.passenger:Destroy() end
		jobs[player] = { phase = "wait", fare = 0, t = 0.5 }
		return
	end
	if not vehicle or not isCar(vehicle) or not vehicle.PrimaryPart then return end
	local hull = vehicle.PrimaryPart :: BasePart
	local speed = speedOf(vehicle)
	local m = job.passenger
	if job.phase == "find" and m and job.spot then
		local d = flat(hull.Position - job.spot.Position).Magnitude
		-- nobody gets hit: a car coming fast at a waiting passenger makes them hop aside
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum and d < 14 and speed > 25 then hum.Jump = true end
		if d <= C.PICKUP_RADIUS and speed <= C.PICKUP_SPEED then
			job.phase = "board"; job.vehicle = vehicle; job.t = C.BOARD_TIME
			if hum then hum:MoveTo(hull.Position) end
			send(player, { type = "Boarding" }); require(script.Parent.AnalyticsService).Step(player, 3, "First pickup")
		end
	elseif job.phase == "board" and m then
		job.t -= dt
		local hrp = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		local near = hrp and flat(hrp.Position - hull.Position).Magnitude < 9
		if job.t <= 0 or near then
			if vehicle ~= job.vehicle then return end
			seatPassenger(m, vehicle)
			sound(hull, DOOR_SOUND, 0.8)
			local first = firstRide(player)
			local place, drop = pickPlace(hull.Position, if first then C.FIRST_RIDE else nil)
			if not place or not drop then clearJob(player) return end
			job.phase = "ride"; job.place = place; job.drop = drop
			-- each taxi shows its fare bonus in the showroom (FARES x1.5): the fare is multiplied here
			local bonus = vehicle:GetAttribute("FareBonus")
			local mult = if typeof(bonus) == "number" then bonus else 1
			job.fare = if first then C.FIRST_FARE
				else math.floor((C.FARE_BASE + flat(drop - hull.Position).Magnitude * C.FARE_PER_STUD) * mult + 0.5)
			if job.rare then job.fare = math.floor(job.fare * job.rare.mult + 0.5) end
			send(player, { type = "Goal", kind = "drop", pos = drop, name = place.name, fare = job.fare, from = hull.Position,
				rare = if job.rare then job.rare.label else nil })
			if TaxiService.onRide then TaxiService.onRide(player, "start", if job.rare then job.rare.key else nil, vehicle, drop, job.fare) end
		end
	elseif job.phase == "ride" and m and job.drop then
		if vehicle ~= job.vehicle then return end -- the passenger waits in their own taxi
		local d = flat(hull.Position - job.drop).Magnitude
		if d <= C.DROP_RADIUS and speed <= C.DROP_SPEED then
			dropPassenger(m, vehicle, job.place)
			sound(hull, DOOR_SOUND, 0.8)
			local rush = workspace:GetAttribute("RushHour"); if type(rush) == "number" and rush > 1 then job.fare = math.floor(job.fare * rush + 0.5) end -- RushHourService x2
			local total, paid = PlayerData.AddCoins(player, job.fare, "earned") -- 2x pass and friend bonus apply
			if firstRide(player) then PlayerData.Set(player, "firstRide", false) end; require(script.Parent.AnalyticsService).Step(player, 4, "First fare")
			send(player, { type = "Paid", fare = paid, coins = total, rare = if job.rare then job.rare.label else nil })
			local fare = job.fare
			jobs[player] = { phase = "wait", fare = 0, t = C.NEXT_DELAY }
			Leaderboard.submit(player, "coins", fare)
			event(player, "fare", fare)
			event(player, "farecoins", fare)
			if job.place and job.place.pos then event(player, "district", 1) end
			if job.rare then event(player, "rare", 1) end
			if TaxiService.onRide then TaxiService.onRide(player, "paid", if job.rare then job.rare.key else nil, vehicle, job.drop :: Vector3, fare) end
			if job.place then event(player, "place:" .. job.place.name, 1) end; if job.rare then event(player, "rare:" .. job.rare.key, 1) end -- sticker book
		end
	end
end

-- fuel ---------------------------------------------------------------------------------------------------------------
local function inFuelStation(pos: Vector3): boolean
	if not fuelSpot then return false end
	local l = fuelSpot:PointToObjectSpace(pos)
	return math.abs(l.X) < 32 and l.Z > -2 and l.Z < 44
end

local function tow(player: Player, vehicle: Model)
	local hull = vehicle.PrimaryPart
	if not hull or not fuelSpot then return end
	send(player, { type = "Tow" })
	task.wait(0.6)
	pcall(function() hull:SetNetworkOwner(nil) end)
	hull.AssemblyLinearVelocity = Vector3.zero
	hull.AssemblyAngularVelocity = Vector3.zero
	-- on the forecourt between the road and the pumps, facing along the road
	vehicle:PivotTo((fuelSpot :: CFrame) * CFrame.new(0, 3.2, 8) * CFrame.Angles(0, math.pi / 2, 0))
	vehicle:SetAttribute("Fuel", C.TOW_FILL)
	lastPos[vehicle] = hull.Position
	task.wait(0.3)
	if vehicleOf(player) == vehicle then pcall(function() hull:SetNetworkOwner(player) end) end
	send(player, { type = "Towed" })
end

local function stepFuel(player: Player, dt: number)
	local vehicle = vehicleOf(player)
	if not vehicle or not vehicle.PrimaryPart then return end
	local hull = vehicle.PrimaryPart :: BasePart
	local fuel = vehicle:GetAttribute("Fuel")
	if typeof(fuel) ~= "number" then fuel = 1; vehicle:SetAttribute("Fuel", 1) end
	local f = fuel :: number
	local last = lastPos[vehicle]
	lastPos[vehicle] = hull.Position
	if last then
		local moved = flat(hull.Position - last).Magnitude
		if moved < 200 then -- a jump (tow, teleport) is not driving
			local tank = C.TANK_STUDS * (if player:GetAttribute("Pass_BigTank") == true then 2 else 1) -- Big Tank pass: twice as far
			f = math.max(0, f - moved / tank)
			driven[player] = (driven[player] or 0) + moved
			if driven[player] >= 200 then -- report in 50 m steps so quest updates stay rare
				driven[player] -= 200
				event(player, "drive", 200 / C.STUDS_PER_METRE)
			end
		end
	end
	local speed = speedOf(vehicle)
	if f < 1 and speed < 3 and inFuelStation(hull.Position) then
		local add = math.min(1 - f, C.FILL_RATE * dt)
		f += add
		filled[vehicle] = (filled[vehicle] or 0) + add
		local c = coins(player)
		if c and c.Value > 0 then
			local owed = ((vehicle:GetAttribute("FuelOwed") or 0) :: number) + add * C.FILL_COST
			local whole = math.floor(owed)
			if whole > 0 then addCoins(player, -whole) end
			vehicle:SetAttribute("FuelOwed", owed - whole)
		end
		vehicle:SetAttribute("Filling", true)
	else
		vehicle:SetAttribute("Filling", false)
		if (filled[vehicle] or 0) >= 0.15 then event(player, "refuel", 1) end -- a real fill-up, not a top-up drop
		filled[vehicle] = nil
	end
	vehicle:SetAttribute("Fuel", f)
	if f <= 0 and speed < 4 then
		dryTime[vehicle] = (dryTime[vehicle] or 0) + dt
		if dryTime[vehicle] > 1.2 then
			dryTime[vehicle] = nil
			task.spawn(tow, player, vehicle)
		end
	else
		dryTime[vehicle] = nil
	end
end

-- start ------------------------------------------------------------------------------------------------------------
-- the horn on the car this player drives; the FRIEND HORN (attribute HornId, ReferralService) once earned
function TaxiService.Honk(player: Player)
	local v = vehicleOf(player)
	local id = player:GetAttribute("HornId")
	if v and v.PrimaryPart then sound(v.PrimaryPart, if type(id) == "string" then id else HORN_SOUND, 0.7) end
end

function TaxiService.Init()
	remote = Remotes.Init({ "Taxi", "Horn" }):FindFirstChild("Taxi") :: RemoteEvent
	if not PhysicsService:IsCollisionGroupRegistered("Pedestrian") then PhysicsService:RegisterCollisionGroup("Pedestrian") end
	if not PhysicsService:IsCollisionGroupRegistered("Vehicle") then PhysicsService:RegisterCollisionGroup("Vehicle") end
	PhysicsService:CollisionGroupSetCollidable("Pedestrian", "Vehicle", false)
	people = Instance.new("Folder")
	people.Name = "TaxiPeople"
	people.Parent = Workspace
end

function TaxiService.Start()
	Players.PlayerRemoving:Connect(clearJob) -- coins live in leaderstats, made and saved by PlayerData
	RemoteGuard.Bind(Remotes.Get("Horn"), {
		minInterval = 0.6,
		handler = TaxiService.Honk,
	})
	while not scanSlice() do task.wait(1) end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.1 then return end
		local step = acc
		acc = 0
		for _, player in Players:GetPlayers() do
			local ok, err = pcall(function()
				stepFuel(player, step)
				local job = jobs[player]
				if job then
					stepJob(player, job, step)
				elseif player:GetAttribute("DataLoaded") then
					local v = vehicleOf(player)
					if v and isCar(v) and v.PrimaryPart then newJob(player, v.PrimaryPart.Position, v.PrimaryPart.CFrame.LookVector) end
				end
			end)
			if not ok then warn("TaxiService:", err) end
		end
	end)
end

return TaxiService
