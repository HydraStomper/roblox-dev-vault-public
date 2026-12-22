--!strict
-- WorldClient: the living world. Press thump and wool stream, carried wool on the back, camera shake, per-zone sky and music,
-- ambient petals, leaves, snow and gold dust, the floating fluff icon on unsheared sheep, and the Mega Ram's ending.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local Fx = require(script.Parent.Fx)
local FlockClient = require(script.Parent.FlockClient)

local World = {}

local player = Players.LocalPlayer
local shakeUntil, shakeSize, shakeLen = 0, 0, 1
local zone = 0
local low = false
local ambient: { [string]: ParticleEmitter } = {}
local ambientPart: Part
local tags: { any } = {}

function World.SetLow(v: boolean)
	low = v
	for _, e in ambient do e.Enabled = false end
	zone = 0
end

local function pasturAt(pos: Vector3): number
	for p, def in Config.Pastures do
		local pf = workspace.Farm:FindFirstChild(def.folder)
		local z = pf and pf:FindFirstChild("SheepZone") :: BasePart?
		if z then
			local l = z.CFrame:PointToObjectSpace(pos)
			if math.abs(l.X) <= z.Size.X / 2 and math.abs(l.Z) <= z.Size.Z / 2 then return p end
		end
	end
	return 1
end

local SKY = {
	[8] = { clock = 17.6, top = Color3.fromRGB(255, 196, 128), ambient = Color3.fromRGB(150, 118, 118), outdoor = Color3.fromRGB(210, 170, 150) },
}
local DAY = { clock = 13.2, top = Color3.fromRGB(255, 244, 226), ambient = Color3.fromRGB(108, 112, 138), outdoor = Color3.fromRGB(150, 156, 178) }

local function enterZone(p: number)
	zone = p
	for name, e in ambient do
		e.Enabled = not low and ((name == "Petal" and p == 5) or (name == "Leaf" and p == 6) or (name == "Snow" and p == 7) or (name == "Dust" and p == 8))
	end
	local s = SKY[p] or DAY
	local info = TweenInfo.new(3)
	TweenService:Create(Lighting, info, { ClockTime = workspace:GetAttribute("AdminTime") or s.clock, ColorShift_Top = s.top, Ambient = s.ambient, OutdoorAmbient = s.outdoor }):Play()
	local mega = ReplicatedStorage.RunState:GetAttribute("Pasture") == 8 and p == 8
	Fx.Music(if mega then "MusicMega" elseif p >= 5 then "MusicHigh" else "MusicFarm")
end

local function follow()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local now = os.clock()
	if now < shakeUntil then
		local k = (shakeUntil - now) / shakeLen
		local n = now * 40
		cam.CFrame *= CFrame.new(math.noise(n, 0) * shakeSize * k, math.noise(0, n) * shakeSize * k, 0)
	end
	ambientPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 24, 0))
end

-- ---- wool on the back: a pile in the basket, a ball in hands
local function pileFor(plr: Player)
	local function update()
		local char = plr.Character
		if not char then return end
		local n, max = plr:GetAttribute("Carry") or 0, plr:GetAttribute("CarryMax") or 10
		local pile = char:FindFirstChild("BackPile") :: BasePart?
		if n == 0 then
			if pile then pile.Transparency = 1 end
			return
		end
		if not pile then
			local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not torso then return end
			local src = (ReplicatedStorage.Assets.Wool:FindFirstChild("BasketPile") :: Model):FindFirstChild("BasketPile") :: BasePart
			local made = src:Clone()
			made.Name = "BackPile"
			made.Anchored = false
			made.CanCollide = false
			made.CanQuery = false
			made.CanTouch = false
			made.Massless = true
			made:SetAttribute("Base", made.Size)
			made.CFrame = (torso :: BasePart).CFrame * CFrame.new(0, 1.6, 1.2)
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = torso :: BasePart, made
			w.Parent = made
			made.Parent = char
			pile = made
		end
		local k = math.clamp(n / max, 0, 1);
		(pile :: BasePart).Transparency = 0;
		(pile :: BasePart).Size = ((pile :: BasePart):GetAttribute("Base") :: Vector3) * (0.35 + 0.65 * k)
	end
	plr:GetAttributeChangedSignal("Carry"):Connect(update)
	plr.CharacterAdded:Connect(function() task.delay(1, update) end)
end

-- ---- the press
local function pressAt(p: number): (Model?, Vector3?)
	local pf = workspace.Farm:FindFirstChild(Config.Pastures[p].folder)
	local work = pf and pf:FindFirstChild("Working")
	local press = work and work:FindFirstChild("Press" .. p) :: Model?
	local at = ReplicatedStorage.RunState:GetAttribute("Press" .. p) :: Vector3?
	return press, at and at + Vector3.new(0, 8, 0)
end

local pressBusy = false

-- The press reacts to a sale: it shakes, squishes down and springs back, and fluff bursts out of it like steam.
local function pressReaction(press: Model, big: boolean)
	if pressBusy then return end
	pressBusy = true
	local base = press:GetPivot()
	local plate = press:FindFirstChild("Plate") :: BasePart?
	local parts = {}
	for _, d in press:GetChildren() do
		if d:IsA("MeshPart") and d ~= plate then table.insert(parts, { d, d.Size, d.CFrame }) end
	end
	-- squish
	for _, e in parts do
		local part, size, cf = e[1], e[2], e[3]
		local squashed = size * Vector3.new(1.07, 0.86, 1.07)
		local down = cf * CFrame.new(0, -(size.Y - squashed.Y) / 2, 0)
		TweenService:Create(part, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = squashed, CFrame = down }):Play()
	end
	task.wait(0.1)
	for _, e in parts do
		TweenService:Create(e[1], TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0), { Size = e[2], CFrame = e[3] }):Play()
	end
	-- shake
	local size = if big then 0.7 else 0.4
	local n = 8
	for i = 1, n do
		local k = 1 - i / n
		local off = CFrame.new((math.random() * 2 - 1) * size * k, 0, (math.random() * 2 - 1) * size * k) * CFrame.Angles(0, 0, (math.random() * 2 - 1) * 0.03 * k)
		if plate then plate.CFrame = (plate:GetAttribute("BaseCF") :: any or plate.CFrame) * off end
		task.wait(0.03)
	end
	if plate and plate:GetAttribute("BaseCF") then plate.CFrame = plate:GetAttribute("BaseCF") :: CFrame end
	press:PivotTo(base)
	pressBusy = false
end

local function sell(p: number, balls: number, amount: number, best: number)
	local press, at = pressAt(p)
	if at then require(script.Parent.WoolClient).Stream(at, balls) end
	task.wait(math.min(balls * 0.02, 1) * 0.6)
	local big = amount >= Config.BigSale * Config.Pastures[p].coins
	Fx.Sell(at, amount, best > 1, big)
	if press then
		local plate = press:FindFirstChild("Plate") :: BasePart?
		if plate then
			local base = plate:GetAttribute("BaseCF") or plate.CFrame
			plate:SetAttribute("BaseCF", base)
			plate.CFrame = (base :: CFrame) * CFrame.new(0, -2.2, 0)
			TweenService:Create(plate, TweenInfo.new(0.35, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = base }):Play()
		end
		task.spawn(pressReaction, press, big)
	end
end

-- ---- floating icons: fluff on unsheared sheep, a coloured tag on mutated ones
local function makeTag(): any
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(1.5, 1.5)
	g.LightInfluence = 0
	g.MaxDistance = 130
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromScale(1, 1)
	i.Image = IconMap.WoolBall or ""
	i.Parent = g
	local t = Instance.new("TextLabel")
	t.Name = "Tag"
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(-1.5, -0.8)
	t.Size = UDim2.fromScale(4, 0.8)
	t.TextScaled = true
	t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = g
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Parent = t
	g.Parent = player:WaitForChild("PlayerGui")
	return { gui = g, icon = i, tag = t }
end

local function refreshTags()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local list = {}
	for _, v in FlockClient.Views do
		if v.wool > 0 and (v.rig or v.lod) then
			v.td = (v.pos - cam.Focus.Position).Magnitude
			if v.td < 130 then table.insert(list, v) end
		end
	end
	table.sort(list, function(a, b)
		if (a.m > 1) ~= (b.m > 1) then return a.m > 1 end
		return a.td < b.td
	end)
	local maxTags = if low then 12 else 24
	for i = 1, maxTags do
		local t = tags[i]
		if not t then
			t = makeTag()
			tags[i] = t
		end
		local v = list[i]
		if v then
			t.gui.Adornee = if v.rig then v.rig.root elseif v.lod then v.lod[1] else nil
			t.gui.StudsOffsetWorldSpace = Vector3.new(0, Config.Sheep[v.t].scale * 4.4 + 1, 0)
			if v.m > 1 then
				local m = Config.Mutations[v.m]
				t.tag.Text = m.name
				t.tag.TextColor3 = m.colors[1]
				t.tag.Visible = true
			else
				t.tag.Visible = false
			end
		else
			t.gui.Adornee = nil
		end
	end
end

-- ---- the Mega Ram's finish
local function megaEvent(stage: string)
	if stage == "down" then
		Fx.Sound("Sting")
		if Fx.Shake then Fx.CameraShake:Fire(0.8, 1.2) end
		local v = FlockClient.Views[Config.MegaId]
		if v then
			FlockClient.Hop(Config.MegaId)
			for _ = 1, 10 do
				local at = v.pos + Vector3.new(math.random(-60, 60), 70, math.random(-60, 60))
				Fx.Emit("Fluff", at, 12)
				Fx.Emit("Confetti", at, 10)
				task.wait(0.25)
			end
		end
	end
end

function World.Init()
	local folder = Instance.new("Folder")
	folder.Name = "ClientWorld"
	folder.Parent = workspace
	ambientPart = Instance.new("Part")
	ambientPart.Name = "Ambient"
	ambientPart.Anchored = true
	ambientPart.CanCollide = false
	ambientPart.CanQuery = false
	ambientPart.CanTouch = false
	ambientPart.Transparency = 1
	ambientPart.Size = Vector3.new(120, 1, 120)
	ambientPart.Parent = folder
	local function em(name: string, tex: string, color: Color3, rate: number, speed: number, size: number)
		local e = Instance.new("ParticleEmitter")
		e.Name = name
		e.Texture = IconMap[tex] or ""
		e.Color = ColorSequence.new(color)
		e.Rate = rate
		e.Lifetime = NumberRange.new(5, 8)
		e.Speed = NumberRange.new(speed, speed * 1.4)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Size = NumberSequence.new(size)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-90, 90)
		e.SpreadAngle = Vector2.new(25, 25)
		e.LightInfluence = 0.4
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.9, 0.2), NumberSequenceKeypoint.new(1, 1) })
		e.Enabled = false
		e.Parent = ambientPart
		ambient[name] = e
	end
	em("Petal", "FxPetal", Color3.fromRGB(255, 170, 205), 14, 5, 0.7)
	em("Leaf", "FxPetal", Color3.fromRGB(255, 150, 60), 10, 6, 0.9)
	em("Snow", "FxFlake", Color3.new(1, 1, 1), 22, 6, 0.6)
	em("Dust", "FxDot", Color3.fromRGB(255, 225, 120), 16, 2, 0.3)
end

function World.Start()
	RunService.RenderStepped:Connect(follow)
	Fx.CameraShake:Connect(function(size, len)
		shakeSize, shakeLen = size, len
		shakeUntil = os.clock() + len
	end)
	Remotes.Get("SellFx").OnClientEvent:Connect(sell)
	Remotes.Get("MegaEvent").OnClientEvent:Connect(megaEvent)
	workspace:GetAttributeChangedSignal("AdminTime"):Connect(function()
		local t = workspace:GetAttribute("AdminTime")
		if t then Lighting.ClockTime = t :: number else zone = 0 end
	end)
	for _, p in Players:GetPlayers() do pileFor(p) end
	Players.PlayerAdded:Connect(pileFor)
	task.spawn(function()
		while true do
			task.wait(0.6)
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				local p = pasturAt(r.Position)
				if p ~= zone then enterZone(p) end
			end
			refreshTags()
		end
	end)
end

return World
