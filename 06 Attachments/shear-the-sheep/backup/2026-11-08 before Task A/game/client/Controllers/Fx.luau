--!strict
-- Fx: every sound and particle, pooled. No new instances per hit. Low Graphics halves particle counts.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local Signal = require(Shared:WaitForChild("Signal"))
local SoundKit = require(Shared:WaitForChild("SoundKit"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local Fx = {}
Fx.Low = false
Fx.Shake = true
Fx.ComboSignal = Signal.new()
Fx.ShearedSignal = Signal.new()
Fx.CameraShake = Signal.new()
Fx.FullSignal = Signal.new()
Fx.TooHigh = Signal.new()
Fx.PlusOne = Signal.new()

local player = Players.LocalPlayer
local kit: any
local anchor: Part
local emitters: { [string]: { att: Attachment, em: ParticleEmitter } } = {}
local buzz: Sound? = nil
local fullAt = 0

local function ns(a: number, b: number): NumberSequence
	return NumberSequence.new(a, b)
end

local function emitter(name: string, tex: string, props: { [string]: any })
	local att = Instance.new("Attachment")
	att.Name = name
	att.Parent = anchor
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = IconMap[tex] or ""
	e.Enabled = false
	e.LightInfluence = 0
	e.LockedToPart = false
	for k, v in props do (e :: any)[k] = v end
	e.Parent = att
	emitters[name] = { att = att, em = e }
end

function Fx.Emit(name: string, pos: Vector3, n: number)
	local x = emitters[name]
	if not x then return end
	x.att.WorldPosition = pos
	local c = if Fx.Low then math.ceil(n / 2) else n
	x.em:Emit(c)
end

function Fx.Sound(name: string, opts: any?): any
	return kit:Play(name, opts)
end

function Fx.Volume(group: string, v: number)
	if kit then kit:SetGroupVolume(group, v) end
end

-- owner, 2026-11-06: no background music anywhere. Sound effects stay. Any music still playing fades out.
function Fx.Music(_name: string?)
	if kit then kit:PlayMusic(nil, 1.5) end
end

-- ---- moments from the GDD's feel table
function Fx.Snip(pos: Vector3)
	Fx.Emit("Puff", pos, 2)
	Fx.Emit("Sparkle", pos, 2)
	kit:Play("Snip", { pitch = 1 + (math.random() * 2 - 1) * 0.08 })
end

-- ---- Update 4 (owner): more life on the sheep and a bigger ending
-- little puffs of dust under walking feet
function Fx.Dust(pos: Vector3, n: number?)
	Fx.Emit("Dust", pos, n or 2)
end

-- one firework: a bright burst of stars in one colour, with a pop
function Fx.Firework(pos: Vector3, color: Color3)
	local f = emitters.Firework
	if f then f.em.Color = ColorSequence.new(Color3.new(1, 1, 1), color) end
	Fx.Emit("Firework", pos, 46)
	Fx.Emit("Sparkle", pos, 10)
	kit:Play("Firework", { pitch = 0.9 + math.random() * 0.25 })
end

-- gold pouring out: a fountain of big gold stars, thrown toward dir
function Fx.GoldBurst(pos: Vector3, dir: Vector3, n: number?)
	local g = emitters.Gold
	if g then g.att.WorldCFrame = CFrame.lookAt(pos, pos + dir) end
	Fx.Emit("Gold", pos, n or 30)
	Fx.Emit("Sparkle", pos, 12)
end

function Fx.Squash(tuft: BasePart)
	local size = tuft:GetAttribute("BaseSize") :: Vector3?
	if not size then
		size = tuft.Size
		tuft:SetAttribute("BaseSize", size)
	end
	tuft.Size = (size :: Vector3) * 0.85
	TweenService:Create(tuft, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = size }):Play()
end

-- Wool Pops: the pop takes the colour the shearer picked, for everyone who sees it
local WHITE = ColorSequence.new(Color3.new(1, 1, 1))
local function popColour(userId: number): ColorSequence
	local who = Players:GetPlayerByUserId(userId)
	local id = who and who:GetAttribute("LookWoolPops")
	local o = id and Config.LookIndex.WoolPops[id]
	return o and (o.seq or (o.color and ColorSequence.new(o.color))) or WHITE
end

function Fx.TuftOff(pos: Vector3, comboStep: number, _m: number, by: number)
	local fluff = emitters.Fluff
	local colour = popColour(by)
	if fluff then fluff.em.Color = colour end
	Fx.Emit("Fluff", pos, math.random(3, 6))
	-- a whole tuft tumbles off, spinning, with a twinkle (owner, Update 4)
	local tuft = emitters.Tuft
	if tuft then tuft.em.Color = colour end
	Fx.Emit("Tuft", pos, 1)
	Fx.Emit("Sparkle", pos, 3)
	kit:Play("Poof", { pitch = 2 ^ (comboStep / 12) })
end

function Fx.Combo(c: number)
	Fx.ComboSignal:Fire(c)
end

function Fx.Baa(v: any, _pos: Vector3)
	local s = Config.Sheep[v.t].scale
	kit:Play(if v.m > 1 then "BaaSparkle" else "Baa", { pitch = math.clamp(1.3 / s ^ 0.4, 0.5, 1.4) })
end

-- Trying to shear with a full basket: say so, gently, not on every snip
function Fx.FullNudge()
	local now = os.clock()
	if now - fullAt < 1.2 then return end
	fullAt = now
	kit:Play("Notify")
	Fx.FullSignal:Fire()
end

function Fx.Sheared(v: any, mine: boolean)
	local pos = v.pos + Vector3.new(0, Config.Sheep[v.t].scale * 2.2, 0)
	Fx.Emit("Confetti", pos, 22)
	Fx.Emit("Star", pos, 8)
	Fx.Emit("Ring", pos, 1)
	kit:Play("Chime")
	if mine and Config.Sheep[v.t].scale >= 3.2 and Fx.Shake then Fx.CameraShake:Fire(0.35, 0.25) end
	Fx.ShearedSignal:Fire(v, mine)
end

function Fx.ToolSnip()
	local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
	if tool then
		local g = tool.Grip
		tool.Grip = g * CFrame.Angles(0.22, 0, 0)
		task.delay(0.05, function()
			if tool.Parent then tool.Grip = g end
		end)
	end
end

function Fx.ClipperHeld(on: boolean, rate: number)
	if on then
		if not buzz or not buzz.IsPlaying then
			buzz = kit:Play("Buzz", {})
			if buzz then buzz.Looped = true end
		end
		if buzz then buzz.PlaybackSpeed = 0.9 + rate * 0.03 end
	elseif buzz then
		buzz:Stop()
		buzz:Destroy()
		buzz = nil
	end
end

function Fx.Bomb(at: Vector3)
	Fx.Emit("Confetti", at, 40)
	Fx.Emit("Ring", at, 2)
	kit:Play("Poof", { pitch = 0.6, volume = 1 })
	if Fx.Shake then Fx.CameraShake:Fire(0.5, 0.3) end
end

local lastPick = 0
function Fx.Pickup()
	local now = os.clock()
	local step = if now - lastPick < 0.3 then 1.15 else 1
	lastPick = now
	kit:Play("Pickup", { pitch = step })
end

function Fx.Sell(at: Vector3?, amount: number, mutated: boolean, big: boolean)
	kit:Play("Squish")
	kit:Play("Coin", { pitch = 1 })
	if at then
		-- steam made of fluff, out of the top of the press
		Fx.Emit("Puff", at + Vector3.new(0, 6, 0), if big then 40 else 24)
		Fx.Emit("Fluff", at + Vector3.new(0, 4, 0), if big then 30 else 16)
		Fx.Emit("Coin", at, math.clamp(math.floor(math.sqrt(amount)), 6, 40))
		if mutated then Fx.Emit("Star", at, 16) end
		if big then
			Fx.Emit("Confetti", at + Vector3.new(0, 8, 0), 50)
			if Fx.Shake then Fx.CameraShake:Fire(0.4, 0.3) end
		end
	end
end

-- A field opens: creaking doors, a fanfare, and confetti from the gate and around the player.
function Fx.Gate(at: Vector3?)
	kit:Play("GateCreak")
	kit:Play("Fanfare")
	if Fx.Shake then Fx.CameraShake:Fire(0.5, 0.45) end
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for i = 1, 4 do
		task.delay((i - 1) * 0.28, function()
			if at then
				Fx.Emit("Confetti", at + Vector3.new(math.random(-14, 14), 12, math.random(-14, 14)), 70)
				Fx.Emit("Star", at + Vector3.new(0, 12, 0), 26)
			end
			if r and r.Parent then
				Fx.Emit("Confetti", r.Position + Vector3.new(math.random(-10, 10), 10, math.random(-10, 10)), 40)
				Fx.Emit("Ring", r.Position, 1)
			end
		end)
	end
end

function Fx.Init()
	kit = SoundKit.new(SoundIds, SoundService)
	local folder = Instance.new("Folder")
	folder.Name = "ClientFx"
	folder.Parent = workspace
	anchor = Instance.new("Part")
	anchor.Name = "Anchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Parent = folder
	local white = ColorSequence.new(Color3.new(1, 1, 1))
	emitter("Puff", "FxPuff", { Color = white, Size = ns(0.8, 1.6), Transparency = ns(0.1, 1), Lifetime = NumberRange.new(0.25, 0.4), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), Acceleration = Vector3.new(0, -8, 0) })
	emitter("Fluff", "FxPuff", { Color = white, Size = ns(1.2, 0.3), Transparency = ns(0, 0.8), Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Acceleration = Vector3.new(0, -30, 0) })
	emitter("Confetti", "FxSquare", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 140)), ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 234, 0)), ColorSequenceKeypoint.new(0.66, Color3.fromRGB(0, 238, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(21, 255, 0)) }), Size = ns(0.5, 0.38), Transparency = ns(0, 0.6), Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(14, 30), SpreadAngle = Vector2.new(70, 70), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400), Acceleration = Vector3.new(0, -46, 0), EmissionDirection = Enum.NormalId.Top })
	emitter("Star", "FxStar", { Color = ColorSequence.new(Color3.fromRGB(255, 234, 90)), Size = ns(1.4, 0), Transparency = ns(0, 0.3), Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-180, 180) })
	emitter("Ring", "FxRing", { Color = white, Size = ns(1, 16), Transparency = ns(0.2, 1), Lifetime = NumberRange.new(0.45, 0.45), Speed = NumberRange.new(0, 0), Orientation = Enum.ParticleOrientation.FacingCamera })
	emitter("Coin", "Coin", { Color = white, Size = ns(1.6, 1.0), Transparency = ns(0, 0.2), Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(14, 26), SpreadAngle = Vector2.new(50, 50), RotSpeed = NumberRange.new(-200, 200), Acceleration = Vector3.new(0, -40, 0), EmissionDirection = Enum.NormalId.Top })
	-- Update 4
	emitter("Sparkle", "FxStar", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 240, 150)), Size = ns(0.7, 0), Transparency = ns(0, 0.2), Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), LightEmission = 1 })
	emitter("Tuft", "FxPuff", { Color = white, Size = ns(1.5, 0.7), Transparency = ns(0, 0.5), Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(9, 15), SpreadAngle = Vector2.new(55, 55), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260), Acceleration = Vector3.new(0, -38, 0), EmissionDirection = Enum.NormalId.Top })
	emitter("Dust", "FxPuff", { Color = ColorSequence.new(Color3.fromRGB(214, 192, 150)), Size = ns(0.5, 1.5), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(0.45, 0.75), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 30), Rotation = NumberRange.new(0, 360), Acceleration = Vector3.new(0, 1.5, 0) })
	emitter("Firework", "FxStar", { Color = white, Size = ns(1.6, 0), Transparency = ns(0, 0.3), Lifetime = NumberRange.new(1.0, 1.6), Speed = NumberRange.new(28, 42), SpreadAngle = Vector2.new(180, 180), Drag = 2.6, Acceleration = Vector3.new(0, -12, 0), Rotation = NumberRange.new(0, 360), LightEmission = 1 })
	emitter("Gold", "FxStar", { Color = ColorSequence.new(Color3.fromRGB(255, 244, 170), Color3.fromRGB(255, 196, 40)), Size = ns(2.4, 0.2), Transparency = ns(0, 0.2), Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(18, 34), SpreadAngle = Vector2.new(40, 40), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Acceleration = Vector3.new(0, -26, 0), EmissionDirection = Enum.NormalId.Front, LightEmission = 0.8 })
end

function Fx.Start() end

return Fx
