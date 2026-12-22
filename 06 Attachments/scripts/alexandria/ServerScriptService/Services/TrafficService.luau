--!strict
-- TrafficService (server): traffic on the sea-front slice and the CLOSE PASS reward.
-- Traffic drives in the two lanes beside the median (east on the city side, west on the sea side); the kerb lanes
-- stay free for stopping and overtaking. The canal road (Workspace.CanalRoad) gets two lanes from tunnel to tunnel.
-- Each district behind the sea road (Workspace.District_*) gets a ring of two
-- closed lanes round its outer streets (not in Sea Road Dash). Positions come from server time (Shared.Traffic), so this only publishes
-- the lanes and the car list; every client draws and moves its own copies (Controllers.TrafficController).
-- Close pass: going past a traffic car side by side, closer than CLOSE studs of clear air, at PASS_SPEED or more,
-- pays PASS_COINS x the chain (passes less than CHAIN_TIME apart, up to x3). Touching the car pays nothing.
-- The server checks it against the same positions; the client never sends a pass.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Traffic = require(ReplicatedStorage.Shared.Traffic)
local PlaceConfig = require(ReplicatedStorage.Shared.PlaceConfig)
local RoadSpec = require(ReplicatedStorage.Shared.RoadSpec)

-- x across the road piece (+ is the city side); east lanes drive toward the piece's -Z
local LANES = { { x = RoadSpec.LANE_INNER, east = true, speed = 48 }, { x = -RoadSpec.LANE_INNER, east = false, speed = 52 } }
local CARS_PER_LANE = 6
-- Sea Road Dash: busier, and a slower third lane by the kerb, so the bike has to weave
if PlaceConfig.mode() == "Bike" then
	LANES = { { x = RoadSpec.LANE_INNER, east = true, speed = 44 }, { x = -RoadSpec.LANE_INNER, east = false, speed = 52 }, { x = RoadSpec.LANE_OUTER, east = true, speed = 34 } }
	CARS_PER_LANE = 11
end
local INTO_TUNNEL = 26 -- studs the lane runs into each dark tunnel, where the car jumps back to the start
local CLOSE = 9 -- studs of clear air between the cars, at most, for a close pass
local PASS_SPEED = 30
local PASS_COINS = 3
local CHAIN_TIME = 4
local MAX_CHAIN = 3

local TrafficService = {}
-- bike mode sets this: a close pass calls it with the chain (1..3) instead of paying coins
TrafficService.onPass = nil :: ((player: Player, chain: number) -> ())?
-- QuestService sets this: called after a paid close pass in Free Roam (player, chain)
TrafficService.onPassed = nil :: ((player: Player, chain: number) -> ())?
local remote: RemoteEvent
local lanes: { Traffic.Lane } = {}
local cars: { Traffic.Car } = {}
local sizes: { [string]: { w: number, l: number } } = {}
type Watch = { prev: { [number]: number }, chain: number, last: number, touch: { [number]: boolean } }
local watch: { [Player]: Watch } = {}

local function driving(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local model = seat and seat.Parent
	if seat and seat.Name == "DriveSeat" and model and model:IsA("Model") and CollectionService:HasTag(model, "Vehicle") then
		return model.PrimaryPart
	end
	return nil
end

-- District traffic: the street kit's road is 2 lanes of 7 studs each side of the centre line; cars keep right. The
-- ring turns on the K12 bend's own curve (centre line radius 38 studs, starting 38 studs from the junction centre).
local DISTRICT_LANES = { { forward = true, speed = 36 }, { forward = false, speed = 40 } }
local DISTRICT_CARS = 4 -- per lane
local CANAL_LANES = { { east = true, speed = 44 }, { east = false, speed = 48 } }
local CANAL_CARS = 6 -- per lane
local DISTRICT_LANE_X = 7
local DISTRICT_TURN = 38
-- the grid's outer corners, in order round the edge: the district folder's RingCorners attribute (BuildDistrict)
local RING_CORNERS = { "A1", "A3", "C3", "C1" }
local ROAD_BELOW_PIVOT = 0.2 -- the street kit's road surface sits this far under a junction's pivot

-- the centre line round a district's outer streets (no repeated end point), or nil when the junctions are missing
local function districtRing(district: Instance): { Vector3 }?
	local streets = district:FindFirstChild("Streets")
	if not streets then return nil end
	local names = RING_CORNERS
	local attr = district:GetAttribute("RingCorners")
	if typeof(attr) == "string" then names = string.split(attr, ",") end
	local at: { Vector3 } = {}
	for i, name in names do
		local j = streets:FindFirstChild("Junction_" .. name)
		if not (j and j:IsA("Model")) then return nil end
		at[i] = j:GetPivot().Position - Vector3.new(0, ROAD_BELOW_PIVOT, 0)
	end
	local ring: { Vector3 } = {}
	for i, c in at do
		local toPrev = (at[(i - 2) % #at + 1] - c).Unit
		local toNext = (at[i % #at + 1] - c).Unit
		local centre = c + (toPrev + toNext) * DISTRICT_TURN
		local a0 = c + toPrev * DISTRICT_TURN - centre
		local a1 = c + toNext * DISTRICT_TURN - centre
		for k = 0, 8 do
			local t = k / 8 * math.pi / 2
			table.insert(ring, centre + a0 * math.cos(t) + a1 * math.sin(t))
		end
	end
	return ring
end

-- one lane round the ring: DISTRICT_LANE_X to the right of the way it drives, closed (ends where it starts)
local function laneOf(ring: { Vector3 }, forward: boolean): { Vector3 }
	local r: { Vector3 } = {}
	for i = 1, #ring do r[i] = if forward then ring[i] else ring[#ring - i + 1] end
	local pts: { Vector3 } = {}
	for i, p in r do
		local dir = r[i % #r + 1] - r[(i - 2) % #r + 1]
		local right = Vector3.new(dir.X, 0, dir.Z).Unit:Cross(Vector3.yAxis)
		pts[i] = p + right * DISTRICT_LANE_X
	end
	table.insert(pts, pts[1])
	return pts
end

local function build(): boolean
	local slice = Workspace:FindFirstChild("SeaFrontSlice")
	local road = slice and slice:FindFirstChild("Road")
	if not road then return false end
	local pieces: { [number]: CFrame } = {}
	local n = 0
	for _, m in road:GetChildren() do
		local i = m:GetAttribute("Index")
		if typeof(i) == "number" and m:IsA("Model") then
			pieces[i] = m:GetPivot()
			n = math.max(n, i)
		end
	end
	if n < 2 then return false end
	local models = {}
	local folder = ReplicatedStorage:FindFirstChild("TrafficModels")
	if not folder then return false end
	for _, m in folder:GetChildren() do
		if m:IsA("Model") then
			table.insert(models, m.Name)
			sizes[m.Name] = { w = (m:GetAttribute("HalfW") :: number?) or 3.6, l = (m:GetAttribute("HalfL") :: number?) or 9.5 }
		end
	end
	table.sort(models)
	local data = Instance.new("Folder")
	data.Name = "TrafficData"
	local k = 0
	for li, spec in LANES do
		local pts: { Vector3 } = {}
		local half = 32 + INTO_TUNNEL
		if spec.east then
			table.insert(pts, (pieces[1] * CFrame.new(spec.x, 0, half)).Position)
			for i = 1, n do table.insert(pts, (pieces[i] * CFrame.new(spec.x, 0, 0)).Position) end
			table.insert(pts, (pieces[n] * CFrame.new(spec.x, 0, -half)).Position)
		else
			table.insert(pts, (pieces[n] * CFrame.new(spec.x, 0, -half)).Position)
			for i = n, 1, -1 do table.insert(pts, (pieces[i] * CFrame.new(spec.x, 0, 0)).Position) end
			table.insert(pts, (pieces[1] * CFrame.new(spec.x, 0, half)).Position)
		end
		local s = Traffic.encodeLane(pts)
		data:SetAttribute("Lane" .. li, s)
		lanes[li] = Traffic.decodeLane(s)
		for c = 0, CARS_PER_LANE - 1 do
			k += 1
			-- evenly spaced, the two lanes shifted against each other so cars do not meet in pairs
			local offset = lanes[li].length * (c + li * 0.37) / CARS_PER_LANE
			table.insert(cars, { model = models[(k - 1) % #models + 1], lane = li, offset = offset % lanes[li].length, speed = spec.speed })
		end
	end
	-- the districts behind the sea road (BuildDistrict): a closed ring round each grid's outer streets, both ways
	if PlaceConfig.mode() ~= "Bike" then
		for _, d in Workspace:GetChildren() do
			local ring = d.Name:match("^District_") and districtRing(d)
			if not ring then continue end
			for _, spec in DISTRICT_LANES do
				local s = Traffic.encodeLane(laneOf(ring, spec.forward))
				local idx = #lanes + 1
				data:SetAttribute("Lane" .. idx, s)
				lanes[idx] = Traffic.decodeLane(s)
				for c = 0, DISTRICT_CARS - 1 do
					k += 1
					local offset = lanes[idx].length * (c + idx * 0.37) / DISTRICT_CARS
					table.insert(cars, { model = models[(k - 1) % #models + 1], lane = idx, offset = offset % lanes[idx].length, speed = spec.speed })
				end
			end
		end
		-- the canal road (BuildCanalRoad): straight from one dark tunnel to the other, the jump back inside the tunnels
		local canal = Workspace:FindFirstChild("CanalRoad")
		local w = canal and canal:GetAttribute("WestEnd")
		local e = canal and canal:GetAttribute("EastEnd")
		if typeof(w) == "Vector3" and typeof(e) == "Vector3" then
			local east = Vector3.new(e.X - w.X, 0, e.Z - w.Z).Unit
			for _, spec in CANAL_LANES do
				local dir = if spec.east then east else -east
				local a, b = if spec.east then w else e, if spec.east then e else w
				local right = dir:Cross(Vector3.yAxis) * DISTRICT_LANE_X -- keep right
				local s = Traffic.encodeLane({ a - dir * INTO_TUNNEL + right, b + dir * INTO_TUNNEL + right })
				local idx = #lanes + 1
				data:SetAttribute("Lane" .. idx, s)
				lanes[idx] = Traffic.decodeLane(s)
				for c = 0, CANAL_CARS - 1 do
					k += 1
					local offset = lanes[idx].length * (c + idx * 0.37) / CANAL_CARS
					table.insert(cars, { model = models[(k - 1) % #models + 1], lane = idx, offset = offset % lanes[idx].length, speed = spec.speed })
				end
			end
		end
	end
	data:SetAttribute("Cars", Traffic.encodeCars(cars))
	-- decode what clients will decode, so the server uses exactly the same numbers
	cars = Traffic.decodeCars(data:GetAttribute("Cars") :: string)
	data.Parent = ReplicatedStorage
	return true
end

local function check(player: Player, hull: BasePart, t: number)
	local w = watch[player]
	if not w then
		w = { prev = {}, chain = 0, last = -math.huge, touch = {} }
		watch[player] = w
	end
	local v = hull.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local myW, myL = hull.Size.X / 0.96 / 2, hull.Size.Z / 0.95 / 2
	for i, car in cars do
		local cf = Traffic.pose(lanes, car, t)
		local rel = cf:PointToObjectSpace(hull.Position)
		local size = sizes[car.model] or { w = 3.6, l = 9.5 }
		if math.abs(rel.Z) > 45 or math.abs(rel.X) > 30 then
			w.prev[i] = nil
			w.touch[i] = nil
			continue
		end
		local reach = size.w + myW
		if math.abs(rel.X) < reach and math.abs(rel.Z) < size.l + myL then
			w.touch[i] = true -- touching this time: no close pass for it
		end
		local before = w.prev[i]
		w.prev[i] = rel.Z
		if before and (before > 0) ~= (rel.Z > 0) then
			local air = math.abs(rel.X) - reach
			if not w.touch[i] and air > 0 and air < CLOSE and speed >= PASS_SPEED then
				local now = os.clock()
				w.chain = if now - w.last < CHAIN_TIME then math.min(MAX_CHAIN, w.chain + 1) else 1
				w.last = now
				local hook = TrafficService.onPass
				if hook then
					hook(player, w.chain)
					w.touch[i] = nil
					continue
				end
				local coins = PASS_COINS * w.chain
				local ls = player:FindFirstChild("leaderstats")
				local c = ls and ls:FindFirstChild("Coins")
				if c and c:IsA("IntValue") then
					c.Value += coins
					remote:FireClient(player, { type = "ClosePass", coins = coins, chain = w.chain, total = c.Value })
				end
				local passed = TrafficService.onPassed
				if passed then passed(player, w.chain) end
			end
			w.touch[i] = nil
		end
	end
end

-- Sea Road Dash: studs of clear road around cf's lane corridor, looking `look` seconds ahead at `speed` (0 = no cars near)
function TrafficService.clearGap(cf: CFrame, t: number, speed: number, look: number): number
	local gap = math.huge
	for _, car in cars do
		for k = 0, 6 do
			local tau = look * k / 6
			local rel = Traffic.pose(lanes, car, t + tau):PointToObjectSpace((cf * CFrame.new(0, 0, -speed * tau)).Position)
			if math.abs(rel.X) < 16 then gap = math.min(gap, math.abs(rel.Z)) end
		end
	end
	return gap
end

function TrafficService.Init()
	remote = Remotes.Init({ "Trick" }):FindFirstChild("Trick") :: RemoteEvent
end

function TrafficService.Start()
	if not build() then
		warn("TrafficService: no slice road or no TrafficModels; no traffic")
		return
	end
	Players.PlayerRemoving:Connect(function(p) watch[p] = nil end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.1 then return end
		acc = 0
		local t = Workspace:GetServerTimeNow()
		for _, player in Players:GetPlayers() do
			local hull = driving(player)
			if hull then check(player, hull, t) else watch[player] = nil end
		end
	end)
end

return TrafficService
