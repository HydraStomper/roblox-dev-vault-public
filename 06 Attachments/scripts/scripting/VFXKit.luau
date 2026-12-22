--!strict
-- VFXKit (CLIENT): one-shot particle bursts from presets, with an active cap so effects never hurt performance.
-- Usage: VFXKit.Burst("Sparkle", position). Swap Texture per art style / Vectors icon for a custom look.
local Debris = game:GetService("Debris")

local VFXKit = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local seq, ns, cs = NumberSequence.new, NumberRange.new, ColorSequence.new

type Preset = { count: number, props: { [string]: any } }
VFXKit.Presets = {
	Sparkle = { count = 12, props = { Texture = SPARKLE, Lifetime = ns(0.5, 0.9), Speed = ns(6, 12), SpreadAngle = Vector2.new(180, 180),
		Size = seq({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) }), Transparency = seq({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		Color = cs(Color3.fromRGB(255, 240, 160)), LightEmission = 1, Drag = 3 } },
	CoinPop = { count = 8, props = { Texture = SPARKLE, Lifetime = ns(0.4, 0.7), Speed = ns(10, 16), SpreadAngle = Vector2.new(35, 35),
		Size = seq({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }), Acceleration = Vector3.new(0, -35, 0),
		Color = cs(Color3.fromRGB(255, 210, 60)), LightEmission = 0.8 } },
	Confetti = { count = 30, props = { Texture = SPARKLE, Lifetime = ns(1.2, 2), Speed = ns(14, 26), SpreadAngle = Vector2.new(60, 60),
		Size = seq(0.5), Rotation = ns(0, 360), RotSpeed = ns(-300, 300), Acceleration = Vector3.new(0, -30, 0), Drag = 1.5,
		Color = cs({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 120)), ColorSequenceKeypoint.new(0.33, Color3.fromRGB(90, 200, 255)), ColorSequenceKeypoint.new(0.66, Color3.fromRGB(255, 220, 80)), ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 255, 140)) }),
		Transparency = seq({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) }) } },
	Puff = { count = 6, props = { Texture = SMOKE, Lifetime = ns(0.4, 0.7), Speed = ns(3, 6), SpreadAngle = Vector2.new(180, 180),
		Size = seq({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3) }), Transparency = seq({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Color = cs(Color3.fromRGB(255, 255, 255)) } },
	HitSpark = { count = 10, props = { Texture = SPARKLE, Lifetime = ns(0.2, 0.4), Speed = ns(14, 22), SpreadAngle = Vector2.new(180, 180),
		Size = seq({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) }), Color = cs(Color3.fromRGB(255, 255, 255)), LightEmission = 1, Drag = 4 } },
	LevelUp = { count = 40, props = { Texture = SPARKLE, Lifetime = ns(0.8, 1.4), Speed = ns(8, 18), SpreadAngle = Vector2.new(180, 180),
		Size = seq({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) }), Acceleration = Vector3.new(0, 8, 0),
		Color = cs({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 160)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 170, 60)) }), LightEmission = 1, Drag = 2 } },
} :: { [string]: Preset }

local MAX_ACTIVE = 24
local active = 0
function VFXKit.SetMaxActive(n: number) MAX_ACTIVE = n end
function VFXKit.ActiveCount(): number return active end

-- Emit a one-shot burst. Returns the carrier Part (or nil if capped/unknown). parent defaults to workspace.
function VFXKit.Burst(name: string, position: Vector3, parent: Instance?, countScale: number?): Part?
	local preset: Preset? = VFXKit.Presets[name]
	if not preset then warn("[VFXKit] unknown preset " .. name) return nil end
	if active >= MAX_ACTIVE then return nil end
	active += 1
	local part = Instance.new("Part")
	part.Name = "VFX_" .. name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Position = position
	local att = Instance.new("Attachment")
	att.Parent = part
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Enabled = false
	for k, v in preset.props do (pe :: any)[k] = v end
	pe.Parent = att
	part.Parent = parent or workspace
	local lifeMax = (preset.props.Lifetime :: NumberRange).Max
	part.Destroying:Once(function() active -= 1 end)
	pe:Emit(math.max(1, math.floor(preset.count * (countScale or 1))))
	Debris:AddItem(part, lifeMax + 0.5)
	return part
end

return VFXKit
