---
type: note
tags: [vfx, code, library]
status: active
---

# VFX Library

Two client modules (ReplicatedStorage/Shared or StarterPlayerScripts). Sources `06 Attachments/scripts/scripting/VFXKit.luau` and `InteractFX.luau`. Rules: [[VFX and Lighting]].

## VFXKit: particle bursts
`VFXKit.Burst("Sparkle", position, parent?, countScale?)` creates an invisible anchored carrier with a one-shot emitter, emits, and removes it with `Debris`. A cap (default 24 active, `SetMaxActive`) drops extra bursts instead of hurting FPS. Presets: Sparkle, CoinPop, Confetti, Puff, HitSpark, LevelUp.

| Moment | Preset |
|---|---|
| Collect / tap reward | CoinPop or Sparkle |
| Sell / purchase | Sparkle + [[Sound Library]] Purchase |
| Hit | HitSpark (soft, friendly) |
| Level up / unlock | LevelUp, then Confetti for big ones |
| Landing / spawn / despawn | Puff |

Textures are Roblox's built-in sparkle and smoke. Swap `Texture` per art style or use an icon from the Vectors folder for custom shapes ([[UI Icons]]).

## InteractFX: make builds feel interactable
- `MakeHighlight(target)` / `SetHighlight(h, shown)`: soft white outline + fill that fades in 0.15 s when the player is near or hovering.
- `BindPrompt(prompt, target)`: highlights the target while its ProximityPrompt is shown; returns a cleanup function.
- `Squash(target, strength)`: quick squash then overshoot bounce on use, for parts (Size) and models (ScaleTo).
Combine on every interactable: highlight on approach, Squash + sound + VFX burst on use ([[Game Feel]]).

## Tested
- **VFXKit:** all 6 presets create valid emitters (invalid property names or value types would have errored); the active counter rises on burst and falls when a burst is destroyed; the cap blocks the extra burst; an unknown preset returns nil.
- **InteractFX:** highlight fades in to fill 0.75 / outline 0 and back to 1; Part Squash dips to the squashed size (measured 3.20 from 4.00 at strength 0.2) and returns to 4.00; Model Squash returns to scale 1.00; BindPrompt adds one Highlight and cleanup removes it.
- **Not tested:** how the particles look on screen, the PromptShown/PromptHidden wiring with a real player, and performance on a phone.

## VFXKit
```lua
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
```

## InteractFX
```lua
--!strict
-- InteractFX (CLIENT): make builds feel interactable. Highlight fade for hover/proximity and a squash-bounce on use.
local TweenService = game:GetService("TweenService")

local InteractFX = {}

-- Create a Highlight on target (Model/BasePart) that starts invisible. Returns it.
function InteractFX.MakeHighlight(target: Instance, color: Color3?): Highlight
	local h = Instance.new("Highlight")
	h.Name = "InteractHighlight"
	h.Adornee = target
	h.FillColor = color or Color3.new(1, 1, 1)
	h.OutlineColor = color or Color3.new(1, 1, 1)
	h.FillTransparency = 1
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = target
	return h
end

function InteractFX.SetHighlight(h: Highlight, shown: boolean)
	TweenService:Create(h, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
		FillTransparency = if shown then 0.75 else 1,
		OutlineTransparency = if shown then 0 else 1,
	}):Play()
end

-- Wire a ProximityPrompt so its parent object highlights while the prompt is shown. Returns a cleanup function.
function InteractFX.BindPrompt(prompt: ProximityPrompt, target: Instance, color: Color3?): () -> ()
	local h = InteractFX.MakeHighlight(target, color)
	local a = prompt.PromptShown:Connect(function() InteractFX.SetHighlight(h, true) end)
	local b = prompt.PromptHidden:Connect(function() InteractFX.SetHighlight(h, false) end)
	return function() a:Disconnect() b:Disconnect() h:Destroy() end
end

-- Squash then overshoot then settle. Works on BasePart (Size) and Model (ScaleTo).
function InteractFX.Squash(target: Instance, strength: number?)
	local s = strength or 0.1
	if target:IsA("BasePart") then
		local original = target.Size
		TweenService:Create(target, TweenInfo.new(0.06, Enum.EasingStyle.Quad), { Size = original * (1 - s) }):Play()
		task.delay(0.06, function()
			TweenService:Create(target, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = original }):Play()
		end)
	elseif target:IsA("Model") then
		local model = target
		local base = model:GetScale()
		local v = Instance.new("NumberValue")
		v.Value = base
		local conn = v.Changed:Connect(function(x) model:ScaleTo(x) end)
		local t1 = TweenService:Create(v, TweenInfo.new(0.06, Enum.EasingStyle.Quad), { Value = base * (1 - s) })
		local t2 = TweenService:Create(v, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = base })
		t1.Completed:Once(function() t2:Play() end)
		t2.Completed:Once(function() conn:Disconnect() v:Destroy() end)
		t1:Play()
	end
end

return InteractFX
```

Related: [[VFX and Lighting]], [[Game Feel]], [[Audio]], [[Script Module Library]]
