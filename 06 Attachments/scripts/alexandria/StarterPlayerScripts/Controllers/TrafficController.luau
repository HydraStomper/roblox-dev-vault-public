--!strict
-- TrafficController (client): draws the traffic. Every car is a local copy of ReplicatedStorage.TrafficModels[name],
-- moved each frame along its lane by Shared.Traffic from the server time, so all players see the same cars at the
-- same places and nothing is sent over the network. Copies live in a client-only folder (Workspace.Traffic); cars far
-- from the camera are hidden to save work on phones. Every car has a driver (ReplicatedStorage.TrafficDrivers).
-- Kid-safe: traffic never runs into you. A car that comes up behind your taxi in its lane slows and waits behind it
-- (the cars behind it queue up too), then catches up with its timetable once you move out of the way. If you drive
-- into the side of a car, you hear a bonk, see a puff and are nudged out sideways, a little slower.
-- While a car is held back it is behind the server's timetable, so TrafficService may judge a close pass on it in the
-- wrong place; once it is out of sight (SHOW_DISTANCE) it jumps back onto the timetable and agrees again.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Traffic = require(Shared:WaitForChild("Traffic"))
local SoundKit = require(Shared:WaitForChild("SoundKit"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))
local VFXKit = require(Shared:WaitForChild("VFXKit"))
local DriveInput = require(script.Parent:WaitForChild("DriveInput"))

local TrafficController = {}
-- bike mode sets this: touching a car calls it (a crash) instead of the taxi's bump
TrafficController.onTouch = nil :: ((model: Model) -> ())?
local sounds = SoundKit.new(SoundIds)
local SHOW_DISTANCE = 900 -- studs from the camera; farther cars are hidden
local BUMP_COOLDOWN = 0.8
local GAP = 5 -- studs of clear road a car keeps behind your taxi or the car in front
local CATCH_UP = 0.35 -- how fast a held-back car makes up lost time (0.35 = drives 35 % faster until on time)

type Drawn = { car: Traffic.Car, model: Model, root: BasePart, w: number, l: number, shown: boolean, bumped: number, lag: number, s: number }
local drawn: { Drawn } = {}
local byLane: { [number]: { Drawn } } = {}
local lanes: { Traffic.Lane } = {}
local parked = CFrame.new(0, -500, 0) -- where hidden cars wait

local function make()
	local data = ReplicatedStorage:WaitForChild("TrafficData", 60)
	local models = ReplicatedStorage:WaitForChild("TrafficModels", 60)
	if not data or not models then return end
	local l, c = Traffic.load(data)
	if not l or not c then return end
	lanes = l
	local folder = Instance.new("Folder")
	folder.Name = "Traffic"
	folder.Parent = Workspace
	-- a driver at every wheel (MakeTrafficDrivers): welded to the car's Root, so it moves with the car
	local driverFolder = ReplicatedStorage:FindFirstChild("TrafficDrivers")
	local drivers = if driverFolder then driverFolder:GetChildren() else {}
	for i, car in c do
		local src = models:FindFirstChild(car.model)
		if src and src:IsA("Model") and src.PrimaryPart then
			local m = src:Clone()
			local at = m:GetAttribute("DriverAt")
			local who = drivers[(i - 1) % math.max(#drivers, 1) + 1]
			if typeof(at) == "CFrame" and who and who:IsA("Model") and who.PrimaryPart then
				local d = who:Clone()
				d:PivotTo((m.PrimaryPart :: BasePart).CFrame * at)
				local w = Instance.new("WeldConstraint")
				w.Part0 = m.PrimaryPart; w.Part1 = d.PrimaryPart; w.Parent = d.PrimaryPart
				d.Parent = m
			end
			m:PivotTo(parked)
			m.Parent = folder
			local d: Drawn = { car = car, model = m, root = m.PrimaryPart :: BasePart, shown = false, bumped = 0, lag = 0, s = 0,
				w = (m:GetAttribute("HalfW") :: number?) or 3.6, l = (m:GetAttribute("HalfL") :: number?) or 9.5 }
			table.insert(drawn, d)
			byLane[car.lane] = byLane[car.lane] or {}
			table.insert(byLane[car.lane], d)
		end
	end
end

local function bump(d: Drawn, hull: BasePart, rel: Vector3, cf: CFrame)
	local now = os.clock()
	if now - d.bumped < BUMP_COOLDOWN then return end
	d.bumped = now
	-- nudge out to the side the player is on, and take a little speed off
	local side = cf.RightVector * (if rel.X >= 0 then 1 else -1)
	local v = hull.AssemblyLinearVelocity
	hull.AssemblyLinearVelocity = Vector3.new(v.X * 0.7, v.Y, v.Z * 0.7) + side * 14
	sounds:Play("Bonk", { at = hull })
	pcall(VFXKit.Burst, "Puff", hull.Position + Vector3.yAxis * 2, nil, 0.8)
end

-- distance along the lane from a to b (wrapping round the loop)
local function ahead(lane: Traffic.Lane, a: number, b: number): number
	return (b - a) % lane.length
end

local function update(dt: number)
	if #drawn == 0 then return end
	dt = math.min(dt, 0.1)
	local t = Workspace:GetServerTimeNow()
	local camPos = Workspace.CurrentCamera.CFrame.Position
	local hull = if DriveInput.driving then DriveInput.hull else nil
	local myW, myL = 3.4, 9
	if hull then myW, myL = hull.Size.X / 0.96 / 2, hull.Size.Z / 0.95 / 2 end
	for li, list in byLane do
		local lane = lanes[li]
		-- where each car would be on time, minus the time it has lost waiting
		for _, d in list do
			d.lag = math.max(0, d.lag - dt * CATCH_UP)
			d.s = (d.car.offset + d.car.speed * (t - d.lag)) % lane.length
		end
		-- front to back, so a car only ever waits for the one ahead of it
		table.sort(list, function(a, b) return a.s > b.s end)
		for i, d in list do
			local limit = math.huge -- how far along the lane this car may go
			-- your taxi in this lane, ahead of the car
			if hull then
				local here = Traffic.pose(lanes, d.car, t - d.lag)
				local rel = here:PointToObjectSpace(hull.Position)
				if rel.Z < 0 and -rel.Z < 80 and math.abs(rel.X) < d.w + myW + 1 then
					limit = math.min(limit, d.s + (-rel.Z) - (d.l + myL + GAP))
				end
			end
			-- the car in front (the list is sorted, so i - 1; the first car follows the last one round the loop)
			local front = list[if i > 1 then i - 1 else #list]
			if front ~= d then
				local gap = ahead(lane, d.s, front.s)
				if gap < 120 then limit = math.min(limit, d.s + gap - (d.l + front.l + GAP)) end
			end
			if d.s > limit then
				-- hold it back: turn the overshoot into lost time. At most one frame's worth (plus the catch-up), so a
				-- car stops but never jumps backwards; if you cut in closer than that, the bump nudges you out.
				d.lag += math.min(dt * (1 + CATCH_UP), (d.s - limit) / d.car.speed)
				d.s = (d.car.offset + d.car.speed * (t - d.lag)) % lane.length
			end
		end
	end
	for _, d in drawn do
		local cf = Traffic.pose(lanes, d.car, t - d.lag)
		if (cf.Position - camPos).Magnitude < SHOW_DISTANCE then
			d.root.CFrame = cf
			d.shown = true
			if hull then
				local rel = cf:PointToObjectSpace(hull.Position)
				if math.abs(rel.X) < d.w + myW - 0.4 and math.abs(rel.Z) < d.l + myL - 0.6 then
					local hook = TrafficController.onTouch
					if hook then hook(d.model) else bump(d, hull, rel, cf) end
				end
			end
		else
			-- out of sight: a car that was held back jumps back onto the timetable, so it agrees with the server again
			d.lag = 0
			if d.shown then
				d.root.CFrame = parked
				d.shown = false
			end
		end
	end
end

function TrafficController.Start()
	task.spawn(make)
	RunService:BindToRenderStep("Traffic", Enum.RenderPriority.Camera.Value - 1, update)
end

return TrafficController
