--!strict
-- CheckpointService (server, mode Checkpoint): GREY BOX. The player is a traffic officer on foot at a checkpoint on
-- the sea road (cones, a booth). Cars come one at a time and stop at the line; the officer looks at the licence
-- (big photo, green or red date stamp, class icon) and the driver, then picks a verdict:
--   WAVE ON       everything is fine
--   TICKET        the licence date is out (red stamp): a small fine for the driver
--   TAKE LICENCE  the licence class does not match the vehicle (car licence in a minibus)
--   PULL OVER     the photo is not the driver
-- At most one thing is wrong with a car. A right verdict pays coins and counts toward the shift (QUOTA cars); a
-- wrong one just shows the right answer (kid-safe: nothing is ever taken from the player). A finished shift pays a
-- bonus; every SHIFTS_PER_RANK shifts the officer goes up a rank (data: shifts, rank). Sometimes a pulled-over car
-- tries to sneak off: it wobbles, spins round, bumps a cone and stops (comic, nobody hurt), then parks.
-- Every verdict plays a scene (leave): the ticket or the licence flies across, the car hops, parks or drives on, the driver says a line.
-- The server makes every case and keeps the answer; the client only sends the verdict.
-- Art: the booth, cones and lift barrier come from ServerStorage.CityKit (C01-C03, owner's yes 2026-11-13); without them
-- the grey boxes are built instead. The barrier arm swings up on every verdict and down when the next car comes.
-- Remote "Checkpoint": client -> { verdict = "wave" | "ticket" | "take" | "pull" }
--                      server -> { type = "Car", case } | { type = "Verdict", ... } | { type = "Shift", ... } | { type = "State", ... }
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RoadSpec = require(ReplicatedStorage.Shared.RoadSpec)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)

local CheckpointService = {}
-- QuestService sets this: quest/badge events (player, "right"|"catch"|"shift", value)
CheckpointService.onEvent = nil :: ((player: Player, kind: string, value: number) -> ())?
local PIECE = 12 -- the road piece the checkpoint stands on
local LANE_X = RoadSpec.LANE_INNER -- the lane the cars come along (drives toward the piece's -Z)
local QUOTA = 8
local SHIFTS_PER_RANK = 2
local RIGHT_COINS = 5
local SHIFT_COINS = 40
local RANKS = { "CADET", "OFFICER", "SERGEANT", "INSPECTOR", "CAPTAIN", "CHIEF" }
local THIS_YEAR = 2026
-- the name on a licence fits the face on it (a random name put OMAR on a girl with a bow)
local BOYS = { "SAMI", "OMAR", "KARIM", "HANY", "TAREK", "ADAM", "ZIAD" }
local GIRLS = { "NOUR", "MONA", "LAILA", "YASMIN", "DINA", "SALMA", "HANA" }
local LAST = { "F.", "K.", "M.", "R.", "S.", "T.", "A.", "H." }
local BOOT = { "3 rubber ducks", "a watermelon", "12 watermelons", "a beach umbrella", "a sleepy cat (it hid in there)", "fishing rods",
	"a box of mangoes", "a toy boat", "nothing, it is empty", "a birthday cake", "two footballs", "a very big rubber duck" }
local CARS = { "CityHatch", "FamilyWagon", "ModernSaloon", "Desert4x4", "Pickup", "Minibus" }

export type Case = { name: string, photo: number, driver: number, year: number, valid: boolean, licence: string, vehicle: string,
	model: string, boot: string, answer: string }
type Shift = { case: Case?, car: Model?, done: number, busy: boolean }
local shifts: { [Player]: Shift } = {}
local remote: RemoteEvent
local base: CFrame -- the stop line, facing the way the cars drive
local folder: Folder
local cones: { PVInstance } = {}
type Arm = { hinge: CFrame, parts: { [BasePart]: CFrame }, angle: NumberValue }
local arm: Arm? = nil

-- a copy of an art template from ServerStorage.CityKit, or nil (then the grey box is used)
local function art(name: string): Model?
	local kit = ServerStorage:FindFirstChild("CityKit")
	local t = kit and kit:FindFirstChild(name)
	return if t and t:IsA("Model") then t:Clone() else nil
end

-- swing the barrier arm: up = true lifts it 80 degrees about its pivot
local function swingArm(up: boolean)
	local a = arm
	if not a then return end
	TweenService:Create(a.angle, TweenInfo.new(if up then 0.7 else 0.9, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Value = if up then 80 else 0 }):Play()
end

local function rankName(r: number): string
	return RANKS[math.clamp(r, 1, #RANKS)]
end

-- the drivers in name order: the same list on the server and on every client (GetChildren's order is not promised to
-- match, so photo n could be a different person on screen than in the car)
local function driverList(): { Instance }
	local drivers = ReplicatedStorage:FindFirstChild("TrafficDrivers")
	local list = if drivers then drivers:GetChildren() else {}
	table.sort(list, function(a, b) return a.Name < b.Name end)
	return list
end

local function classOf(model: string): string
	return if model == "Minibus" then "BUS" else "CAR"
end

local function makeCase(): Case
	local nDrivers = math.max(1, #driverList())
	local model = CARS[math.random(#CARS)]
	local vehicle = classOf(model)
	local driver = math.random(nDrivers)
	local c: Case = { name = "", photo = driver, driver = driver,
		year = THIS_YEAR + math.random(1, 5), valid = true, licence = vehicle, vehicle = vehicle, model = model,
		boot = BOOT[math.random(#BOOT)], answer = "wave" }
	local roll = math.random()
	if roll < 0.2 then
		c.valid = false
		c.year = THIS_YEAR - math.random(1, 4)
		c.answer = "ticket"
	elseif roll < 0.35 then
		c.licence = if vehicle == "BUS" then (if math.random() < 0.5 then "CAR" else "BIKE") else (if math.random() < 0.5 then "BUS" else "BIKE")
		c.answer = "take"
	elseif roll < 0.5 and nDrivers > 1 then
		local other = math.random(nDrivers - 1)
		c.photo = if other >= driver then other + 1 else other
		c.answer = "pull"
	end
	local face = driverList()[c.photo]
	local first = if face and (face:FindFirstChild("ArtBow") or face:FindFirstChild("ArtPonytail")) then GIRLS else BOYS
	c.name = first[math.random(#first)] .. " " .. LAST[math.random(#LAST)]
	return c
end

-- move a car from one place to another over time, eased (anchored model)
local function glide(model: Model, from: CFrame, to: CFrame, seconds: number, spin: number?)
	local t = 0
	while t < seconds and model.Parent do
		t += RunService.Heartbeat:Wait()
		local a = math.clamp(t / seconds, 0, 1)
		local e = a * a * (3 - 2 * a)
		local cf = from:Lerp(to, e)
		if spin then cf *= CFrame.Angles(0, spin * e, 0) end
		model:PivotTo(cf)
	end
end

local function spawnCar(c: Case): Model?
	local src = ReplicatedStorage:FindFirstChild("TrafficModels") and (ReplicatedStorage :: any).TrafficModels:FindFirstChild(c.model)
	if not src then return nil end
	local m = src:Clone() :: Model
	local at = m:GetAttribute("DriverAt")
	local who = driverList()[c.driver]
	if typeof(at) == "CFrame" and who and who:IsA("Model") and who.PrimaryPart and m.PrimaryPart then
		local d = who:Clone()
		d:PivotTo(m.PrimaryPart.CFrame * at)
		local w = Instance.new("WeldConstraint")
		w.Part0 = m.PrimaryPart; w.Part1 = d.PrimaryPart; w.Parent = d.PrimaryPart
		d.Parent = m
	end
	m:PivotTo(base * CFrame.new(0, 0, 160))
	m.Parent = folder
	return m
end

local function send(player: Player, msg: { [string]: any })
	remote:FireClient(player, msg)
end

local function state(player: Player)
	local s = shifts[player]
	local data = PlayerData.Get(player)
	send(player, { type = "State", done = if s then s.done else 0, quota = QUOTA, rank = rankName(if data then data.rank else 1),
		shifts = if data then data.shifts else 0, year = THIS_YEAR })
end

local function nextCar(player: Player)
	local s = shifts[player]
	if not s or not player.Parent then return end
	s.busy = true
	local c = makeCase()
	local car = spawnCar(c)
	s.case = c
	s.car = car
	swingArm(false)
	if car then glide(car, base * CFrame.new(0, 0, 160), base * CFrame.new(0, 0, 8), 4) end
	if shifts[player] ~= s then return end
	s.busy = false
	send(player, { type = "Car", case = { name = c.name, photo = c.photo, driver = c.driver, year = c.year, valid = c.valid,
		licence = c.licence, vehicle = c.vehicle, boot = c.boot } })
end

local function bumpCone()
	local cone = cones[math.random(#cones)]
	if not cone then return end
	local home = cone:GetPivot()
	cone:PivotTo(home * CFrame.Angles(math.rad(80), 0, 0) + Vector3.new(0, -0.6, 0))
	task.delay(4, function() if cone.Parent then cone:PivotTo(home) end end)
end

-- what the driver says for each verdict, when it was the right call and when it was not (kind either way: nobody is told off)
local SAY = {
	wave = { right = { "Thank you, officer!", "Have a nice day!", "Beep beep! Bye!" }, wrong = { "Phew... that was close!", "Hee hee, bye bye!" } },
	ticket = { right = { "Oops! I forgot the date.", "Sorry, officer!" }, wrong = { "A ticket? But my licence is fine!", "Huh? What for?" } },
	take = { right = { "Oh no, the wrong licence!", "I will take the bus home..." }, wrong = { "Hey, that is my licence!", "But I can drive this!" } },
	pull = { right = { "Uh oh... you got me!", "Oh dear. That is not my photo." }, wrong = { "Me? What did I do?", "But that IS me!" } },
}

local function pick(list: { string }): string
	return list[math.random(#list)]
end

-- a speech bubble over the car for a moment
local function say(car: Model, text: string)
	local root = car.PrimaryPart or car:FindFirstChildWhichIsA("BasePart", true)
	if not root then return end
	local old = root:FindFirstChild("Say")
	if old then old:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Say"; bb.Size = UDim2.fromScale(18, 3.4); bb.StudsOffset = Vector3.new(0, 9, 0); bb.AlwaysOnTop = true; bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = Color3.new(1, 1, 1); t.Text = text; t.TextScaled = true
	t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.fromRGB(16, 24, 56)
	local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0.4, 0); corner.Parent = t
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0.05, 0); pad.PaddingRight = UDim.new(0.05, 0); pad.Parent = t
	t.Parent = bb
	bb.Parent = root
	Debris:AddItem(bb, 2.6)
end

-- a ticket or a licence card flips through the air from one place to another
local function fly(from: Vector3, to: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Size = Vector3.new(1.8, 0.1, 1.2); p.Color = color; p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.CFrame = CFrame.new(from)
	p.Parent = folder
	task.spawn(function()
		local t = 0
		while t < 0.6 do
			t += RunService.Heartbeat:Wait()
			local a = math.min(t / 0.6, 1)
			p.CFrame = CFrame.new(from:Lerp(to, a) + Vector3.yAxis * math.sin(a * math.pi) * 4) * CFrame.Angles(a * 9, a * 5, 0)
		end
		p:Destroy()
	end)
end

-- a happy little hop on the spot
local function hop(car: Model)
	local a = car:GetPivot()
	local t = 0
	while t < 0.35 and car.Parent do
		t += RunService.Heartbeat:Wait()
		car:PivotTo(a + Vector3.yAxis * math.sin(math.min(t / 0.35, 1) * math.pi) * 1.2)
	end
	if car.Parent then car:PivotTo(a) end
end

local function driveOff(car: Model, seconds: number)
	local a = car:GetPivot()
	glide(car, a, a * CFrame.new(0, 0, -220), seconds)
	if car.Parent then car:Destroy() end
end

-- over to the kerb lane, out of the next car's way
local function park(car: Model)
	local a = car:GetPivot()
	glide(car, a, a * CFrame.new(RoadSpec.LANE_OUTER - RoadSpec.LANE_INNER, 0, -18), 1.6)
end

-- every verdict plays its own little scene, right or wrong (owner 2026-11-15). A wrong call on a good driver ends
-- kindly: they get their licence back or are let go, and drive on.
local function leave(player: Player, car: Model, v: string, right: boolean, runner: boolean, answer: string)
	local mood = if right then "right" else "wrong"
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local me = if root and root:IsA("BasePart") then root.Position + Vector3.yAxis else base.Position + Vector3.new(0, 4, 0)
	local at = car:GetPivot().Position + Vector3.yAxis * 3
	local TICKET, LICENCE = Color3.new(1, 1, 1), Color3.fromRGB(150, 200, 240)
	if runner then
		-- tries to sneak off: lurches forward, spins round, bumps a cone, stops, then parks at the kerb
		local a = car:GetPivot()
		glide(car, a, a * CFrame.new(0, 0, -26), 0.9, math.pi * 2)
		bumpCone()
		say(car, "Oops... OK, OK, I will stop!")
		task.wait(1.2)
		park(car)
		task.wait(1.5)
		if car.Parent then car:Destroy() end
	elseif not right and answer ~= "wave" and v ~= "wave" then
		-- something WAS wrong, just not what the officer picked: the driver slips away
		if v == "ticket" then fly(me, at, TICKET) else park(car) end
		task.wait(0.6)
		say(car, "Not that, officer... bye!")
		driveOff(car, 2.4)
	elseif v == "wave" then
		say(car, pick(SAY.wave[mood]))
		if right then hop(car) end
		driveOff(car, if right then 4 else 2.4) -- a driver who got away with it zooms off
	elseif v == "ticket" then
		fly(me, at, TICKET)
		task.wait(0.6)
		say(car, pick(SAY.ticket[mood]))
		task.wait(0.5)
		driveOff(car, if right then 4 else 6) -- a puzzled driver creeps away
	elseif v == "take" then
		say(car, pick(SAY.take[mood]))
		fly(at, me, LICENCE)
		task.wait(0.7)
		park(car)
		task.wait(1.3)
		if right then
			if car.Parent then car:Destroy() end
		else
			fly(me, car:GetPivot().Position + Vector3.yAxis * 3, LICENCE) -- sorry! the licence goes back
			task.wait(0.7)
			say(car, "My licence is back! Thank you!")
			hop(car)
			driveOff(car, 4)
		end
	else
		say(car, pick(SAY.pull[mood]))
		park(car)
		task.wait(1.5)
		if right then
			if car.Parent then car:Destroy() end
		else
			say(car, "I can go? Thanks, officer!")
			hop(car)
			driveOff(car, 4)
		end
	end
end

local function verdict(player: Player, v: string)
	local s = shifts[player]
	if not s or s.busy or not s.case then return end
	local c = s.case :: Case
	local car = s.car
	s.case = nil
	s.busy = true
	local right = v == c.answer
	local coins = 0
	local data = PlayerData.Get(player)
	if right then
		s.done += 1
		coins = RIGHT_COINS
		PlayerData.AddCoins(player, coins)
		local hook = CheckpointService.onEvent
		if hook then
			hook(player, "right", 1)
			if v == "pull" then hook(player, "catch", 1) end
		end
	end
	local runner = c.answer == "pull" and v == "pull" and math.random() < 0.5
	send(player, { type = "Verdict", right = right, answer = c.answer, coins = coins, done = s.done, quota = QUOTA, runner = runner,
		total = PlayerData.Coins(player) })
	swingArm(true)
	if car then task.spawn(leave, player, car, v, right, runner, c.answer) end
	if s.done >= QUOTA and data then
		s.done = 0
		local shiftsDone = (data.shifts :: number) + 1
		PlayerData.Set(player, "shifts", shiftsDone)
		local rank = data.rank :: number
		local up = false
		if shiftsDone % SHIFTS_PER_RANK == 0 and rank < #RANKS then
			rank += 1
			PlayerData.Set(player, "rank", rank)
			up = true
		end
		PlayerData.AddCoins(player, SHIFT_COINS)
		if CheckpointService.onEvent then CheckpointService.onEvent(player, "shift", rank) end
		task.wait(1.5)
		send(player, { type = "Shift", coins = SHIFT_COINS, shifts = shiftsDone, rank = rankName(rank), rankUp = up, total = PlayerData.Coins(player) })
		task.wait(3)
	else
		task.wait(if runner then 4 elseif v == "take" or v == "pull" then 3.2 elseif v == "ticket" then 2.2 else 1.5) -- let the scene play
	end
	if shifts[player] == s then nextCar(player) end
end

local function build()
	local slice = Workspace:FindFirstChild("SeaFrontSlice")
	local road = slice and slice:FindFirstChild("Road")
	if not road then return false end
	local piece: CFrame? = nil
	for _, m in road:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Index") == PIECE then piece = m:GetPivot() end
	end
	if not piece then return false end
	base = (piece :: CFrame) * CFrame.new(LANE_X, 0, 0)
	folder = Instance.new("Folder")
	folder.Name = "Checkpoint"
	folder.Parent = Workspace
	local function block(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Anchored = true
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = folder
		return p
	end
	-- booth on the pavement (its open front faces the road), stop line, cones each side of the lane, lift barrier, sign
	local p = piece :: CFrame
	local booth = art("C01_Booth")
	if booth then
		-- the pavement is 7.9 studs wide now (the booth was 10.4 deep): scaled to 70 percent, front on the kerb, back just short of
		-- the building line; 14 studs along, clear of the bus shelter (which stands at 0 +-10)
		booth:ScaleTo(0.7)
		booth:PivotTo(p * CFrame.new(RoadSpec.KERB + 0.1, 0.6, 14))
		booth.Parent = folder
	else
		block("Booth", Vector3.new(8, 9, 8), p * CFrame.new(44.5, 4.6, 6), Color3.fromRGB(235, 235, 240))
		block("BoothRoof", Vector3.new(10, 1, 10), p * CFrame.new(44.5, 9.6, 6), Color3.fromRGB(30, 60, 140))
		block("BoothWindow", Vector3.new(0.2, 3, 5), p * CFrame.new(40.45, 5.5, 6), Color3.fromRGB(150, 200, 230), Enum.Material.Glass)
	end
	block("StopLine", Vector3.new(7, 0.1, 1.2), base * CFrame.new(0, 0.06, -3), Color3.new(1, 1, 1))
	for i = -3, 3 do
		for _, x in { -5, 5 } do
			local model = art("C02_Cone")
			if model then
				model:PivotTo(base * CFrame.new(x, 0, i * 8))
				model.Parent = folder
				table.insert(cones, model)
			else
				local cone = block("Cone", Vector3.new(2.6, 1.4, 1.4), base * CFrame.new(x, 1.3, i * 8), Color3.fromRGB(255, 120, 30))
				cone.Shape = Enum.PartType.Cylinder
				cone.CFrame = cone.CFrame * CFrame.Angles(0, 0, math.rad(90))
				table.insert(cones, cone)
			end
		end
	end
	-- the lift barrier just past the stop line: post by the kerb, arm across the lane toward the median
	local barrier = art("C03_Barrier")
	if barrier and barrier.PrimaryPart then
		barrier:PivotTo(base * CFrame.new(9, 0, -5))
		barrier.Parent = folder
		local hinge = (barrier.PrimaryPart :: BasePart).CFrame * CFrame.new(-1.04, 5.08, 0) -- the pivot pin, in front of the post's head
		local a: Arm = { hinge = hinge, parts = {}, angle = Instance.new("NumberValue") }
		for _, d in barrier:GetChildren() do
			if d:IsA("BasePart") and (d.Name == "Arm" or d.Name == "ArmWhite") then a.parts[d] = hinge:ToObjectSpace(d.CFrame) end
		end
		a.angle.Changed:Connect(function(deg: number)
			-- the arm points along the hinge's -X: turning about -Z lifts its far end
			local turned = a.hinge * CFrame.Angles(0, 0, -math.rad(deg))
			for part, rel in a.parts do part.CFrame = turned * rel end
		end)
		arm = a
	end
	local sign = block("Sign", Vector3.new(0.4, 4, 10), p * CFrame.new(RoadSpec.KERB - 1.5, 6, 20), Color3.fromRGB(30, 60, 140))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Left
	sg.CanvasSize = Vector2.new(500, 200)
	sg.Parent = sign
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "CHECKPOINT"; t.TextScaled = true
	t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.fromRGB(255, 205, 40)
	t.Parent = sg
	-- the officer starts by the lane, next to the stop line
	for _, s in Workspace:GetChildren() do
		if s:IsA("SpawnLocation") then s.Enabled = false end
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "CheckpointSpawn"
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = base * CFrame.new(9, 0.6, 2)
	spawn.Anchored = true; spawn.CanCollide = false; spawn.CanQuery = false; spawn.Transparency = 1; spawn.Duration = 0
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then decal:Destroy() end
	spawn.Parent = Workspace
	return true
end

-- the officer's uniform (CityKit O01-O04, owner's yes 2026-11-13): every part is welded to its R15 body part, whose centre is
-- the piece's origin. A missing template just leaves that item off.
local UNIFORM = { O01_Cap = "Head", O02_Badge = "RightUpperArm", O03_Belt = "LowerTorso", O04_Vest = "UpperTorso" }
local function dress(character: Model)
	for template, limb in UNIFORM do
		local t, body = art(template), character:WaitForChild(limb, 10)
		local root = t and t.PrimaryPart
		if t and root and body and body:IsA("BasePart") then
			for _, src in t:GetChildren() do
				if src:IsA("MeshPart") then
					src.CFrame = body.CFrame * root.CFrame:ToObjectSpace(src.CFrame)
					src.Anchored = false; src.CanCollide = false; src.CanQuery = false; src.CanTouch = false; src.Massless = true
					src.Name = "Uniform" .. src.Name
					local w = Instance.new("WeldConstraint")
					w.Part0 = body; w.Part1 = src; w.Parent = src
					src.Parent = character
				end
			end
			t:Destroy()
		end
	end
end

local function begin(player: Player)
	player.CharacterAdded:Connect(dress)
	if player.Character then task.spawn(dress, player.Character) end
	local t0 = os.clock()
	while not player:GetAttribute("DataLoaded") and os.clock() - t0 < 30 and player.Parent do task.wait(0.2) end
	if not player.Parent then return end
	shifts[player] = { done = 0, busy = false }
	state(player)
	task.wait(2)
	nextCar(player)
end

function CheckpointService.Init()
	remote = Remotes.Init({ "Checkpoint" }):FindFirstChild("Checkpoint") :: RemoteEvent
	local ok, Admin = pcall(require, script.Parent:FindFirstChild("AdminService") :: ModuleScript)
	if ok then
		Admin.Register("cp_shift", "FINISH SHIFT", function(p: Player)
			local s = shifts[p]
			if not s then return "No shift" end
			s.done = QUOTA - 1
			state(p)
			return "Next right car ends the shift"
		end)
		Admin.Register("cp_rank", "RANK UP", function(p: Player)
			local data = PlayerData.Get(p)
			if not data then return "No data" end
			PlayerData.Set(p, "rank", math.min(#RANKS, (data.rank :: number) + 1))
			state(p)
			return "Rank " .. rankName(data.rank)
		end)
	end
end

function CheckpointService.Start()
	if not build() then
		warn("CheckpointService: no slice road; no checkpoint")
		return
	end
	RemoteGuard.Bind(remote, {
		minInterval = 0.3,
		validate = function(_, msg: any)
			return type(msg) == "table" and (msg.verdict == "wave" or msg.verdict == "ticket" or msg.verdict == "take" or msg.verdict == "pull")
		end,
		handler = function(player: Player, msg: any) verdict(player, msg.verdict) end,
	})
	Players.PlayerAdded:Connect(begin)
	for _, p in Players:GetPlayers() do task.spawn(begin, p) end
	Players.PlayerRemoving:Connect(function(p)
		local s = shifts[p]
		if s and s.car and s.car.Parent then s.car:Destroy() end
		shifts[p] = nil
	end)
end

return CheckpointService
