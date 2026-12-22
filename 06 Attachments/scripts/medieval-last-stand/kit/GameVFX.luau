--!strict
-- GameVFX (CLIENT), version 3: SIMPLE AND CLEAR, matching WeaponVFX v3.
-- Each effect says one thing: a pop, a ring, a few stars or a puff of dust. No lights, few meshes, small counts.
-- One-shots:  DeathBurst, FootstepDust, LandPuff, PotionSparkle, HealGlow, CoinPickup, GemPickup, LevelUp,
--             Milestone, CrateOpen, ZoneWarning, SupplyLanding
-- Running (return a handle with :Destroy() and :SetEnabled(on)):
--             SprintTrail, RarityBeam, VIPAura, ZoneWall, SupplyBeacon, WaterfallMist, AmbientLobby
-- Presentation only: the systems that own zones, crates, drops and currency call these when something happens.
local Debris = game:GetService("Debris")
local Core = require(script.Parent.VFXCore)

local GameVFX = {}

local TEX = Core.Tex
local fade, pop, grad, pale = Core.fade, Core.pop, Core.grad, Core.pale
local WHITE, GOLD = Core.WHITE, Core.GOLD
local rgb = Color3.fromRGB
local NSK = NumberSequenceKeypoint.new
local FRONT = Enum.NormalId.Front
local UP = Vector3.yAxis
local DUST = rgb(250, 242, 225)

GameVFX.Rarity = {
	Common = { tier = 1, color = rgb(205, 212, 222) },
	Uncommon = { tier = 2, color = rgb(90, 220, 120) },
	Rare = { tier = 3, color = rgb(80, 160, 255) },
	Epic = { tier = 4, color = rgb(185, 105, 255) },
	Legendary = { tier = 5, color = rgb(255, 200, 60) },
} :: { [string]: { tier: number, color: Color3 } }

export type Handle = Core.Handle

local function makeHandle(instances: { Instance }, emitters: { ParticleEmitter }): Handle
	local handle = {} :: any
	function handle.SetEnabled(_self: Handle, on: boolean)
		for _, e in emitters do e.Enabled = on end
		for _, i in instances do
			if i:IsA("Beam") or i:IsA("Trail") or i:IsA("Light") then (i :: any).Enabled = on end
		end
	end
	function handle.Destroy(_self: Handle)
		for _, e in emitters do
			e.Enabled = false
			Debris:AddItem(e, e.Lifetime.Max + 0.1)
		end
		for _, i in instances do
			if i:IsA("BasePart") or i:IsA("Attachment") then Debris:AddItem(i, 2.5) else i:Destroy() end
		end
		table.clear(emitters)
		table.clear(instances)
	end
	return handle :: Handle
end

local function rootOf(target: Instance): BasePart
	if target:IsA("BasePart") then return target end
	local r = target:FindFirstChild("HumanoidRootPart")
	if r and r:IsA("BasePart") then return r end
	if target:IsA("Model") and target.PrimaryPart then return target.PrimaryPart end
	local any = target:FindFirstChildWhichIsA("BasePart", true)
	assert(any, "[GameVFX] target has no part")
	return any
end

-- Attachment that rides on a character / part for `life` seconds (front looks up).
local function ride(target: Instance, offsetY: number, life: number?): Attachment
	local a = Instance.new("Attachment")
	a.Name = "GameVFX"
	a.CFrame = CFrame.new(0, offsetY, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	a.Parent = rootOf(target)
	if life then Debris:AddItem(a, life) end
	return a
end

local function popGlow(att: Instance, color: Color3, size: number)
	Core.Emit(att, 1, { Texture = TEX.Glow, Color = grad(WHITE, color), Size = pop(size), Transparency = fade(0.25, 1), Lifetime = NumberRange.new(0.18), ZOffset = 1 })
end
-- stars thrown out that fall back (gravity < 0) or float up (gravity > 0)
local function stars(att: Instance, color: Color3, count: number, speed: number, gravity: number, size: number?)
	Core.Emit(att, count, { Texture = TEX.Star, Color = grad(WHITE, color), Size = pop(size or 0.6), Lifetime = NumberRange.new(0.5, 0.8),
		Speed = NumberRange.new(speed * 0.6, speed), SpreadAngle = Vector2.new(60, 60), EmissionDirection = FRONT, Acceleration = Vector3.new(0, gravity, 0), Drag = 2,
		Rotation = NumberRange.new(0, 360) })
end
local function smoke(att: Instance, count: number, scale: number)
	Core.Emit(att, count, { Texture = TEX.Smoke, Color = ColorSequence.new(DUST), Size = fade(1 * scale, 2.8 * scale), Transparency = fade(0.6, 1),
		Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(4 * scale, 9 * scale), SpreadAngle = Vector2.new(86, 86), EmissionDirection = FRONT,
		Drag = 5, Rotation = NumberRange.new(0, 360), LightEmission = 0 })
end
local function floorAt(position: Vector3): CFrame
	return Core.Facing(position, UP)
end
-- flat ring mesh on the ground that spreads out and fades. Only the zone warning uses it, kept faint:
-- the mesh is a thick torus and turns into a white slab when bright.
local function groundRing(position: Vector3, color: Color3, size: number, life: number, delay: number?)
	Core.Mesh("Ring", CFrame.new(position + Vector3.new(0, 0.2, 0)), { color = color, size = size, from = 0.2, life = life, alpha = 0.7, delay = delay })
end

------------------------------------------------------------------------------------------------
-- Combat
------------------------------------------------------------------------------------------------
-- Elimination: the fighter pops into a puff and a few stars. No gore.
function GameVFX.DeathBurst(position: Vector3, color: Color3?)
	local c = color or rgb(255, 235, 190)
	local att = Core.Carrier("Death", floorAt(position), 1.4)
	if not att then return end
	popGlow(att, c, 5)
	smoke(att, 6, 1.2)
	stars(att, c, 8, 16, -20)
end

------------------------------------------------------------------------------------------------
-- Movement
------------------------------------------------------------------------------------------------
function GameVFX.FootstepDust(position: Vector3, scale: number?)
	local att = Core.Carrier("Step", floorAt(position), 0.7)
	if not att then return end
	local s = scale or 1
	Core.Emit(att, 2, { Texture = TEX.Smoke, Color = ColorSequence.new(DUST), Size = fade(0.5 * s, 1.3 * s), Transparency = fade(0.65, 1), Lifetime = NumberRange.new(0.25, 0.4),
		Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(70, 70), EmissionDirection = FRONT, Rotation = NumberRange.new(0, 360), LightEmission = 0 })
end

-- A light dust trail at the feet while sprinting on the ground.
function GameVFX.SprintTrail(character: Instance): Handle
	local att = ride(character, -2.7)
	local puff = Core.Loop(att, 7, { Texture = TEX.Smoke, Color = ColorSequence.new(DUST), Size = fade(0.6, 1.8), Transparency = fade(0.65, 1), Lifetime = NumberRange.new(0.3, 0.5),
		Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(50, 50), EmissionDirection = FRONT, Rotation = NumberRange.new(0, 360), LightEmission = 0 })
	return makeHandle({ att }, { puff })
end

function GameVFX.LandPuff(position: Vector3, scale: number?)
	local att = Core.Carrier("Land", floorAt(position), 1)
	if not att then return end
	smoke(att, 5, 0.8 * (scale or 1))
end

------------------------------------------------------------------------------------------------
-- Items and economy
------------------------------------------------------------------------------------------------
function GameVFX.PotionSparkle(character: Instance, color: Color3?)
	local c = color or rgb(255, 120, 200)
	local att = ride(character, -1.5, 1.5)
	stars(att, c, 8, 7, 6, 0.5)
end

-- Healing: soft green plus-sparkles rising for `duration` seconds (default 1.5).
function GameVFX.HealGlow(character: Instance, duration: number?)
	local life = duration or 1.5
	local green = rgb(110, 255, 150)
	local att = ride(character, -2.6, life + 1.2)
	local rise = Core.Loop(att, 9, { Texture = TEX.Star, Color = grad(WHITE, green), Size = pop(0.55), Lifetime = NumberRange.new(0.7, 1), Speed = NumberRange.new(3, 5),
		SpreadAngle = Vector2.new(30, 30), EmissionDirection = FRONT, Shape = Enum.ParticleEmitterShape.Disc })
	task.delay(life, function() rise.Enabled = false end)
end

function GameVFX.CoinPickup(position: Vector3)
	local att = Core.Carrier("Coin", floorAt(position), 0.9)
	if not att then return end
	popGlow(att, GOLD, 1.6)
	stars(att, GOLD, 4, 10, -20, 0.45)
end

function GameVFX.GemPickup(position: Vector3, color: Color3?)
	local c = color or rgb(90, 220, 255)
	local att = Core.Carrier("Gem", floorAt(position), 0.9)
	if not att then return end
	popGlow(att, c, 2)
	stars(att, c, 5, 10, -16, 0.5)
end

function GameVFX.LevelUp(character: Instance)
	local att = ride(character, -2.6, 1.6)
	popGlow(att, GOLD, 5)
	stars(att, GOLD, 14, 14, 6)
end

-- Milestone / unlock: one burst of coloured stars.
function GameVFX.Milestone(position: Vector3, color: Color3?)
	local c = color or rgb(255, 120, 160)
	local att = Core.Carrier("Milestone", floorAt(position), 1.4)
	if not att then return end
	popGlow(att, c, 4)
	for _, tint in { rgb(255, 90, 120), rgb(90, 200, 255), rgb(255, 220, 80) } do
		stars(att, tint, 5, 18, -24, 0.7)
	end
end

-- Crate opening. rarity: "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary".
-- Rarity is told by COLOUR first and size second, not by piling on layers.
function GameVFX.CrateOpen(position: Vector3, rarity: string)
	local r = GameVFX.Rarity[rarity] or GameVFX.Rarity.Common
	local c, t = r.color, r.tier
	local att = Core.Carrier("Crate", floorAt(position), 1.4)
	if not att then return end
	popGlow(att, c, 2 + t * 0.6)
	stars(att, c, 3 + t * 2, 12 + t * 2, -24)
end

-- Standing beam that marks an item's rarity (crate reward, floor loot). Destroy the handle when it is picked up.
function GameVFX.RarityBeam(position: Vector3, rarity: string): Handle
	local r = GameVFX.Rarity[rarity] or GameVFX.Rarity.Common
	local c, t = r.color, r.tier
	local part = Instance.new("Part")
	part.Name = "RarityBeam"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.CFrame = CFrame.new(position)
	local a0 = Instance.new("Attachment")
	a0.CFrame = CFrame.Angles(math.pi / 2, 0, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 7 + t * 1.5, 0)
	a1.Parent = part
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = 1.2 + t * 0.2
	b.Width1 = 0.3
	b.FaceCamera = true
	b.Color = grad(pale(c, 0.3), c)
	b.Transparency = fade(0.35, 1)
	b.LightEmission = 0.5
	b.LightInfluence = 0
	b.Parent = part
	part.Parent = Core.Folder()
	return makeHandle({ b, part }, {})
end

-- VIP aura (cosmetic, chosen by the player): copies an aura from the owner's pack onto the matching body parts.
function GameVFX.VIPAura(character: Instance, auraName: string?, color: Color3?): Handle
	local emitters: { ParticleEmitter } = {}
	local made: { Instance } = {}
	local src = script.Parent.VFXAssets.Emitters:FindFirstChild("Auras_" .. (auraName or "RNG-Aura-01"))
	local root = rootOf(character)
	if src then
		for _, d in src:GetDescendants() do
			if d:IsA("ParticleEmitter") then
				local holder = d.Parent :: Instance
				local bodyPart = if holder:IsA("BasePart") then holder else holder:FindFirstAncestorWhichIsA("BasePart")
				local target = (bodyPart and character:FindFirstChild(bodyPart.Name)) or root
				if not target:IsA("BasePart") then target = root end
				local parent: Instance = target
				if holder:IsA("Attachment") then
					local a = Instance.new("Attachment")
					a.Name = "VIPAura"
					a.CFrame = holder.CFrame
					a.Parent = target
					table.insert(made, a)
					parent = a
				end
				local e = d:Clone()
				if color then e.Color = ColorSequence.new(color) end
				e.Rate *= 0.5 -- half the pack's density so auras do not hide the fighter
				e.Enabled = true
				e.Parent = parent
				table.insert(emitters, e)
			end
		end
	end
	return makeHandle(made, emitters)
end

------------------------------------------------------------------------------------------------
-- Environment
------------------------------------------------------------------------------------------------
-- Zone boundary: a see-through glowing wall with a little fog. `size` is the wall's size (thin on Z).
function GameVFX.ZoneWall(cframe: CFrame, size: Vector3, color: Color3?): Handle
	local c = color or rgb(150, 95, 255)
	local wall = Instance.new("Part")
	wall.Name = "ZoneWall"
	wall.Anchored = true
	wall.CanCollide = false
	wall.CanQuery = false
	wall.CanTouch = false
	wall.CastShadow = false
	wall.Material = Enum.Material.ForceField
	wall.Color = c
	wall.Transparency = 0
	wall.Size = size
	wall.CFrame = cframe
	local rate = math.clamp(size.X / 8, 2, 16)
	local fog = Core.Loop(wall, rate, { Texture = TEX.Smoke, Color = ColorSequence.new(pale(c, 0.35)), Size = fade(5, 8), Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.3, 0.8), NSK(1, 1) }),
		Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), LightEmission = 0.1 })
	wall.Parent = Core.Folder()
	return makeHandle({ wall }, { fog })
end

-- Warning before a zone closes: two rings spreading over the ground from `position` out to `radius`.
function GameVFX.ZoneWarning(position: Vector3, radius: number, color: Color3?)
	local c = color or rgb(255, 120, 60)
	groundRing(position, c, radius * 2, 0.9)
	groundRing(position, c, radius * 2, 0.9, 0.3)
end

-- Beacon on a falling supply drop: one tall light beam. Attach to the crate part.
function GameVFX.SupplyBeacon(crate: Instance, color: Color3?): Handle
	local c = color or GOLD
	local part = rootOf(crate)
	local a0 = Instance.new("Attachment")
	a0.Name = "BeaconBase"
	a0.CFrame = CFrame.Angles(math.pi / 2, 0, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Name = "BeaconTop"
	a1.Position = Vector3.new(0, 160, 0)
	a1.Parent = part
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = 3
	b.Width1 = 1.5
	b.FaceCamera = true
	b.Color = grad(pale(c, 0.4), c)
	b.Transparency = NumberSequence.new({ NSK(0, 0.35), NSK(0.8, 0.6), NSK(1, 1) })
	b.LightEmission = 0.5
	b.LightInfluence = 0
	b.Parent = part
	return makeHandle({ b, a0, a1 }, {})
end

function GameVFX.SupplyLanding(position: Vector3)
	local att = Core.Carrier("SupplyLand", floorAt(position), 1.4)
	if not att then return end
	smoke(att, 10, 1.6)
end

-- Mist at the foot of a waterfall. `pool` is a part covering the splash area.
function GameVFX.WaterfallMist(pool: BasePart): Handle
	local rate = math.clamp(pool.Size.X * pool.Size.Z / 16, 3, 20)
	local mist = Core.Loop(pool, rate, { Texture = TEX.Smoke, Color = ColorSequence.new(rgb(235, 248, 255)), Size = fade(3, 6), Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.25, 0.75), NSK(1, 1) }),
		Lifetime = NumberRange.new(1.6, 2.4), Speed = NumberRange.new(2, 4), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20), LightEmission = 0.1 })
	return makeHandle({}, { mist })
end

-- Ambient lobby life inside the volume of `area`: "Fireflies" or "Leaves". One low-rate emitter per area.
function GameVFX.AmbientLobby(area: BasePart, kind: string?): Handle
	local volume = area.Size.X * area.Size.Z
	local rate = math.clamp(volume / 160, 1, 10)
	if kind == "Leaves" then
		local leaves = Core.Loop(area, rate, { Texture = TEX.Smoke, Color = ColorSequence.new(rgb(150, 200, 90)), Size = NumberSequence.new(0.5),
			Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.15, 0.2), NSK(0.85, 0.2), NSK(1, 1) }), Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(1, 2.5),
			EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(1.5, -0.6, 0.6),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-140, 140), LightEmission = 0 })
		return makeHandle({}, { leaves })
	end
	local flicker = NumberSequence.new({ NSK(0, 1), NSK(0.2, 0.2), NSK(0.5, 0.6), NSK(0.8, 0.2), NSK(1, 1) })
	local flies = Core.Loop(area, rate, { Texture = TEX.Glow, Color = ColorSequence.new(rgb(225, 255, 130)), Size = NumberSequence.new(0.6), Transparency = flicker,
		Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.4, 1.2), SpreadAngle = Vector2.new(180, 180) })
	return makeHandle({}, { flies })
end

return GameVFX
