--!strict
-- ConvoyService (server, Free Roam): the wedding convoy, a job that is better with others.
-- A JUST MARRIED ride starts (TaxiService.onRide "start"): the couple's taxi gets a big "JUST MARRIED / JOIN THE CONVOY!"
-- sign that everyone sees, and drivers within CALL_RANGE get a "Call" toast. A driver who stays close behind the couple's
-- car (within FOLLOW_RANGE, not ahead of it) for JOIN_SECS joins. At the hall (TaxiService.onRide "paid"): every member
-- within ARRIVE_RANGE of the drop-off gets FOLLOW_SHARE x the fare as bonus coins; the couple's driver gets GROUP_SHARE
-- with followers, SOLO_SHARE alone (works solo, smaller); every convoy car honks twice together and everyone gets confetti.
-- A convoy ends when the couple's car is gone or after MAX_SECS.
-- Remote "Convoy": server -> { type = "Call", leader } | { type = "Joined" } | { type = "Paid", coins, n } | { type = "End" }
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local TaxiService = require(script.Parent.TaxiService)

local CALL_RANGE, FOLLOW_RANGE, ARRIVE_RANGE = 500, 90, 140
local JOIN_SECS, MAX_SECS = 4, 300
local FOLLOW_SHARE, GROUP_SHARE, SOLO_SHARE, MIN_PAY = 0.5, 0.5, 0.2, 50

type Convoy = { car: Model, drop: Vector3, t0: number, near: { [Player]: number }, members: { [Player]: boolean }, sign: Instance }

local ConvoyService = {}
local remote: RemoteEvent
local convoys: { [any]: Convoy } = {} -- by the couple's driver

local function send(p: any, msg: { [string]: any })
	if p.Parent then remote:FireClient(p, msg) end -- a player who left has no Parent
end

-- the car a player drives now
function ConvoyService.carOf(player: Player): Model?
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local m = seat and seat.Parent
	if seat and seat.Name == "DriveSeat" and m and m:IsA("Model") and CollectionService:HasTag(m, "Vehicle") then return m end
	return nil
end

-- close behind the couple: near, and not out in front (pure, self-checked)
local function behind(lead: CFrame, pos: Vector3): boolean
	local rel = lead:PointToObjectSpace(pos)
	return Vector3.new(rel.X, 0, rel.Z).Magnitude <= FOLLOW_RANGE and rel.Z > -15 -- -Z is the front
end

local function makeSign(car: Model): Instance
	local bb = Instance.new("BillboardGui")
	bb.Name = "ConvoySign"
	bb.Size = UDim2.fromOffset(240, 80); bb.StudsOffset = Vector3.new(0, 9, 0)
	bb.AlwaysOnTop = true; bb.MaxDistance = CALL_RANGE; bb.LightInfluence = 0
	local function line(text: string, y: number, h: number, color: Color3)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1; t.Size = UDim2.fromScale(1, h); t.Position = UDim2.fromScale(0, y)
		t.Text = text; t.TextScaled = true; t.Font = Enum.Font.FredokaOne; t.TextColor3 = color
		t.TextStrokeTransparency = 0; t.Parent = bb
	end
	line("♥ JUST MARRIED ♥", 0, 0.5, Color3.fromRGB(255, 120, 170))
	line("JOIN THE CONVOY!", 0.5, 0.5, Color3.fromRGB(255, 255, 255))
	bb.Adornee = car.PrimaryPart
	bb.Parent = car.PrimaryPart
	return bb
end

function ConvoyService.stop(leader: any)
	local c = convoys[leader]
	if not c then return end
	convoys[leader] = nil
	c.sign:Destroy()
	for p in c.members do send(p, { type = "End" }) end
end

function ConvoyService.begin(leader: any, car: Model, drop: Vector3)
	ConvoyService.stop(leader)
	if not car.PrimaryPart then return end
	convoys[leader] = { car = car, drop = drop, t0 = os.clock(), near = {}, members = {}, sign = makeSign(car) }
	local at = car.PrimaryPart.Position
	for _, p in Players:GetPlayers() do
		local m = ConvoyService.carOf(p)
		if p ~= leader and m and m.PrimaryPart and (m.PrimaryPart.Position - at).Magnitude <= CALL_RANGE then
			send(p, { type = "Call", leader = leader.Name })
		end
	end
end

local function honk(p: Player)
	TaxiService.Honk(p)
	task.delay(0.5, TaxiService.Honk, p)
end

-- the couple are at the hall: pay everyone who came along; returns the number of followers paid (tests)
function ConvoyService.arrive(leader: any, fare: number): number
	local c = convoys[leader]
	if not c then return 0 end
	convoys[leader] = nil
	c.sign:Destroy()
	local share = math.max(MIN_PAY, math.floor(fare * FOLLOW_SHARE + 0.5))
	local n = 0
	for p in c.members do
		local m = ConvoyService.carOf(p)
		if p.Parent and m and m.PrimaryPart and (m.PrimaryPart.Position - c.drop).Magnitude <= ARRIVE_RANGE then
			n += 1
			PlayerData.AddCoins(p, share, "bonus")
			send(p, { type = "Paid", coins = share, n = 0 })
			honk(p)
		else
			send(p, { type = "End" })
		end
	end
	if PlayerData.Get(leader) then
		local extra = math.max(10, math.floor(fare * (if n > 0 then GROUP_SHARE else SOLO_SHARE) + 0.5))
		PlayerData.AddCoins(leader, extra, "bonus")
		send(leader, { type = "Paid", coins = extra, n = n })
		honk(leader)
	end
	return n
end

function ConvoyService.members(leader: any): { [Player]: boolean }?
	local c = convoys[leader]
	return if c then c.members else nil
end

local function step(dt: number)
	for leader, c in convoys do
		local hull = c.car.PrimaryPart
		if not c.car.Parent or not hull or os.clock() - c.t0 > MAX_SECS then
			ConvoyService.stop(leader)
			continue
		end
		for _, p in Players:GetPlayers() do
			if p == leader or c.members[p] then continue end
			local m = ConvoyService.carOf(p)
			if m and m ~= c.car and m.PrimaryPart and behind(hull.CFrame, m.PrimaryPart.Position) then
				c.near[p] = (c.near[p] or 0) + dt
				if c.near[p] >= JOIN_SECS then
					c.members[p] = true
					send(p, { type = "Joined" })
				end
			else
				c.near[p] = 0
			end
		end
	end
end

function ConvoyService.Init()
	remote = Remotes.Init({ "Convoy" }):FindFirstChild("Convoy") :: RemoteEvent
	local lead = CFrame.new()
	assert(behind(lead, Vector3.new(0, 0, 30)) and behind(lead, Vector3.new(20, 0, -10)) and not behind(lead, Vector3.new(0, 0, -40))
		and not behind(lead, Vector3.new(0, 0, 120)), "ConvoyService: behind")
end

function ConvoyService.Start()
	TaxiService.onRide = function(player: Player, phase: string, rare: string?, vehicle: Model, drop: Vector3, fare: number)
		if phase == "start" and rare == "Wedding" then
			ConvoyService.begin(player, vehicle, drop)
		elseif phase == "paid" then
			ConvoyService.arrive(player, fare)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		ConvoyService.stop(p)
		for _, c in convoys do c.members[p] = nil; c.near[p] = nil end
	end)
	-- Studio only: ServerStorage.ConvoyTest:Invoke(action, ...): "begin" leader car drop | "members" leader | "arrive" leader fare
	if game:GetService("RunService"):IsStudio() then
		local test = Instance.new("BindableFunction")
		test.Name = "ConvoyTest"
		test.OnInvoke = function(action: string, a: any, b: any, c: any): any
			if action == "begin" then ConvoyService.begin(a, b, c) return convoys[a] ~= nil
			elseif action == "members" then
				local n = 0
				for _ in ConvoyService.members(a) or {} do n += 1 end
				return n
			elseif action == "arrive" then return ConvoyService.arrive(a, b) end
			return nil
		end
		test.Parent = game:GetService("ServerStorage")
	end
	local acc = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.25 then return end
		local s = acc
		acc = 0
		step(s)
	end)
end

return ConvoyService
