--!strict
-- WeaponVFX (CLIENT), version 3: SIMPLE AND CLEAR.
-- Owner's call (2026-11-16): v2 was too much. Every effect now says one thing, fast, and gets out of the way:
--   a thin white-to-class-colour streak for swings, a small white star pop for hits, blue-gold sparks for blocks.
--   At most 3 layers per effect, combat effects live 0.3 s or less, no lights, no flipbooks, no rings, no big meshes.
--   (The pack's ring textures draw as filled bubbles and the Ring mesh as a thick white torus, so rings are out.)
--   SwingTrail(base, tip, style)            one clean crescent: solid white at the edge, class colour as it fades
--                                           (2026-11-20, after the owner's reference videos: bolder, a touch longer)
--   SlashArc(root, spec, weaponType)        nothing on light hits or spins; one faint shape on big swings and thrusts
--   Hit(position, weaponType?, normal?, heavy?)   white star pop and a few short class-colour streaks
--   GroundSlam(position, weaponType?, scale?)     a low puff of dust
--   Block(position, normal?)                blue-white star and a few gold sparks
--   Launch(cframe, color?)                  tiny flash when a projectile leaves
--   ArrowTrail(projectile, color?)          one thin streak behind a projectile
--   BowCharge(anchor, color?)               small glow that grows with the draw, one ping when full
-- No gore anywhere.
local Debris = game:GetService("Debris")
local WeaponConfig = require(script.Parent.WeaponConfig)
local Core = require(script.Parent.VFXCore)

local WeaponVFX = {}

local TEX = Core.Tex
local fade, pop, grad, pale = Core.fade, Core.pop, Core.grad, Core.pale
local WHITE, GOLD = Core.WHITE, Core.GOLD
local rgb = Color3.fromRGB
local NSK = NumberSequenceKeypoint.new
local FRONT = Enum.NormalId.Front
local BLOCK_BLUE = rgb(130, 195, 255)

local function accent(weaponType: string?): Color3
	local config = if weaponType then WeaponConfig.Types[weaponType] else nil
	return if config then config.accent else GOLD
end

------------------------------------------------------------------------------------------------
-- Swing trails: one thin streak, white at the blade, class colour at the tail
------------------------------------------------------------------------------------------------
type TrailStyle = { color: Color3, life: number }

WeaponVFX.TrailStyles = {
	Sword = { color = rgb(120, 190, 255), life = 0.16 },
	Axe = { color = rgb(255, 160, 70), life = 0.18 },
	Spear = { color = rgb(90, 225, 235), life = 0.12 },
	Mace = { color = rgb(195, 135, 255), life = 0.2 },
	Dagger = { color = rgb(120, 240, 155), life = 0.1 },
	Thrown = { color = rgb(255, 220, 110), life = 0.16 },
	Katana = { color = rgb(255, 140, 180), life = 0.12 },
	Rapier = { color = rgb(235, 235, 255), life = 0.09 },
	Cleaver = { color = rgb(255, 110, 70), life = 0.2 },
	Greatsword = { color = rgb(255, 215, 130), life = 0.22 },
	Scythe = { color = rgb(160, 255, 150), life = 0.2 },
	-- MLS Library pass
	Halberd = { color = rgb(210, 225, 255), life = 0.2 },
	Pike = { color = rgb(110, 200, 255), life = 0.12 },
	Hammer = { color = rgb(255, 195, 95), life = 0.24 },
	Staff = { color = rgb(150, 255, 215), life = 0.14 },
	Javelin = { color = rgb(255, 235, 150), life = 0.14 },
	ThrowingAxes = { color = rgb(255, 170, 90), life = 0.16 },
} :: { [string]: TrailStyle }

export type TrailHandle = {
	SetActive: (self: TrailHandle, active: boolean) -> (),
	Destroy: (self: TrailHandle) -> (),
}

local function makeTrail(a0: Attachment, a1: Attachment, color: ColorSequence, life: number, alpha: NumberSequence): Trail
	local t = Instance.new("Trail")
	t.Name = "WeaponKitTrail"
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Color = color
	t.Lifetime = life
	t.WidthScale = fade(1, 0.35)
	t.Transparency = alpha
	t.LightEmission = 0.55
	t.LightInfluence = 0
	t.MinLength = 0.05
	t.FaceCamera = false
	t.Enabled = false
	t.Parent = a0
	return t
end

function WeaponVFX.SwingTrail(base: Attachment, tip: Attachment, style: string): TrailHandle
	local s = WeaponVFX.TrailStyles[style]
	if not s then error("[WeaponKit] unknown trail style " .. style, 2) end
	local alpha = NumberSequence.new({ NSK(0, 0), NSK(0.35, 0.25), NSK(1, 1) })
	-- solid white at the blade, then the class colour, so each weapon is told apart at a glance
	local color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.4, WHITE:Lerp(s.color, 0.5)), ColorSequenceKeypoint.new(1, s.color) })
	local body = makeTrail(base, tip, color, math.max(0.16, s.life * 1.4), alpha)
	local handle = {} :: any
	function handle.SetActive(_self: TrailHandle, on: boolean)
		body.Enabled = on
	end
	function handle.Destroy(_self: TrailHandle)
		body:Destroy()
	end
	return handle :: TrailHandle
end

------------------------------------------------------------------------------------------------
-- Slash shapes: the trail already shows light hits, so only big attacks get one faint shape
------------------------------------------------------------------------------------------------
local BIG = 1.2

function WeaponVFX.SlashArc(root: CFrame, spec: WeaponConfig.Arc, weaponType: string?)
	local color = pale(accent(weaponType), 0.4)
	local s = spec.scale or 1
	-- spins already read from the trail circling the fighter
	if spec.kind == "Spin" or s < BIG then return end
	if spec.kind == "Thrust" then
		Core.Mesh("Spike", root * CFrame.new(0.7, 0.7, -3.4 * s), { color = color, size = 6 * s, from = 0.4, life = 0.14, alpha = 0.6, stretch = Vector3.new(0.35, 0.35, 1) })
		return
	end
	local dir = spec.dir or 1
	local plane = root * CFrame.new(0, 0.6, -3 * s) * CFrame.Angles(0, 0, math.rad(spec.roll or 0)) * CFrame.Angles(0, math.rad(-dir * 28), 0)
	Core.Mesh("Slash", plane, { color = color, size = 8 * s, from = 0.8, life = 0.16, spin = dir * 40, alpha = 0.6, stretch = Vector3.new(1, 0.5, 0.7) })
end

------------------------------------------------------------------------------------------------
-- Impacts
------------------------------------------------------------------------------------------------
local function popStar(att: Attachment, size: number, tint: Color3?)
	Core.Emit(att, 1, { Texture = TEX.Star, Color = ColorSequence.new(tint or WHITE), Size = pop(size), Lifetime = NumberRange.new(0.14),
		Rotation = NumberRange.new(0, 45), ZOffset = 1 })
end

local function streaks(att: Attachment, color: Color3, count: number, spread: number, scale: number)
	Core.Emit(att, count, { Texture = TEX.Star, Color = grad(WHITE, color), Size = fade(0.5 * scale, 0), Squash = NumberSequence.new(2.4),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Lifetime = NumberRange.new(0.12, 0.2), Speed = NumberRange.new(18 * scale, 28 * scale),
		SpreadAngle = Vector2.new(spread, spread), Drag = 8, EmissionDirection = FRONT })
end

local function dust(att: Attachment, count: number, scale: number)
	Core.Emit(att, count, { Texture = TEX.Smoke, Color = ColorSequence.new(rgb(250, 245, 230)), Size = fade(1 * scale, 2.6 * scale), Transparency = fade(0.6, 1),
		Lifetime = NumberRange.new(0.35, 0.55), Speed = NumberRange.new(4 * scale, 8 * scale), SpreadAngle = Vector2.new(80, 80), EmissionDirection = FRONT,
		Drag = 5, Rotation = NumberRange.new(0, 360), LightEmission = 0 })
end

function WeaponVFX.Hit(position: Vector3, weaponType: string?, normal: Vector3?, heavy: boolean?)
	local att = Core.Carrier("Hit", Core.Facing(position, normal), 0.6)
	if not att then return end
	local color = accent(weaponType)
	local scale = if heavy then 1.35 else 1
	popStar(att, 2 * scale)
	streaks(att, color, if heavy then 6 else 4, 160, scale)
end

function WeaponVFX.GroundSlam(position: Vector3, weaponType: string?, scale: number?)
	local s = scale or 1
	local att = Core.Carrier("Slam", CFrame.new(position) * CFrame.Angles(math.pi / 2, 0, 0), 0.8) -- front looks up
	if not att then return end
	dust(att, 5, s)
end

function WeaponVFX.Block(position: Vector3, normal: Vector3?)
	local att = Core.Carrier("Block", Core.Facing(position, normal), 0.6)
	if not att then return end
	popStar(att, 2, pale(BLOCK_BLUE, 0.5))
	streaks(att, GOLD, 5, 50, 0.9)
end

------------------------------------------------------------------------------------------------
-- Projectiles
------------------------------------------------------------------------------------------------
function WeaponVFX.Launch(cframe: CFrame, color: Color3?)
	local att = Core.Carrier("Launch", cframe, 0.4)
	if not att then return end
	Core.Emit(att, 1, { Texture = TEX.Glow, Color = grad(WHITE, color or rgb(255, 235, 160)), Size = pop(1.6), Transparency = fade(0.3, 1), Lifetime = NumberRange.new(0.1) })
end

export type ArrowHandle = { Destroy: (self: ArrowHandle) -> () }

function WeaponVFX.ArrowTrail(projectile: Instance, color: Color3?): ArrowHandle
	local part: BasePart? = nil
	if projectile:IsA("BasePart") then
		part = projectile
	elseif projectile:IsA("Model") and projectile.PrimaryPart then
		part = projectile.PrimaryPart
	else
		part = projectile:FindFirstChildWhichIsA("BasePart", true)
	end
	assert(part, "[WeaponKit] projectile has no part")
	local function point(y: number): Attachment
		local a = Instance.new("Attachment")
		a.Name = "ArrowTrailPoint"
		a.Position = Vector3.new(0, y, 0)
		a.Parent = part
		return a
	end
	local a0, a1 = point(0.1), point(-0.1)
	local trail = makeTrail(a0, a1, grad(WHITE, color or rgb(255, 235, 160)), 0.25, fade(0.3, 1))
	trail.FaceCamera = true
	trail.Enabled = true
	local handle = {} :: any
	function handle.Destroy(_self: ArrowHandle)
		trail.Enabled = false
		Debris:AddItem(a0, 0.4)
		Debris:AddItem(a1, 0.4)
	end
	return handle :: ArrowHandle
end

------------------------------------------------------------------------------------------------
-- Bow charge: one soft glow on the arrow rest that grows with the draw, one ping when full
------------------------------------------------------------------------------------------------
export type ChargeHandle = {
	Set: (self: ChargeHandle, alpha: number) -> (),
	Release: (self: ChargeHandle) -> (),
	Cancel: (self: ChargeHandle) -> (),
}

function WeaponVFX.BowCharge(anchor: Instance, color: Color3?): ChargeHandle
	local att = Instance.new("Attachment")
	att.Name = "BowChargeVFX"
	if anchor:IsA("Attachment") then
		att.CFrame = anchor.CFrame
		att.Parent = anchor.Parent
	else
		att.Parent = anchor
	end
	local tint = color or rgb(255, 225, 120)
	local glow = Core.Loop(att, 12, { Texture = TEX.Glow, Color = grad(WHITE, tint), Size = NumberSequence.new(0.4), Lifetime = NumberRange.new(0.15),
		LockedToPart = true, Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.3, 0.35), NSK(1, 1) }), ZOffset = 0.5 })

	local full = false
	local done = false
	local handle = {} :: any
	function handle.Set(_self: ChargeHandle, alpha: number)
		if done then return end
		local a = math.clamp(alpha, 0, 1)
		glow.Size = NumberSequence.new(0.4 + 1.2 * a)
		if a >= 1 and not full then
			full = true
			glow.Color = ColorSequence.new(WHITE)
			popStar(att, 1.4)
		elseif a < 1 and full then
			full = false
			glow.Color = grad(WHITE, tint)
		end
	end
	local function finish()
		done = true
		glow.Enabled = false
		Debris:AddItem(att, 0.3)
	end
	function handle.Release(_self: ChargeHandle)
		if done then return end
		if full then streaks(att, tint, 4, 20, 0.9) end
		finish()
	end
	function handle.Cancel(_self: ChargeHandle)
		if done then return end
		finish()
	end
	handle:Set(0)
	return handle :: ChargeHandle
end

return WeaponVFX
