--!strict
-- FlockClient: draws the sheep. Far sheep are one light LOD pair whose wool shrinks as it comes off. The nearest few are full rigs with
-- real tufts, pooled per type. Movement is a lerp to the server's target. One loop drives everything, with BulkMoveTo for the LODs.
-- Sheep motion is code on the Motor6Ds (graze, walk, wobble, hop, shiver), so there are no animation assets to upload.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Signal = require(Shared:WaitForChild("Signal"))
local IconMap = require(Shared:WaitForChild("IconMap"))

local FlockClient = {}
FlockClient.TuftHidden = Signal.new()
FlockClient.Views = {} :: { [number]: any }
FlockClient.Low = false
FlockClient.Hidden = false -- the ending's camera wants a clear view: every sheep steps out of sight (owner, Update 4)
local Fx = require(script.Parent.Fx)

local player = Players.LocalPlayer
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Mutations: any
local holder: Folder

local types: { [number]: any } = {}   -- per type: template facts and pools
local active: { any } = {}            -- views with LODs placed
local rigged: { [number]: any } = {}  -- id -> rig
local FAR = CFrame.new(0, -2000, 0)
local STAND_FROM = 6 -- the first field whose sheep can be stood on
local rareGlow: (v: any, rig: any) -> () -- below, with the rest of Update 4's life
local sparkleOn: (v: any) -> () -- below, with Task A's moods and sparkle
local sparkleOff: (v: any) -> ()
local moodChanged: (v: any, mo: string) -> ()

local function typeInfo(t: number): any
	if types[t] then return types[t] end
	local tmpl = Assets.Sheep:FindFirstChild("Sheep_" .. Config.Sheep[t].id) :: Model
	local pivot = tmpl:GetPivot()
	local lod = tmpl:FindFirstChild("LOD") :: Folder
	local bald, wool = lod:FindFirstChild("LodBald") :: BasePart, lod:FindFirstChild("LodWool") :: BasePart
	local info = {
		tmpl = tmpl, pool = {}, lods = {}, bald = bald, wool = wool,
		baldOff = pivot:ToObjectSpace(bald.CFrame), woolOff = pivot:ToObjectSpace(wool.CFrame),
		extent = tmpl:GetExtentsSize(), color = tmpl:GetAttribute("WoolColor") or Color3.new(1, 1, 1),
	}
	types[t] = info
	return info
end

-- ---- LOD pair
local function takeLod(v: any)
	local info = typeInfo(v.t)
	local pair = table.remove(info.lods)
	if not pair then
		local b, w = info.bald:Clone(), info.wool:Clone()
		for _, p in { b, w } do
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
		end
		b.Parent, w.Parent = holder, holder
		pair = { b, w, w.Size }
	end
	local list = Mutations and v.m > 1 and Mutations.Colors[Config.Mutations[v.m].id]
	pair[2].Color = if list then list[1] else info.color
	v.lod = pair
	v.woolKey = -1
end

local function dropLod(v: any)
	local pair = v.lod
	if not pair then return end
	pair[1].CFrame, pair[2].CFrame = FAR, FAR
	table.insert(typeInfo(v.t).lods, pair)
	v.lod = nil
end

-- ---- rigs
local function buildRig(t: number): any
	local info = typeInfo(t)
	local m = info.tmpl:Clone() :: Model
	local lod = m:FindFirstChild("LOD")
	if lod then lod:Destroy() end
	local root = m:FindFirstChild("Root") :: BasePart
	local tufts = (m:FindFirstChild("Tufts") :: Folder):GetChildren()
	table.sort(tufts, function(a, b) return a.Name < b.Name end)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d ~= root then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = false
			d.Massless = true
		end
	end
	for _, tuft in tufts do
		local w = Instance.new("WeldConstraint")
		w.Part0 = m:FindFirstChild((tuft:GetAttribute("Attach") or "Body") :: string) :: BasePart
		w.Part1 = tuft :: BasePart
		w.Parent = tuft
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d ~= root then d.Anchored = false end
	end
	root.Anchored = true
	local motors: { [string]: Motor6D } = {}
	for _, d in m:GetDescendants() do
		if d:IsA("Motor6D") and d.Part1 then motors[d.Part1.Name] = d end
	end
	m.Parent = holder
	return { model = m, root = root, tufts = tufts, motors = motors, t = t, phase = math.random() * 6 }
end

-- A rig starts as the server last said: full wool shows at once, bald stays bald, and a part-shorn sheep waits a moment for its exact tufts.
local function takeRig(v: any)
	local info = typeInfo(v.t)
	local rig = table.remove(info.pool) or buildRig(v.t)
	local whole = v.wool >= v.max
	for _, tuft in rig.tufts do tuft.Transparency = if whole then 0 else 1 end
	rig.live = table.create(#rig.tufts, whole)
	if Mutations then Mutations.Apply(rig.model, if v.m > 1 then Config.Mutations[v.m].id else nil) end
	rig.height = info.extent.Y + 1.5
	rareGlow(v, rig)
	-- Owner, Update 5: the sheep of Field 6 and later can be stood on, like the Mega Ram. Owner, 2026-11-08: the old full-height block made invisible
	-- walls (walking near or under a big sheep, the tractor). Now it is only a thin floor on the sheep's back, and it is solid only while your feet are
	-- above it (step, below), so you land on it from the lift but walk and drive freely under and beside it. Each screen does this for its own player.
	if not rig.solid then
		local s = Instance.new("Part")
		s.Name = "StandOn"
		s.Anchored = true
		s.CanQuery = false
		s.CanTouch = false
		s.CastShadow = false
		s.Transparency = 1
		s.Size = Vector3.new(info.extent.X * 0.7, 1.2, info.extent.Z * 0.7)
		s.Parent = holder
		rig.solid = s
	end
	(rig.solid :: Part).CanCollide = false
	rig.standable = v.p >= STAND_FROM and v.id ~= Config.MegaId -- the Mega Ram has its own climbing body (MegaServer)
	rig.top = info.extent.Y * 0.85
	rigged[v.id] = rig
	v.rig = rig
	dropLod(v)
	if not whole then Remotes.Get("RequestTufts"):FireServer(v.id) end
	sparkleOn(v)
	-- a sheep drawn up close in the middle of a warning or a daze shows it straight away
	if v.mo == "dizzy" or v.mo == "aim" or v.mo == "rear" then moodChanged(v, v.mo) end
	return rig
end

local function dropRig(v: any)
	local rig = v.rig
	if not rig then return end
	rig.root.CFrame = FAR
	if rig.solid then rig.solid.CFrame = FAR end
	-- a resting rig keeps no glow: a screen only draws so many highlights
	local glow = rig.model:FindFirstChild("RareGlow")
	if glow then glow:Destroy() end
	local sparkle = rig.root:FindFirstChild("RareSparkle")
	if sparkle then sparkle:Destroy() end
	sparkleOff(v)
	if rig.dizzy then rig.dizzy.Enabled = false end
	for _, z in rig.zs or {} do z.Enabled = false end
	table.insert(typeInfo(v.t).pool, rig)
	rigged[v.id] = nil
	v.rig = nil
end

function FlockClient.HideTuft(id: number, i: number)
	local rig = rigged[id]
	if not rig or not rig.live[i] then return end
	rig.live[i] = false
	local v = FlockClient.Views[id]
	if v and v.spark and v.spark.i == i then sparkleOff(v) end
	-- the tuft shrinks away quickly instead of blinking out
	local t = rig.tufts[i] :: BasePart
	local base = (t:GetAttribute("BaseSize") or t.Size) :: Vector3
	t:SetAttribute("BaseSize", base)
	TweenService:Create(t, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = base * 0.12 }):Play()
	task.delay(0.13, function()
		t.Size = base
		if not rig.live[i] then t.Transparency = 1 end
	end)
end

function FlockClient.Rig(id: number): any
	return rigged[id]
end

-- World position of one tuft, or nil
function FlockClient.TuftPos(id: number, i: number): Vector3?
	local rig = rigged[id]
	return rig and (rig.tufts[i] :: BasePart).Position
end

local CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function applyMask(id: number, mask: string?)
	local rig = rigged[id]
	if not rig then return end
	for i, tuft in rig.tufts do
		local off = false
		if mask then
			local c = string.sub(mask, math.floor((i - 1) / 6) + 1, math.floor((i - 1) / 6) + 1)
			local v = (string.find(CHARS, c, 1, true) or 1) - 1
			off = bit32.btest(v, 2 ^ ((i - 1) % 6))
		end
		rig.live[i] = not off;
		(tuft :: BasePart).Transparency = if off then 1 else 0
	end
	local v = FlockClient.Views[id]
	if v and not v.spark then sparkleOn(v) end
end

-- The wool grew back: a sheep on screen gets all its tufts again.
function FlockClient.Regrown(id: number)
	applyMask(id, nil)
end

-- ---- views
local function heading(v: any, x: number, y: number, z: number, speed: number)
	local now = os.clock()
	local p = v.pos
	v.from = p
	v.to = Vector3.new(x, y, z)
	v.t0 = now
	v.t1 = now + (v.to - p).Magnitude / math.max(speed, 0.1)
	if (v.to - p).Magnitude > 0.5 then v.yawTo = math.atan2(-(v.to.X - p.X), -(v.to.Z - p.Z)) end
end

local function addView(cfg: Instance)
	local id = tonumber(cfg.Name) :: number
	local p = Vector3.new(cfg:GetAttribute("X"), cfg:GetAttribute("Y"), cfg:GetAttribute("Z"))
	local v = {
		id = id, cfg = cfg, p = cfg:GetAttribute("P"), t = cfg:GetAttribute("T"), m = cfg:GetAttribute("M"),
		pos = p, from = p, to = p, t0 = 0, t1 = 0, yaw = math.random() * 6.28, yawTo = 0, wool = cfg:GetAttribute("W"),
		max = Config.Sheep[cfg:GetAttribute("T") :: number].tufts, wob = 0, hop = 0, fc = 0, walking = false,
		mo = cfg:GetAttribute("Mo") or "", moAt = 0, g = cfg:GetAttribute("G") or 0, bumped = false,
	}
	v.yawTo = v.yaw
	FlockClient.Views[id] = v
	cfg.AttributeChanged:Connect(function(a)
		if a == "Z" or a == "V" then
			heading(v, cfg:GetAttribute("X") :: number, cfg:GetAttribute("Y") :: number, cfg:GetAttribute("Z") :: number, cfg:GetAttribute("V") :: number)
		elseif a == "W" then
			local was = v.wool
			v.wool = cfg:GetAttribute("W")
			if v.wool > was then FlockClient.Regrown(v.id) end
		elseif a == "M" then
			v.m = cfg:GetAttribute("M")
			if v.rig and Mutations then Mutations.Apply(v.rig.model, if v.m > 1 then Config.Mutations[v.m].id else nil) end
			if v.rig then rareGlow(v, v.rig) end
		elseif a == "Fc" then
			v.fc = cfg:GetAttribute("Fc")
		elseif a == "Mo" then
			moodChanged(v, (cfg:GetAttribute("Mo") or "") :: string)
		elseif a == "G" then
			v.g = cfg:GetAttribute("G") or 0
			sparkleOn(v)
		elseif a == "H" then
			v.yawTo = cfg:GetAttribute("H")
		end
	end)
end

function FlockClient.Wobble(id: number, amount: number)
	local v = FlockClient.Views[id]
	if v then v.wob = math.max(v.wob, amount) end
end

function FlockClient.Hop(id: number)
	local v = FlockClient.Views[id]
	if v then
		v.hop = os.clock()
		v.hopSmall = false
	end
end

-- ---- which sheep get what, four times a second
local function select()
	local cam = workspace.CurrentCamera
	local focus = cam and cam.Focus.Position or Vector3.zero
	local state = ReplicatedStorage:FindFirstChild("RunState")
	if not state then return end
	local list = {}
	local maxRig = if FlockClient.Low or UserInputService.TouchEnabled then Config.View.rigMaxLow else Config.View.rigMax
	for _, v in FlockClient.Views do
		local open = state:GetAttribute("Open" .. v.p)
		local d = (v.pos - focus).Magnitude
		if open and d < Config.View.lodRange then
			v.d = d
			table.insert(list, v)
			if not v.lod and not v.rig then takeLod(v) end
		elseif v.lod or v.rig then
			dropLod(v)
			dropRig(v)
		end
	end
	active = list
	table.sort(list, function(a, b) return a.d < b.d end)
	local n = 0
	for _, v in list do
		local reach = Config.View.rigRange + (if v.id == Config.MegaId then 110 else 0)
		if v.d < reach and n < maxRig then
			n += 1
			if not v.rig then takeRig(v) end
		elseif v.rig then
			dropRig(v)
			takeLod(v)
		end
	end
end

-- ---- motion
local parts: { BasePart } = {}
local cframes: { CFrame } = {}

local function faceTarget(v: any)
	if v.fc == 0 then return end
	local plr = Players:GetPlayerByUserId(v.fc)
	local r = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r then
		local to = r.Position - v.pos
		if to.Magnitude > 0.5 then v.yawTo = math.atan2(-to.X, -to.Z) end
	end
end

local function angleLerp(a: number, b: number, k: number): number
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + d * k
end

local function animate(v: any, rig: any, now: number)
	local m = rig.motors
	local s = Config.Sheep[v.t].scale
	local mo = v.mo
	-- Task A moods: running and charging legs go fast, a ram scrapes a front foot and lowers its head, a dizzy sheep sways, a sleepy one droops
	local fast = if mo == "run" or mo == "charge" or mo == "wake" then 2.4 else 1
	local t = now * 7 * fast / math.max(s ^ 0.5, 1) + rig.phase
	local swing = if v.walking then math.sin(t) * 0.55 else 0
	for name, sign in { LegFL = 1, LegBR = 1, LegFR = -1, LegBL = -1 } do
		local j = m[name]
		if j then
			local a = swing * sign
			if mo == "aim" and name == "LegFR" then a = math.sin(now * 14) * 0.6 end
			j.Transform = CFrame.Angles(a, 0, 0)
		end
	end
	local neck = m.Head
	if neck then
		local graze = if not v.walking and v.fc == 0 and v.wool > 0 and mo == "" then 0.5 * math.max(0, math.sin(now * 0.5 + rig.phase)) else 0
		local down = if mo == "aim" or mo == "charge" then 0.55 elseif mo == "sleep" then 0.45 else 0
		local roll = if mo == "dizzy" then math.sin(now * 5) * 0.3 else 0
		neck.Transform = CFrame.Angles(-graze - down, 0, roll)
	end
	local tail = m.Tail
	if tail then tail.Transform = CFrame.Angles(0, math.sin(now * (if mo == "sleep" then 0.8 else 3) + rig.phase) * 0.3, 0) end
	local body = m.Body
	if body then
		local wob = v.wob
		local shiver = if v.wool == 0 then math.sin(now * 40) * 0.02 else 0
		local shake = if mo == "aim" then math.sin(now * 45) * 0.035 else 0
		local sway = if mo == "dizzy" then math.sin(now * 5) * 0.14 else 0
		local breathe = if mo == "sleep" then math.sin(now * 1.6) * 0.05 * s else 0
		body.Transform = CFrame.new(0, breathe, 0) * CFrame.Angles(math.sin(now * 30) * wob * 0.1, shake, math.sin(now * 26) * wob * 0.12 + shiver + sway)
	end
	-- now and then one ear flicks quickly (Update 4)
	local flick = 0
	local f = now - (rig.flickAt or 0)
	if f < 0.28 then flick = math.sin(f / 0.28 * math.pi) * 0.7 end
	local ear = if mo == "sleep" then 0.5 else math.sin(now * 2 + rig.phase) * 0.12 + v.wob * 0.4
	if m.EarL then m.EarL.Transform = CFrame.Angles(0, 0, ear + (if rig.flickSide == 1 then flick else 0)) end
	if m.EarR then m.EarR.Transform = CFrame.Angles(0, 0, -ear - (if rig.flickSide == 2 then flick else 0)) end
end

-- ---- Update 4 (owner): sheep feel alive. Walking feet kick up dust, a grazing sheep gives a little hop or flicks an ear now and then, a "Baa!"
-- pops over one from time to time, and rare-wool sheep glow and sparkle so they stand out. Only the few nearest sheep (full rigs) do this.
local BUBBLE_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local function baaBubble(v: any, rig: any, text: string?, colour: Color3?)
	local g = rig.bubble :: BillboardGui?
	if not g then
		local made = Instance.new("BillboardGui")
		made.Name = "Baa"
		made.Size = UDim2.fromScale(5, 2)
		made.LightInfluence = 0
		made.MaxDistance = 70
		made.AlwaysOnTop = false
		local l = Instance.new("TextLabel")
		l.Name = "Label"
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.FontFace = BUBBLE_FONT
		l.TextScaled = true
		l.TextColor3 = Color3.new(1, 1, 1)
		l.Text = "Baa!"
		local s = Instance.new("UIStroke")
		s.Thickness = 2.5
		s.Parent = l
		local sc = Instance.new("UIScale")
		sc.Parent = l
		l.Parent = made
		made.Adornee = rig.root
		made.Parent = rig.model
		rig.bubble = made
		g = made
	end
	local bubble = g :: BillboardGui
	local s = Config.Sheep[v.t].scale
	bubble.StudsOffset = Vector3.new(0, rig.height or (s * 4 + 2), 0)
	-- a mood's word (!, Bonk!, Dizzy!) is twice the size of a plain Baa, so a kid reads it from across the field
	local big = text ~= nil and text ~= "Baa!"
	bubble.Size = if big then UDim2.fromScale(6 + s * 1.6, 2.4 + s * 0.7) else UDim2.fromScale(3 + s, 1.2 + s * 0.4)
	bubble.MaxDistance = if big then 140 else 70
	bubble.Enabled = true
	local label = bubble:FindFirstChild("Label") :: TextLabel
	label.Text = text or "Baa!"
	label.TextColor3 = colour or Color3.new(1, 1, 1)
	local sc = label:FindFirstChildOfClass("UIScale") :: UIScale
	sc.Scale = 0.3
	label.TextTransparency = 0
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	local stamp = os.clock()
	bubble:SetAttribute("Stamp", stamp)
	task.delay(1.3, function()
		if bubble:GetAttribute("Stamp") ~= stamp then return end
		TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		task.delay(0.3, function()
			if bubble:GetAttribute("Stamp") == stamp then bubble.Enabled = false end
		end)
	end)
end

-- Task A moods: one "z" floats up from a sleeping sheep's head, grows and fades. Three take turns per sheep, so nothing new is made after the first.
local Z_BLUE = Color3.fromRGB(190, 215, 255)
local function floatZ(v: any, rig: any)
	rig.zs = rig.zs or {}
	rig.zi = (rig.zi or 0) % 3 + 1
	local g = rig.zs[rig.zi] :: BillboardGui?
	if not g then
		local made = Instance.new("BillboardGui")
		made.Name = "Zzz"
		made.LightInfluence = 0
		made.MaxDistance = 140
		local l = Instance.new("TextLabel")
		l.Name = "Label"
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.FontFace = BUBBLE_FONT
		l.TextScaled = true
		l.TextColor3 = Z_BLUE
		l.Text = "z"
		local st = Instance.new("UIStroke")
		st.Thickness = 2.5
		st.Color = Color3.fromRGB(30, 40, 90)
		st.Parent = l
		l.Parent = made
		made.Parent = rig.model
		rig.zs[rig.zi] = made
		g = made
	end
	local z = g :: BillboardGui
	local s = math.max(Config.Sheep[v.t].scale, 0.8)
	local head = rig.motors.Head and rig.motors.Head.Part1 :: BasePart?
	z.Adornee = head or rig.root
	z.Enabled = true
	local label = z:FindFirstChild("Label") :: TextLabel
	label.Text = if rig.zi == 2 then "Z" else "z"
	label.TextTransparency = 0;
	(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 0
	local side = (rig.zi - 2) * 0.5 * s
	z.StudsOffset = Vector3.new(side, s * 0.8, 0)
	z.Size = UDim2.fromScale(1.2 * s, 1.2 * s)
	local info = TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	TweenService:Create(z, info, { StudsOffset = Vector3.new(side + 0.6 * s, s * 3.2, 0), Size = UDim2.fromScale(2.2 * s, 2.2 * s) }):Play()
	TweenService:Create(label, TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	TweenService:Create(label:FindFirstChildOfClass("UIStroke") :: UIStroke, TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
end

-- rare wool: Golden and everything rarer
local function isRare(m: number): boolean
	local def = Config.Mutations[m]
	return def ~= nil and m > 1 and def.chance <= 0.05
end

rareGlow = function(v: any, rig: any)
	local on = isRare(v.m)
	local h = rig.model:FindFirstChild("RareGlow") :: Highlight?
	local att = rig.root:FindFirstChild("RareSparkle") :: Attachment?
	if not on then
		if h then h:Destroy() end
		if att then att:Destroy() end
		return
	end
	local colour = Config.Mutations[v.m].colors[1]
	if not h then
		local made = Instance.new("Highlight")
		made.Name = "RareGlow"
		made.DepthMode = Enum.HighlightDepthMode.Occluded
		made.FillTransparency = 0.72
		made.OutlineTransparency = 0
		made.Adornee = rig.model
		made.Parent = rig.model
		h = made
	end
	(h :: Highlight).FillColor = colour;
	(h :: Highlight).OutlineColor = colour:Lerp(Color3.new(1, 1, 1), 0.6)
	if not att then
		-- the rig is pooled per sheep type, so its size is fixed: the sparkles float round its middle
		local s = Config.Sheep[v.t].scale
		local a = Instance.new("Attachment")
		a.Name = "RareSparkle"
		a.Position = Vector3.new(0, s * 2.2, 0)
		a.Parent = rig.root
		local e = Instance.new("ParticleEmitter")
		e.Texture = IconMap.FxStar or ""
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Rate = 9
		e.Lifetime = NumberRange.new(0.8, 1.3)
		e.Speed = NumberRange.new(1, 2.5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Shape = Enum.ParticleEmitterShape.Sphere
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 1.1 * math.max(s, 1)), NumberSequenceKeypoint.new(1, 0) })
		e.Acceleration = Vector3.new(0, 2, 0)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.Parent = a
		att = a
	end
	local e = (att :: Attachment):FindFirstChildOfClass("ParticleEmitter") :: ParticleEmitter
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), colour)
end

local function life(v: any, rig: any, now: number)
	if FlockClient.Hidden then return end
	if v.walking then
		local hurry = v.mo == "run" or v.mo == "charge" or v.mo == "wake"
		if now - (rig.dustAt or 0) > (if hurry then 0.1 else 0.32) then
			rig.dustAt = now
			local s = Config.Sheep[v.t].scale
			Fx.Dust(v.pos + Vector3.new(0, 0.3, 0), if s >= 2 or hurry then 3 else 2)
		end
		return
	end
	if v.mo ~= "" then
		-- a sleeping sheep breathes out little Z's that float up, all the time, so it reads as asleep from far away
		if v.mo == "sleep" and now >= (rig.nextZzz or 0) then
			rig.nextZzz = now + 0.75
			floatZ(v, rig)
		end
		return
	end
	if v.wool <= 0 or v.fc ~= 0 then return end
	if now >= (rig.nextIdle or 0) then
		rig.nextIdle = now + 3 + math.random() * 6
		local roll = math.random()
		if roll < 0.35 then
			v.hop = now
			v.hopSmall = true
		elseif roll < 0.8 then
			rig.flickAt = now
			rig.flickSide = math.random(1, 2)
		end
	end
	if now >= (rig.nextBaa or 0) then
		if rig.nextBaa then baaBubble(v, rig) end
		rig.nextBaa = now + 9 + math.random() * 14
	end
end

-- ---- Task A (owner, 2026-11-08). Phase 1: a sheep's mood shows on it. Phase 2: the sparkling tuft.
local RED = Color3.fromRGB(255, 80, 60)
local ORANGE = Color3.fromRGB(255, 170, 40)

local YELLOW = Color3.fromRGB(255, 230, 70)
local GREEN = Color3.fromRGB(120, 255, 120)

-- the first time a kid meets each kind of sheep, one short line says what to do. Once per run.
local tipped: { [string]: boolean } = {}
local TIPS = {
	run = "Shy sheep run away! Chase it, it soon gets tired.",
	aim = "A ram is charging! Step to the side!",
	sleep = "Shh! A sleepy sheep. Don't jump near it!",
	dizzy = "It's dizzy! Shear it now, it's extra easy!",
	sparkle = "Snip the shiny gold spot for a big poof of wool!", -- Task C: nothing explained the sparkle before
}
local function tip(key: string)
	if tipped[key] or not TIPS[key] then return end
	tipped[key] = true
	local Notify = require(ReplicatedStorage.Shared.UI.Notify) :: any
	Notify.Show(TIPS[key], "info")
end

local function mine(v: any): boolean
	return v.fc == player.UserId or v.target == player.UserId
end

local function near(v: any, range: number): boolean
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r ~= nil and (r.Position - v.pos).Magnitude < range
end

-- a red stripe on the grass shows where a ram is about to run, from the moment it lowers its head until it stops
local function laneOn(v: any)
	if not v.lane then
		local p = Instance.new("Part")
		p.Name = "RamLane"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 60, 50)
		p.Transparency = 0.55
		p.Parent = holder
		v.lane = p
	end
end

local function laneOff(v: any)
	local p = v.lane :: Part?
	if not p then return end
	v.lane = nil
	TweenService:Create(p, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	task.delay(0.45, function() p:Destroy() end)
end

-- each frame while a ram aims or charges: the stripe runs from its feet to just past where its target stands
local function laneStep(v: any, now: number)
	local p = v.lane :: Part?
	if not p then return end
	local e = typeInfo(v.t).extent
	local from, to = v.pos, v.lane_to
	if v.mo == "aim" then
		local plr = Players:GetPlayerByUserId(v.fc)
		local r = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			local d = Vector3.new(r.Position.X - from.X, 0, r.Position.Z - from.Z)
			if d.Magnitude > 1 then to = from + d.Unit * (d.Magnitude + Config.Mood.ramPast) end
		end
		v.lane_to = to
		p.Transparency = 0.35 + 0.25 * math.sin(now * 14) -- it flashes while the ram gets ready
	end
	if not to then return end
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	if flat.Magnitude < 1 then return end
	local mid = Vector3.new(from.X, from.Y + 0.25, from.Z) + flat / 2
	p.Size = Vector3.new(math.max(e.X, e.Z) * 0.55, 0.2, flat.Magnitude)
	p.CFrame = CFrame.lookAt(mid, mid + flat)
end

moodChanged = function(v: any, mo: string)
	local was = v.mo
	local hit = v.bumped == true -- read before it is cleared: a ram that hit you is not a dodge
	v.mo = mo
	v.moAt = os.clock()
	if mo ~= "charge" then v.bumped = false end
	if mo == "aim" then v.target = v.fc end
	local rig = v.rig
	-- the stripe belongs to the aim and the charge
	if mo == "aim" then laneOn(v) elseif mo ~= "charge" then laneOff(v) end
	if not rig then return end
	if mo == "run" or mo == "wake" then
		-- startled: a big hop and a loud baa before it runs
		FlockClient.Hop(v.id)
		baaBubble(v, rig, "!", Color3.new(1, 1, 1))
		Fx.Baa(v, v.pos)
		if mo == "run" and near(v, 40) then tip("run") end
	elseif mo == "aim" then
		baaBubble(v, rig, "!", RED)
		Fx.Sound("Warn", { pitch = math.clamp(1.2 / Config.Sheep[v.t].scale ^ 0.3, 0.5, 1.2) }) -- a snort: it is about to charge
		if mine(v) then tip("aim") end
	elseif mo == "rear" then
		baaBubble(v, rig, "!", RED) -- the Mega Ram's warning (BossClient does the rest)
	elseif mo == "charge" then
		if near(v, 70) then Fx.Sound("Charge", { pitch = if v.id == Config.MegaId then 0.6 else 1 }) end
		if near(v, 45) and Fx.Shake then Fx.CameraShake:Fire(0.25, 0.4) end
	elseif mo == "tired" then
		baaBubble(v, rig, "Phew!", Color3.new(1, 1, 1))
		Fx.Emit("Puff", v.pos + Vector3.new(0, typeInfo(v.t).extent.Y * 0.8, 0), 6)
	elseif mo == "dizzy" then
		-- a ram that missed you crashes into a daze: you dodged it
		if was == "charge" and v.target == player.UserId and not hit then
			baaBubble(v, rig, "Nice dodge!", GREEN)
			Fx.Sound("Chime", { pitch = 1.3 })
			task.delay(1.1, function()
				if v.mo == "dizzy" and v.rig then baaBubble(v, v.rig, "Dizzy!", YELLOW) end
			end)
		else
			baaBubble(v, rig, "Dizzy!", YELLOW)
		end
		Fx.Emit("Star", v.pos + Vector3.new(0, typeInfo(v.t).extent.Y, 0), 12)
		if v.id ~= Config.MegaId then
			Fx.Sound("Bonk", { pitch = 0.8 })
			if near(v, 50) then tip("dizzy") end
		end
	elseif mo == "ko" then
		-- the Mega Ram knocked out (MegaServer): it slumps with stars round its head
		baaBubble(v, rig, "Knocked out!", YELLOW)
		Fx.Emit("Star", v.pos + Vector3.new(0, typeInfo(v.t).extent.Y, 0), 24)
	elseif mo == "sleep" then
		rig.nextZzz = os.clock() + 0.3
		if was == "" and v.wokeAt and os.clock() - v.wokeAt < 20 then baaBubble(v, rig, "Yawn...", Z_BLUE) end
	end
	if was == "wake" then v.wokeAt = os.clock() end
	-- dizzy: little stars round its head
	local head = rig.motors.Head and rig.motors.Head.Part1 :: BasePart?
	if (mo == "dizzy" or mo == "ko") and head then
		if not rig.dizzy then
			local s = Config.Sheep[v.t].scale
			local a = Instance.new("Attachment")
			a.Name = "Dizzy"
			a.Position = Vector3.new(0, head.Size.Y * 0.7, 0)
			a.Parent = head
			local e = Instance.new("ParticleEmitter")
			e.Texture = IconMap.FxStar or ""
			e.Color = ColorSequence.new(Color3.fromRGB(255, 240, 120))
			e.LightEmission = 0.8
			e.LightInfluence = 0
			e.Rate = 16
			e.Lifetime = NumberRange.new(0.6, 0.9)
			e.Speed = NumberRange.new(0.5, 1)
			e.SpreadAngle = Vector2.new(180, 20)
			e.Shape = Enum.ParticleEmitterShape.Cylinder
			e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 1.2 * math.max(s ^ 0.5, 1)), NumberSequenceKeypoint.new(1, 0) })
			e.RotSpeed = NumberRange.new(-200, 200)
			e.Parent = a
			rig.dizzy = e
		end
		rig.dizzy.Enabled = true
	elseif rig.dizzy and (was == "dizzy" or was == "ko") then
		rig.dizzy.Enabled = false
	end
end

sparkleOff = function(v: any)
	local s = v.spark
	if s then
		s.hl:Destroy()
		s.att:Destroy()
		v.spark = nil
	end
end

sparkleOn = function(v: any)
	sparkleOff(v)
	local rig = v.rig
	if not Config.Test.Sparkle or not rig or v.g <= 0 or not rig.live[v.g] then return end
	local tuft = rig.tufts[v.g] :: BasePart
	local hl = Instance.new("Highlight")
	hl.Name = "SparkleGlow"
	hl.FillColor = Color3.fromRGB(255, 214, 60)
	hl.FillTransparency = 0.1
	hl.OutlineColor = Color3.fromRGB(255, 255, 210)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = tuft
	hl.Parent = holder
	local att = Instance.new("Attachment")
	att.Name = "SparkleStars"
	att.Parent = tuft
	local s = Config.Sheep[v.t].scale
	local e = Instance.new("ParticleEmitter")
	e.Texture = IconMap.FxStar or ""
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 220, 80))
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = 14
	e.Lifetime = NumberRange.new(0.35, 0.6)
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.8 * math.max(s ^ 0.5, 1)), NumberSequenceKeypoint.new(1, 0) })
	e.RotSpeed = NumberRange.new(-300, 300)
	e.Parent = att
	v.spark = { hl = hl, att = att, i = v.g }
	if near(v, 30) then tip("sparkle") end
end

-- a charging ram that reaches you pushes you away. Each screen checks its own player, so the push lands where the ram is drawn.
-- The hit counts toward a knockout (KnockoutClient tells the server).
local function bump(v: any, root: BasePart)
	v.bumped = true
	local hum = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if hum and hum.Sit then return end
	Fx.Hit:Fire(v.id) -- KnockoutClient plays the hit sound
	local side = Vector3.new(root.Position.X - v.pos.X, 0, root.Position.Z - v.pos.Z)
	local travel = Vector3.new(v.to.X - v.from.X, 0, v.to.Z - v.from.Z)
	local dir = (if travel.Magnitude > 0.1 then travel.Unit * 0.6 else Vector3.zero) + (if side.Magnitude > 0.1 then side.Unit * 0.4 else Vector3.zero)
	dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, 1)
	if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	local push = Config.Mood.bump
	task.defer(function()
		root.AssemblyLinearVelocity = dir * push + Vector3.new(0, push * 0.55, 0)
	end)
	Fx.Emit("Star", root.Position + Vector3.new(0, 3, 0), 14)
	Fx.Emit("Dust", root.Position - Vector3.new(0, 2.5, 0), 10)
	if Fx.Shake then Fx.CameraShake:Fire(0.6, 0.35) end
	if v.rig then baaBubble(v, v.rig, "Bonk!", ORANGE) end
end

local function step(dt: number)
	local now = os.clock()
	table.clear(parts)
	table.clear(cframes)
	local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, v in active do
		local moving = now < v.t1
		if moving then
			local k = (now - v.t0) / math.max(v.t1 - v.t0, 0.001)
			v.pos = v.from:Lerp(v.to, k)
		elseif v.pos ~= v.to then
			v.pos = v.to
		end
		v.walking = moving and (v.to - v.from).Magnitude > 1
		faceTarget(v)
		v.yaw = angleLerp(v.yaw, v.yawTo, math.min(dt * 6, 1))
		v.wob = math.max(v.wob - dt * 3, 0)
		local hop = 0
		if v.hop > 0 then
			local h = now - v.hop
			local big = if v.hopSmall then 0.3 else 1 -- an idle hop is a little one
			if h < 0.7 then hop = math.abs(math.sin(h * 9)) * (1 - h / 0.7) * 2.5 * big * math.max(Config.Sheep[v.t].scale ^ 0.5, 1) else v.hop = 0 end
		end
		-- a sleeping sheep lies low in the grass
		local sink = if v.mo == "sleep" or v.mo == "ko" then typeInfo(v.t).extent.Y * 0.16 else 0
		local cf = CFrame.new(v.pos.X, v.pos.Y + hop - sink, v.pos.Z) * CFrame.Angles(0, v.yaw, 0)
		-- the Mega Ram rears up on its back legs before it stomps, then slams down (Phase 4)
		if v.id == Config.MegaId and (v.mo == "rear" or (v.mo == "stomp" and now - v.moAt < 0.2)) then
			local half = typeInfo(v.t).extent.Z * 0.5
			local pitch = if v.mo == "rear" then math.min((now - v.moAt) / 0.7, 1) * 0.22 else 0.22 * (1 - (now - v.moAt) / 0.2)
			cf = cf * CFrame.new(0, 0, half) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, -half)
		end
		if FlockClient.Hidden then cf = FAR end
		if v.lane then laneStep(v, now) end
		if v.mo == "charge" and not v.bumped and me and moving then
			local e = typeInfo(v.t).extent
			local flat = Vector3.new(me.Position.X - v.pos.X, 0, me.Position.Z - v.pos.Z).Magnitude
			-- the Mega Ram is long: its hit zone is its width, or a side step could never get clear of it
			local reach = if v.id == Config.MegaId then math.min(e.X, e.Z) * 0.5 + 2.5 else math.max(e.X, e.Z) * 0.4 + 2.5
			if flat < reach and math.abs(me.Position.Y - (v.pos.Y + e.Y * 0.5)) < e.Y * 0.5 + 4 then bump(v, me) end
		end
		if v.rig then
			v.rig.root.CFrame = cf
			local solid = v.rig.solid :: Part?
			if solid then
				solid.CFrame = if FlockClient.Hidden then FAR else cf * CFrame.new(0, v.rig.top - solid.Size.Y / 2, 0)
				-- solid only under feet that are above the back, and never for someone in the tractor
				local stand = false
				if v.rig.standable and me then
					local hum = (me.Parent :: Instance):FindFirstChildOfClass("Humanoid")
					local feet = me.Position.Y - me.Size.Y / 2 - (if hum then hum.HipHeight else 2)
					stand = hum ~= nil and not hum.Sit and feet >= cf.Y + v.rig.top - 0.8
				end
				if solid.CanCollide ~= stand then solid.CanCollide = stand end
				-- an anchored part only carries whoever stands on it if it says how fast it is going, so a walking sheep takes its rider along
				solid.AssemblyLinearVelocity = if moving then (v.to - v.from) / math.max(v.t1 - v.t0, 0.001) else Vector3.zero
			end
		elseif v.lod then
			local info = typeInfo(v.t)
			table.insert(parts, v.lod[1])
			table.insert(cframes, cf * info.baldOff)
			local k = v.wool / v.max
			if v.wool == 0 then
				table.insert(parts, v.lod[2])
				table.insert(cframes, FAR)
			else
				local key = math.floor(k * 10)
				if key ~= v.woolKey then
					v.woolKey = key
					v.lod[2].Size = v.lod[3] * (0.72 + 0.28 * k)
				end
				table.insert(parts, v.lod[2])
				table.insert(cframes, cf * info.woolOff)
			end
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged) end
end

local function animateRigs()
	local now = os.clock()
	for id, rig in rigged do
		local v = FlockClient.Views[id]
		if v then
			animate(v, rig, now)
			life(v, rig, now)
			local sp = v.spark
			if sp then
				if not rig.live[sp.i] then sparkleOff(v) else sp.hl.FillTransparency = 0.05 + 0.35 * (0.5 + 0.5 * math.sin(now * 9)) end
			end
			-- walking up to a sleeping sheep: it says "Shh!" once, so a kid knows to be quiet (no jumping)
			if v.mo == "sleep" and v.wool >= v.max then
				local e = typeInfo(v.t).extent
				local close = near(v, Config.Mood.wakeRange + math.max(e.X, e.Z) * 0.5 + 4)
				if close and not rig.shh then
					rig.shh = true
					baaBubble(v, rig, "Shh!", Z_BLUE)
					tip("sleep")
				elseif not close then
					rig.shh = false
				end
			end
		end
	end
end

function FlockClient.Init()
	holder = Instance.new("Folder")
	holder.Name = "ClientFlock"
	holder.Parent = workspace
	local ok, m = pcall(function() return require(ReplicatedStorage:WaitForChild("Mutations", 10)) end)
	if ok then Mutations = m end
end

function FlockClient.Start()
	local folder = ReplicatedStorage:WaitForChild("Flock")
	for _, c in folder:GetChildren() do addView(c) end
	folder.ChildAdded:Connect(addView)
	Remotes.Get("TuftState").OnClientEvent:Connect(applyMask)
	Remotes.Get("SheepDone").OnClientEvent:Connect(function(id) FlockClient.Hop(id) end)
	RunService.RenderStepped:Connect(step)
	RunService.PreSimulation:Connect(animateRigs)
	-- a real jump wakes sleepy sheep (MoodServer). Only sent when a sleeping sheep is close, so it costs nothing elsewhere.
	local function watch(char: Model)
		local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
		if not hum then return end
		hum.StateChanged:Connect(function(_, new)
			if new ~= Enum.HumanoidStateType.Jumping or not Config.Test.Moods then return end
			for _, v in active do
				if v.mo == "sleep" and near(v, Config.Mood.wakeRange + 30) then
					Remotes.Get("Jumped"):FireServer()
					return
				end
			end
		end)
	end
	if player.Character then task.spawn(watch, player.Character) end
	player.CharacterAdded:Connect(watch)
	task.spawn(function()
		while true do
			select()
			task.wait(0.25)
		end
	end)
	local _ = player
end

return FlockClient
