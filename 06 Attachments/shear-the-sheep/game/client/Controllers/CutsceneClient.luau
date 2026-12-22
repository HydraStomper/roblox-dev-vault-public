--!strict
-- CutsceneClient: the story. The opening plays at the start of every new run: a talk with the farmer (owner, 2026-11-09: no flyover of the fields).
-- A continued run never plays it. Anyone who has seen it before gets Skip.
-- The ending plays when the Mega Ram is bald: the sheep step out of sight, the camera sweeps in, the Vault opens in a burst of gold on a pile of riches
-- under fireworks, then the Game Complete screen comes up.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local UI = Shared:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Cursor = require(UI:WaitForChild("Cursor"))
local Fx = require(script.Parent.Fx)
local ViewmodelClient = require(script.Parent.ViewmodelClient)
local FlockClient = require(script.Parent.FlockClient)

local Cutscene = {}

local player = Players.LocalPlayer
local c: any
local skipped = false
local playing = false
local endingBusy = false
local camBack: CFrame? = nil
local fovBack = 70
local fade: Frame
local camTween: Tween? = nil -- the camera move in progress; a skip or the end stops it, or it would keep holding the camera

-- every scripted camera move goes through here, so leave() can stop the last one
local function camTo(info: TweenInfo, goal: { [string]: any })
	if camTween then camTween:Cancel() end
	local t = TweenService:Create(workspace.CurrentCamera, info, goal)
	camTween = t
	t:Play()
end
local VAULT_DEFAULT = Vector3.new(300, 68, -1130)

local function working(p: number): Instance?
	local pf = workspace.Farm:FindFirstChild(Config.Pastures[p].folder)
	return pf and pf:FindFirstChild("Working")
end

local function vaultModel(): Model?
	local w = working(8)
	return w and w:FindFirstChild("WoolVault") :: Model?
end

local function stream(at: Vector3)
	task.spawn(function()
		pcall(function() player:RequestStreamAroundAsync(at, 2) end)
	end)
end

-- ---- on and off stage
local function fadeTo(a: number, seconds: number)
	TweenService:Create(fade, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 - a }):Play()
end

local function bars(on: boolean)
	-- each bar reaches far past the canvas, so it fills any screen shape
	local h = 130 / 1080
	local info = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	c.TopBar.AnchorPoint = Vector2.new(0.5, 1)
	c.BottomBar.AnchorPoint = Vector2.new(0.5, 0)
	c.TopBar.Size = UDim2.fromScale(3, 1)
	c.BottomBar.Size = UDim2.fromScale(3, 1)
	TweenService:Create(c.TopBar, info, { Position = UDim2.fromScale(0.5, if on then h else -0.4) }):Play()
	TweenService:Create(c.BottomBar, info, { Position = UDim2.fromScale(0.5, if on then 1 - h else 1.4) }):Play()
end

local function enter(canSkip: boolean)
	playing = true
	skipped = false
	local cam = workspace.CurrentCamera
	camBack, fovBack = cam.CFrame, cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
	player:SetAttribute("Busy", true)
	player:SetAttribute("InCutscene", true)
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r then r.Anchored = true end
	GuiService.TouchControlsEnabled = false
	ViewmodelClient.Show(false)
	Kit.Close()
	ProximityPromptService.Enabled = false
	Kit.Gui("RunHUD").Enabled = false
	Kit.Gui("RunPopups").Enabled = false
	Kit.Gui("Cutscene").Enabled = true
	Cursor.Hold("cutscene", canSkip)
	c.Dialog.Visible = false
	Kit.Show(c.TitleLabel, false)
	c.SkipButton.Visible = canSkip
	bars(true)
end

local function leave(hudBack: boolean)
	local cam = workspace.CurrentCamera
	-- owner, Update 5: after Skip the character walked but the camera stayed put. A camera move still playing kept setting it: stop it first.
	if camTween then
		camTween:Cancel()
		camTween = nil
	end
	cam.FieldOfView = fovBack
	cam.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then cam.CameraSubject = hum end
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r then r.Anchored = false end
	GuiService.TouchControlsEnabled = true
	ProximityPromptService.Enabled = true
	ViewmodelClient.Show(true)
	bars(false)
	task.delay(0.55, function() Kit.Gui("Cutscene").Enabled = false end)
	if hudBack then
		Kit.Gui("RunHUD").Enabled = true
		Kit.Gui("RunPopups").Enabled = true
	end
	Cursor.Hold("cutscene", false)
	player:SetAttribute("Busy", false)
	player:SetAttribute("InCutscene", false)
	playing = false
end

local function waitFor(seconds: number)
	local t = os.clock() + seconds
	while os.clock() < t and not skipped do RunService.RenderStepped:Wait() end
end

local function line(who: string, text: string, seconds: number)
	if skipped then return end
	c.Dialog.Visible = true
	Kit.Set(c.Dialog.NameLabel, who)
	Kit.Pop(c.Dialog, 1.05)
	-- the words type themselves, with a soft voice blip: low for the farmer, higher for you
	for i = 1, #text do
		if skipped then break end
		Kit.Set(c.Dialog.LineLabel, string.sub(text, 1, i))
		if i % 3 == 0 and string.sub(text, i, i) ~= " " then Fx.Sound("Talk", { pitch = if who == "Farmer" then 0.8 else 1.15 }) end
		task.wait(0.022)
	end
	Kit.Set(c.Dialog.LineLabel, text)
	waitFor(seconds)
end

-- ---- the camera's path: a smooth curve through the points, looking along a second curve
local function catmull(a: Vector3, b: Vector3, d: Vector3, e: Vector3, t: number): Vector3
	local t2, t3 = t * t, t * t * t
	return ((b * 2) + (d - a) * t + (a * 2 - b * 5 + d * 4 - e) * t2 + (b * 3 - a - d * 3 + e) * t3) * 0.5
end

local function along(points: { Vector3 }, k: number): Vector3
	local n = #points
	local f = math.clamp(k, 0, 1) * (n - 1)
	local i = math.min(math.floor(f) + 1, n - 1)
	return catmull(points[math.max(i - 1, 1)], points[i], points[i + 1], points[math.min(i + 2, n)], f - (i - 1))
end

local function fly(path: { Vector3 }, looks: { Vector3 }, seconds: number, each: ((number) -> ())?)
	local cam = workspace.CurrentCamera
	local start = os.clock()
	while not skipped do
		local k = (os.clock() - start) / seconds
		if k >= 1 then break end
		local eased = k * k * (3 - 2 * k)
		eased = eased * 0.35 + k * 0.65 -- it hardly slows down in the middle, only at the two ends
		cam.CFrame = CFrame.lookAt(along(path, eased), along(looks, eased))
		if each then each(eased) end
		RunService.RenderStepped:Wait()
	end
end

-- ---- the opening
local function farmerAt(cf: CFrame): Model?
	local npc = ReplicatedStorage.Assets:FindFirstChild("NPC")
	local src = npc and npc:FindFirstChild("Farmer") :: Model?
	if not src then return nil end
	local m = src:Clone()
	m:PivotTo(cf)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	m.Parent = workspace
	return m
end

local function animateFarmer(m: Model): () -> ()
	local arm = m:FindFirstChild("ArmR") :: BasePart?
	local head = m:FindFirstChild("Head") :: BasePart?
	local hat = m:FindFirstChild("Hat") :: BasePart?
	local base = m:GetPivot()
	local armAt, headAt, hatAt = arm and arm.CFrame, head and head.CFrame, hat and hat.CFrame
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock()
		m:PivotTo(base * CFrame.new(0, math.abs(math.sin(t * 3)) * 0.12, 0))
		local turn = CFrame.Angles(math.sin(t * 2.2) * 0.1, math.sin(t * 1.3) * 0.12, 0)
		local up = base:ToObjectSpace(m:GetPivot())
		if arm and armAt then
			local shoulder = armAt * CFrame.new(0, arm.Size.Y * 0.4, 0)
			arm.CFrame = base * up * base:ToObjectSpace(shoulder * CFrame.Angles(math.sin(t * 7) * 0.5 + 0.9, 0, 0) * CFrame.new(0, -arm.Size.Y * 0.4, 0))
		end
		if head and headAt then head.CFrame = base * up * base:ToObjectSpace(headAt * turn) end
		if hat and hatAt and head and headAt then hat.CFrame = head.CFrame * headAt:ToObjectSpace(hatAt) end
	end)
	return function() conn:Disconnect() end
end

local function ground(at: Vector3, ignore: { Instance }): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(at + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), params)
	return if hit then hit.Position else at
end

-- Owner, 2026-11-09: the opening is a talk with the farmer, nothing else. He has no wool left and needs more; you promise to shear his sheep; he
-- promises the treasure at the top, and warns you about the huge sheep that guards it: grow strong and shear all of it. You face him the whole time.
-- Shots: a wide two-shot, over your shoulder onto him, over his shoulder onto you, and a close-up for the warning. Story music under it, which drops out
-- for the warning (a far-off giant baa and a rumble), then comes back.
local function opening()
	local cam = workspace.CurrentCamera
	local char = player.Character
	local head = char and char:WaitForChild("Head", 8) :: BasePart?
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local state = ReplicatedStorage:WaitForChild("RunState")
	if not char or not head or not root then return end
	enter(Store.Profile.introStarted == true)
	Remotes.Get("IntroDone"):FireServer("started")
	-- the farmer stands between you and the press, the way the first wool goes, and you turn to face him
	local press1 = (state:GetAttribute("Press1") or root.Position + root.CFrame.LookVector * 20) :: Vector3
	local dir = Vector3.new(press1.X - root.Position.X, 0, press1.Z - root.Position.Z)
	dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
	local right = dir:Cross(Vector3.yAxis).Unit
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	local feet = ground(root.Position + dir * 9, { char })
	local farmer = farmerAt(CFrame.lookAt(feet, Vector3.new(root.Position.X, feet.Y, root.Position.Z)))
	local stopFarmer = if farmer then animateFarmer(farmer) else function() end
	local me = head.Position
	local him = if farmer then farmer:GetPivot().Position + Vector3.new(0, 5.4, 0) else me + dir * 9
	local mid = (me + him) / 2
	-- your own character shows (first person normally hides it from you)
	local showMe = RunService.RenderStepped:Connect(function()
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") and not d:FindFirstAncestorOfClass("Tool") then d.LocalTransparencyModifier = 0 end
		end
	end)
	local function shot(from: Vector3, at: Vector3, drift: Vector3, seconds: number, fov: number)
		cam.FieldOfView = fov
		cam.CFrame = CFrame.lookAt(from, at)
		camTo(TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = CFrame.lookAt(from + drift, at) })
	end
	local shots = {
		wide = function() shot(mid + right * 15 + Vector3.new(0, 2.5, 0), mid - Vector3.new(0, 0.6, 0), -right * 3, 7, 50) end,
		-- over the shoulder from well back and to the side, so a big hat never fills the frame
		farmer = function() shot(me - dir * 7 + right * 3.5 + Vector3.new(0, 1.5, 0), him, dir * 1.5, 6, 50) end,
		-- just beside his shoulder: from further back a fence or a passing sheep got in the way
		you = function() shot(him + dir * 3.5 - right * 4.5 + Vector3.new(0, 0.5, 0), me, -dir * 1, 6, 46) end,
		close = function() shot(him - dir * 8 + right * 2.5 + Vector3.new(0, 1.6, 0), him + Vector3.new(0, 1.2, 0), dir * 1.5, 6, 36) end,
	}
	local current = ""
	local function talk(view: string, who: string, text: string, hold: number)
		if skipped then return end
		if view ~= current then
			current = view
			shots[view]()
		end
		line(who, text, hold)
	end
	-- the wide shot fades in from black first, so the first line is seen as well as heard
	fade.BackgroundTransparency = 0
	Fx.CutsceneMusic("MusicStory", 1)
	current = "wide"
	shots.wide()
	fadeTo(0, 0.8)
	waitFor(0.6)
	talk("wide", "Farmer", "Oh no... my barn is empty!", 0.8)
	talk("farmer", "Farmer", "I have no wool left, and my sheep grew too fluffy to shear!", 1)
	talk("you", "You", "Don't worry! I'll shear them for you!", 0.9)
	talk("farmer", "Farmer", "Thank you! Sell the wool at the press for coins.", 0.8)
	talk("farmer", "Farmer", "Shear every field, and the treasure at the top is yours!", 1)
	if not skipped then
		-- the warning: the music drops out, the ground rumbles, and something huge baas far away
		Fx.CutsceneMusic(nil, 0.4)
		Fx.Sound("Rumble")
		task.delay(0.3, function() Fx.Sound("Baa", { pitch = 0.32, volume = 1 }) end)
		if Fx.Shake then Fx.CameraShake:Fire(0.35, 1.2) end
	end
	talk("close", "Farmer", "But be careful... a HUGE sheep guards the gold!", 1.2)
	talk("close", "Farmer", "Grow strong, then shear ALL of its wool to win the treasure!", 1.2)
	if not skipped then Fx.CutsceneMusic("MusicStory", 1.2) end
	talk("you", "You", "I'll be ready!", 0.7)
	-- out: the camera swings round behind you, and the run begins
	if not skipped then
		c.Dialog.Visible = false
		local look = me + dir * 12
		camTo(TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = CFrame.lookAt(me - dir * 10 + Vector3.new(0, 4, 0), look), FieldOfView = fovBack })
		waitFor(1.3)
	end
	fadeTo(1, 0.3)
	task.wait(0.3)
	showMe:Disconnect()
	stopFarmer()
	if farmer then farmer:Destroy() end
	cam.CFrame = camBack :: CFrame
	leave(true)
	fadeTo(0, 0.5)
	Fx.CutsceneMusic(nil, 2)
	Remotes.Get("IntroDone"):FireServer("done")
end

-- ---- the ending: the Vault opens
local function hingeOpen(vault: Model, seconds: number)
	local door = vault:FindFirstChild("Door") :: BasePart?
	local wheel = vault:FindFirstChild("Wheel") :: BasePart?
	if not door then return end
	local doorAt = door.CFrame
	local wheelAt = if wheel then wheel.CFrame else nil
	local wheelOff = if wheel then doorAt:ToObjectSpace(wheel.CFrame) else nil
	local hinge = doorAt * CFrame.new(door.Size.X / 2, 0, 0)
	local off = hinge:ToObjectSpace(doorAt)
	-- players crowd the door at the end: a swinging door that collides would shove whoever stands in its way down into the ground
	door.CanCollide = false
	if wheel then wheel.CanCollide = false end
	-- the wheel spins first, then the door swings
	local start = os.clock()
	while os.clock() - start < 1.1 do
		local k = (os.clock() - start) / 1.1
		if wheel and wheelAt then wheel.CFrame = wheelAt * CFrame.Angles(0, 0, k * k * math.pi * 3) end
		RunService.RenderStepped:Wait()
	end
	Fx.Sound("ChestOpen")
	start = os.clock()
	while os.clock() - start < seconds do
		local k = math.clamp((os.clock() - start) / seconds, 0, 1)
		local eased = 1 - (1 - k) ^ 3
		door.CFrame = hinge * CFrame.Angles(0, math.rad(112) * eased, 0) * off
		if wheel and wheelOff then wheel.CFrame = door.CFrame * wheelOff end
		RunService.RenderStepped:Wait()
	end
end

-- Gold light pours out of the open doorway and up into the sky
local function lightRays(door: BasePart?, at: Vector3, face: Vector3): Instance
	local part = Instance.new("Part")
	part.Name = "VaultRays"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.lookAt(at, at + face)
	part.Parent = workspace
	if door then
		-- where the door hung, a disc of pure light
		local glow = Instance.new("Part")
		glow.Name = "Glow"
		glow.Shape = Enum.PartType.Cylinder
		glow.Material = Enum.Material.Neon
		glow.Color = Color3.fromRGB(255, 226, 130)
		local d = math.max(door.Size.X, door.Size.Y, door.Size.Z) * 0.96
		glow.Size = Vector3.new(0.3, d, d)
		glow.CFrame = CFrame.lookAt(at, at + face) * CFrame.Angles(0, math.rad(90), 0) + face * 1.5
		glow.Anchored = true
		glow.CanCollide = false
		glow.CanQuery = false
		glow.CanTouch = false
		glow.Parent = part
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 130)
	light.Range = 40
	light.Brightness = 0.8
	light.Parent = part
	local a0 = Instance.new("Attachment")
	a0.Parent = part
	for i = 1, 7 do
		-- the rays fan out upward, away from the camera
		local q = math.rad((i - 4) * 16)
		local a1 = Instance.new("Attachment")
		a1.Position = CFrame.Angles(0, q, 0):VectorToWorldSpace(Vector3.new(0, 34 + (i % 3) * 12, -30))
		a1.Parent = part
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Width0, b.Width1 = 1.5, 9
		b.FaceCamera = true
		b.LightEmission = 0.6
		b.LightInfluence = 0
		b.Color = ColorSequence.new(Color3.fromRGB(255, 232, 160))
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
		b.Segments = 1
		b.Parent = part
	end
	return part
end
-- A real heap of treasure spilling out of the door, and gold bouncing out across the ground
local function riches(vault: Model, at: Vector3, face: Vector3): { Instance }
	local made: { Instance } = {}
	local gear = ReplicatedStorage.Assets:FindFirstChild("Gear")
	local src = gear and gear:FindFirstChild("TreasurePile") :: Model?
	if src then
		local pile = src:Clone()
		pile:PivotTo(CFrame.lookAt(at - Vector3.new(0, 7, 0) + face * 17, at - Vector3.new(0, 7, 0) + face * 40))
		for _, p in pile:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
			end
		end
		pile.Parent = workspace
		table.insert(made, pile)
	end
	local _ = vault
	for i = 1, 26 do
		task.delay(i * 0.14, function()
			if player.Parent == nil then return end
			local side = Vector3.new(-face.Z, 0, face.X)
			local spot = at + face * (8 + math.random() * 14) + side * ((math.random() - 0.5) * 30) + Vector3.new(0, 2, 0)
			Fx.Emit("Coin", spot, 8)
			Fx.Emit("Star", spot + Vector3.new(0, 4, 0), 4)
			if i % 3 == 0 then Fx.Emit("Confetti", at + face * 8 + Vector3.new((math.random() - 0.5) * 30, 18, (math.random() - 0.5) * 30), 26) end
			if i % 2 == 0 then Fx.Sound("Coin", { pitch = 0.9 + math.random() * 0.5 }) end
		end)
	end
	return made
end

-- Owner, Update 4: a burst of gold light out of the open door. A flash of gold that swells and fades, then gold stars pour out three times.
local function goldShine(at: Vector3, face: Vector3): Instance
	local ball = Instance.new("Part")
	ball.Name = "GoldFlash"
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.Neon
	ball.Color = Color3.fromRGB(255, 214, 90)
	ball.Size = Vector3.one * 3
	ball.Transparency = 0.15
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = false
	ball.Position = at + face * 2
	ball.Parent = workspace
	TweenService:Create(ball, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * 46, Transparency = 1 }):Play()
	for i = 0, 2 do
		task.delay(0.15 + i * 0.55, function()
			Fx.GoldBurst(at + face * 3, face + Vector3.new(0, 0.55, 0), 40)
			Fx.Sound("Coin", { pitch = 1.1 + i * 0.15 })
		end)
	end
	return ball
end

-- Fireworks over the Vault: rockets streak up from behind it and burst in the game's bright colours, one after another
local FIREWORK_COLOURS = { Color3.fromRGB(255, 0, 140), Color3.fromRGB(255, 234, 0), Color3.fromRGB(0, 238, 255), Color3.fromRGB(21, 255, 0), Color3.fromRGB(255, 106, 0), Color3.fromRGB(153, 0, 255) }
local function rocket(from: Vector3, to: Vector3, colour: Color3)
	local p = Instance.new("Part")
	p.Name = "Rocket"
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = colour
	p.Size = Vector3.one * 0.9
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Position = from
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.4, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.4, 0)
	a1.Parent = p
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.35
	trail.LightEmission = 1
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), colour)
	trail.Transparency = NumberSequence.new(0, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Parent = p
	p.Parent = workspace
	local up = TweenService:Create(p, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = to })
	up:Play()
	up.Completed:Once(function()
		Fx.Firework(to, colour)
		p.Transparency = 1
		task.delay(0.4, function() p:Destroy() end)
	end)
end

local function fireworks(at: Vector3, face: Vector3, side: Vector3)
	for i = 1, 12 do
		task.delay(0.4 + (i - 1) * 0.42 + math.random() * 0.15, function()
			if player.Parent == nil then return end
			-- inside the closing shot (the camera ends 76 studs out, looking 14 above the Vault's middle), clear of the title at the top
			local across = (math.random() * 2 - 1) * 42
			local from = at - face * 12 + side * across * 0.6 + Vector3.new(0, 4, 0)
			local to = at - face * 6 + side * across + Vector3.new(0, 24 + math.random() * 14, 0)
			rocket(from, to, FIREWORK_COLOURS[(i - 1) % #FIREWORK_COLOURS + 1])
		end)
	end
end

local function ending()
	if endingBusy then return end
	endingBusy = true
	local vault = vaultModel()
	local at = if vault then vault:GetPivot().Position else VAULT_DEFAULT
	stream(at)
	pcall(function() player:RequestStreamAroundAsync(at, 3) end)
	vault = vaultModel()
	if vault then at = vault:GetPivot().Position end
	enter(false)
	local cam = workspace.CurrentCamera
	fade.BackgroundTransparency = 0
	fadeTo(0, 0.5)
	-- the way the door looks: from the Vault's middle out through the door
	local door = vault and vault:FindFirstChild("Door") :: BasePart?
	local face = Vector3.new(0, 0, 1)
	if door then
		local out = door.Position - at
		if Vector3.new(out.X, 0, out.Z).Magnitude > 0.5 then face = Vector3.new(out.X, 0, out.Z).Unit end
		door:SetAttribute("At", door.Position)
	end
	local look = at + Vector3.new(0, 8, 0)
	-- Owner, Update 4: nothing may stand between the camera and the Vault, so every sheep steps out of sight for the ending
	FlockClient.Hidden = true
	-- a slow sweep: in from high and wide, round to the front, down to the door, and a gentle zoom at the very end
	local side = Vector3.new(-face.Z, 0, face.X)
	-- the Vault is big: the sweep ends 76 studs out, where it and the fireworks over it both fit the frame
	local high = at + Vector3.new(0, 14, 0)
	local path = {
		at + face * 140 + side * 80 + Vector3.new(0, 66, 0),
		at + face * 115 + side * 46 + Vector3.new(0, 44, 0),
		at + face * 92 + side * 16 + Vector3.new(0, 30, 0),
		at + face * 80 - side * 2 + Vector3.new(0, 24, 0),
		at + face * 76 - side * 6 + Vector3.new(0, 22, 0),
	}
	local looks = { at + Vector3.new(0, 26, 0), at + Vector3.new(0, 20, 0), high, high, high }
	cam.FieldOfView = 55
	cam.CFrame = CFrame.lookAt(path[1], looks[1])
	local SWEEP = 10.5
	task.spawn(fly, path, looks, SWEEP)
	camTo(TweenInfo.new(2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, false, SWEEP - 2.5), { FieldOfView = 47 })
	Kit.Set(c.TitleLabel, "THE GOLDEN VAULT IS OPEN!")
	c.TitleLabel.TextColor3 = Color3.fromRGB(255, 233, 77)
	waitFor(1.2)
	if vault then hingeOpen(vault, 1.5) end
	local doorAt = if door then door:GetAttribute("At") :: Vector3 else at + Vector3.new(0, 9, 0)
	local rays = lightRays(door, doorAt, face)
	local flash = goldShine(doorAt, face)
	local stuff = if vault then riches(vault, at + Vector3.new(0, 7, 0), face) else {}
	fireworks(at, face, side)
	Kit.Show(c.TitleLabel, true)
	Kit.Pop(c.TitleLabel, 1.4)
	Fx.Sound("Sting")
	if Fx.Shake then Fx.CameraShake:Fire(0.35, 0.5) end
	waitFor(SWEEP - 1.2 - 1.1 - 1.5 + 1.6)
	fadeTo(1, 0.4)
	task.wait(0.45)
	rays:Destroy()
	flash:Destroy()
	local _ = stuff
	FlockClient.Hidden = false
	leave(false)
	ViewmodelClient.Show(false)
	fadeTo(0, 0.4)
	endingBusy = false
end

-- The end screen waits for the cutscene to finish
function Cutscene.WaitEnding()
	local t = os.clock() + 14
	while (endingBusy or playing) and os.clock() < t do task.wait(0.1) end
end

function Cutscene.Init() end

function Cutscene.Start()
	c = Kit.Canvas("Cutscene")
	local gui = Instance.new("ScreenGui")
	gui.Name = "CutsceneFade"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 40
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	fade = Instance.new("Frame")
	fade.Name = "Fade"
	fade.BackgroundColor3 = Color3.new(0, 0, 0)
	fade.BackgroundTransparency = 1
	fade.BorderSizePixel = 0
	fade.Size = UDim2.fromScale(1, 1)
	fade.Parent = gui
	Kit.Gui("Cutscene").DisplayOrder = 20
	Kit.Press(c.SkipButton, function() skipped = true end)
	Remotes.Get("MegaEvent").OnClientEvent:Connect(function(stage)
		if stage == "vault" then ending() end
	end)
	task.spawn(function()
		while Store.Profile.tutorial == nil do task.wait(0.1) end
		if player:GetAttribute("Continued") == nil then player:GetAttributeChangedSignal("Continued"):Wait() end
		if player:GetAttribute("Continued") == true then return end
		if RunService:IsStudio() and workspace:GetAttribute("DevSkipIntro") == true then return end -- for testing other things in Studio
		if not player.Character then player.CharacterAdded:Wait() end
		task.wait(0.4)
		opening()
	end)
end

return Cutscene
