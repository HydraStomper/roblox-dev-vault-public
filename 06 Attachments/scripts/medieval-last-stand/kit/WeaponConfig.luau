--!strict
-- WeaponConfig: one entry per weapon type. Pure data, shared by WeaponMount, WeaponAnimator, WeaponVFX and Wield.
-- Combat numbers (damage, range, cooldowns) do NOT live here; they belong to the balance pass.
local WeaponConfig = {}

-- The big shape drawn for one attack. kind: "Arc" (crescent; roll 0 = flat, 90 = overhead; dir 1 = right-to-left),
-- "Thrust" (spike forward), "Spin" (ring around the fighter). slam = ground slam on the Hit marker.
export type Arc = { kind: "Arc" | "Thrust" | "Spin", roll: number?, dir: number?, scale: number?, slam: number? }

export type WeaponType = {
	arcs: { [string]: Arc }, -- per animation name
	hand: "Right" | "Left", -- which hand carries the weapon
	trail: string?, -- WeaponVFX trail style, nil = no swing trail
	trailFrom: number, -- where the trail starts along the weapon, 0 = grip, 1 = tip (used when the model has no TrailBase)
	accent: Color3, -- class colour for hit sparks
	lights: { string }, -- light attack chain, in order
	heavy: string?, -- heavy attack animation
	bone: string?, -- strap to this body part instead of the hand (the shield sits on the forearm)
	boneOffset: CFrame?, -- where the weapon's grip sits in that part's space
	strapOut: number?, -- (shields) the back of the shield sits this far out from the bone's middle, centred along it
	strapUp: number?, -- (shields) and this far up the bone from its middle
}

local rgb = Color3.fromRGB
-- shields stand upright across the forearm (the top of the shield toward the arm's front), not along it: tall
-- shields (kite, heater, tower) hung at an angle before. Checked with the Crest Shield: crown on top.
local UPRIGHT = CFrame.Angles(math.rad(-90), 0, 0)
-- (2026-11-21) the back of a shield sits this far out from the forearm's middle: the arm is 0.5 to the side and the
-- vambraces 0.69 to 0.76: the shield rests on the vambrace, never inside the arm
local SHIELD_OUT = 0.74

WeaponConfig.Types = {
	-- lights = the combo chain: three hits, then the Finisher.
	Sword = { hand = "Right", trail = "Sword", trailFrom = 0.22, accent = rgb(120, 190, 255), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Arc", roll = 40, dir = 1 }, Light2 = { kind = "Arc", roll = 0, dir = -1 }, Light3 = { kind = "Arc", roll = 90, dir = 1 },
			Heavy = { kind = "Arc", roll = 30, dir = 1, scale = 1.4 }, Finisher = { kind = "Spin", scale = 1 } } },
	Axe = { hand = "Right", trail = "Axe", trailFrom = 0.6, accent = rgb(255, 150, 60), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Arc", roll = 90, dir = 1, scale = 0.9 }, Light2 = { kind = "Arc", roll = 5, dir = 1, scale = 0.9 }, Light3 = { kind = "Arc", roll = 50, dir = -1, scale = 0.9 },
			Heavy = { kind = "Arc", roll = 90, dir = 1, scale = 1.2, slam = 0.9 }, Finisher = { kind = "Arc", roll = 90, dir = 1, scale = 1.4, slam = 1.3 } } },
	Spear = { hand = "Right", trail = "Spear", trailFrom = 0.85, accent = rgb(80, 225, 235), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Thrust", scale = 1 }, Light2 = { kind = "Arc", roll = 0, dir = -1, scale = 1.35 }, Light3 = { kind = "Thrust", scale = 1.1 },
			Heavy = { kind = "Thrust", scale = 1.6 }, Finisher = { kind = "Spin", scale = 1.3 } } },
	Mace = { hand = "Right", trail = "Mace", trailFrom = 0.65, accent = rgb(190, 120, 255), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Arc", roll = 90, dir = 1, slam = 0.6 }, Light2 = { kind = "Arc", roll = 50, dir = -1 }, Light3 = { kind = "Arc", roll = 5, dir = 1 },
			Heavy = { kind = "Arc", roll = 90, dir = 1, scale = 1.3, slam = 1.2 }, Finisher = { kind = "Spin", scale = 1.1, slam = 1.5 } } },
	Dagger = { hand = "Right", trail = "Dagger", trailFrom = 0.3, accent = rgb(110, 240, 150), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Thrust", scale = 0.55 }, Light2 = { kind = "Arc", roll = 0, dir = 1, scale = 0.6 }, Light3 = { kind = "Arc", roll = 0, dir = -1, scale = 0.6 },
			Heavy = { kind = "Arc", roll = 80, dir = 1, scale = 0.7 }, Finisher = { kind = "Thrust", scale = 0.8 } } },
	Thrown = { hand = "Right", trail = "Thrown", trailFrom = 0.25, accent = rgb(255, 220, 100), lights = {}, heavy = nil, arcs = {} },
	-- SWORD TYPES (2026-11-19): each with its own combo chain and slash shapes (models: WeaponKit.Swords skins)
	Katana = { hand = "Right", trail = "Katana", trailFrom = 0.25, accent = rgb(255, 130, 175), lights = { "Light1", "Light2", "Light3", "Light4", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Arc", roll = 0, dir = 1, scale = 0.9 }, Light2 = { kind = "Arc", roll = 0, dir = -1, scale = 0.9 }, Light3 = { kind = "Arc", roll = 70, dir = -1, scale = 0.9 },
			Light4 = { kind = "Arc", roll = 40, dir = 1, scale = 0.9 }, Heavy = { kind = "Arc", roll = 0, dir = 1, scale = 1.5 }, Finisher = { kind = "Spin", scale = 1.1 } } },
	Rapier = { hand = "Right", trail = "Rapier", trailFrom = 0.3, accent = rgb(225, 230, 255), lights = { "Light1", "Light2", "Light3", "Light4", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Thrust", scale = 0.9 }, Light2 = { kind = "Thrust", scale = 0.9 }, Light3 = { kind = "Thrust", scale = 0.9 },
			Light4 = { kind = "Arc", roll = 0, dir = 1, scale = 0.8 }, Heavy = { kind = "Thrust", scale = 1.5 }, Finisher = { kind = "Thrust", scale = 1.3 } } },
	Cleaver = { hand = "Right", trail = "Cleaver", trailFrom = 0.5, accent = rgb(255, 100, 60), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Arc", roll = 90, dir = 1, slam = 0.6 }, Light2 = { kind = "Arc", roll = 0, dir = 1 }, Light3 = { kind = "Arc", roll = 60, dir = -1 },
			Heavy = { kind = "Arc", roll = 90, dir = 1, scale = 1.3, slam = 1.4 }, Finisher = { kind = "Arc", roll = 90, dir = 1, scale = 1.3, slam = 1.3 } } },
	Greatsword = { hand = "Right", trail = "Greatsword", trailFrom = 0.25, accent = rgb(255, 210, 120), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Arc", roll = 0, dir = 1, scale = 1.5 }, Light2 = { kind = "Arc", roll = 0, dir = -1, scale = 1.5 }, Light3 = { kind = "Arc", roll = 90, dir = 1, scale = 1.4, slam = 1.0 },
			Heavy = { kind = "Arc", roll = 90, dir = -1, scale = 1.5 }, Finisher = { kind = "Spin", scale = 1.6 } } },
	Scythe = { hand = "Right", trail = "Scythe", trailFrom = 0.4, accent = rgb(165, 255, 145), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Arc", roll = 0, dir = 1, scale = 1.7 }, Light2 = { kind = "Arc", roll = 30, dir = -1, scale = 1.6 }, Light3 = { kind = "Arc", roll = 90, dir = 1, scale = 1.5 },
			Heavy = { kind = "Arc", roll = 90, dir = 1, scale = 1.6, slam = 1.3 }, Finisher = { kind = "Spin", scale = 1.8 } } },
	-- the shield is strapped to the outside of the left forearm (face pointing out of the arm), not held by its edge
	Shield = { hand = "Left", trail = nil, trailFrom = 0, accent = rgb(150, 200, 255), lights = {}, heavy = nil, arcs = {},
		bone = "LeftLowerArm", boneOffset = CFrame.new(-0.22, -0.1, -0.6) * UPRIGHT, strapOut = SHIELD_OUT },
	Bow = { hand = "Left", trail = nil, trailFrom = 0, accent = rgb(255, 225, 120), lights = {}, heavy = nil, arcs = {} },
	Crossbow = { hand = "Right", trail = nil, trailFrom = 0, accent = rgb(255, 225, 120), lights = {}, heavy = nil, arcs = {} },
	-- MLS LIBRARY PASS (2026-11-19): models are skins in WeaponKit.Swords; move sets in source-tools/LibraryAnims
	Halberd = { hand = "Right", trail = "Halberd", trailFrom = 0.7, accent = rgb(200, 220, 255), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Arc", roll = 90, dir = 1, scale = 1.25, slam = 0.8 }, Light2 = { kind = "Arc", roll = 8, dir = -1, scale = 1.45 },
			Light3 = { kind = "Thrust", scale = 1.45 }, Heavy = { kind = "Arc", roll = 70, dir = 1, scale = 1.6, slam = 1.2 }, Finisher = { kind = "Spin", scale = 1.6 } } },
	Pike = { hand = "Right", trail = "Pike", trailFrom = 0.8, accent = rgb(110, 200, 255), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Thrust", scale = 1.6 }, Light2 = { kind = "Thrust", scale = 1.6 }, Light3 = { kind = "Thrust", scale = 1.7 },
			Heavy = { kind = "Thrust", scale = 2.2 }, Finisher = { kind = "Thrust", scale = 1.9 } } },
	Hammer = { hand = "Right", trail = "Hammer", trailFrom = 0.8, accent = rgb(255, 190, 90), lights = { "Light1", "Light2", "Light3", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Arc", roll = 10, dir = 1, scale = 1.3 }, Light2 = { kind = "Arc", roll = 20, dir = -1, scale = 1.3 },
			Light3 = { kind = "Arc", roll = 90, dir = 1, scale = 1.3, slam = 1.2 }, Heavy = { kind = "Spin", scale = 1.5, slam = 1.4 }, Finisher = { kind = "Arc", roll = 90, dir = 1, scale = 1.7, slam = 1.9 } } },
	Staff = { hand = "Right", trail = "Staff", trailFrom = 0.5, accent = rgb(150, 255, 210), lights = { "Light1", "Light2", "Light3", "Light4", "Finisher" }, heavy = "Heavy",
		arcs = { Light1 = { kind = "Arc", roll = 0, dir = 1, scale = 1.1 }, Light2 = { kind = "Arc", roll = 0, dir = -1, scale = 1.1 }, Light3 = { kind = "Arc", roll = 70, dir = -1, scale = 1.1 },
			Light4 = { kind = "Arc", roll = 90, dir = 1, scale = 1.1, slam = 0.6 }, Heavy = { kind = "Arc", roll = 90, dir = 1, scale = 1.35, slam = 1.0 }, Finisher = { kind = "Spin", scale = 1.3 } } },
	Longbow = { hand = "Left", trail = nil, trailFrom = 0, accent = rgb(255, 200, 110), lights = {}, heavy = nil, arcs = {} },
	HandCrossbow = { hand = "Right", trail = nil, trailFrom = 0, accent = rgb(255, 225, 120), lights = {}, heavy = nil, arcs = {} },
	Repeater = { hand = "Right", trail = nil, trailFrom = 0, accent = rgb(255, 225, 120), lights = {}, heavy = nil, arcs = {} },
	HeavyCrossbow = { hand = "Right", trail = nil, trailFrom = 0, accent = rgb(255, 150, 80), lights = {}, heavy = nil, arcs = {} },
	ThrowingAxes = { hand = "Right", trail = "ThrowingAxes", trailFrom = 0.5, accent = rgb(255, 170, 90), lights = {}, heavy = nil, arcs = {} },
	Javelin = { hand = "Right", trail = "Javelin", trailFrom = 0.8, accent = rgb(255, 235, 150), lights = {}, heavy = nil, arcs = {} },
	-- the other two shields sit on the forearm like the Shield
	Buckler = { hand = "Left", trail = nil, trailFrom = 0, accent = rgb(150, 200, 255), lights = {}, heavy = nil, arcs = {},
		bone = "LeftLowerArm", boneOffset = CFrame.new(-0.22, -0.15, -0.4) * UPRIGHT, strapOut = SHIELD_OUT },
	TowerShield = { hand = "Left", trail = nil, trailFrom = 0, accent = rgb(150, 200, 255), lights = {}, heavy = nil, arcs = {},
		bone = "LeftLowerArm", boneOffset = CFrame.new(-0.25, -0.3, -0.6) * UPRIGHT, strapOut = SHIELD_OUT },
} :: { [string]: WeaponType }

-- Types that play another type's animations (same moves, other model and numbers). Animation folders are copied
-- from the source type (WeaponKit.Animations/<type>), so WeaponAnimator finds them under the new name.
WeaponConfig.AnimationsFrom = {
	Longbow = "Bow", HeavyCrossbow = "Crossbow", Buckler = "Shield", TowerShield = "Shield",
} :: { [string]: string }

-- Blend-in time per animation name (seconds). Anything not listed uses DEFAULT_FADE.
WeaponConfig.DEFAULT_FADE = 0.08
WeaponConfig.Fade = {
	Idle = 0.2, Equip = 0.05, BlockRaise = 0.05, BlockHold = 0.1, BlockHit = 0.03,
	AimHold = 0.1, Aim = 0.15, WindUpHold = 0.1, Release = 0.03, Fire = 0.03,
	-- (2026-11-21) combo moves blend in a little softer, so one swing flows into the next instead of snapping
	Light1 = 0.12, Light2 = 0.12, Light3 = 0.12, Light4 = 0.12, Finisher = 0.12, Heavy = 0.1,
} :: { [string]: number }

-- Animation markers every animation may fire (connect with WeaponAnimator:OnMarker):
--   Equip, TrailOn, TrailOff, Hit, Charge, BlockUp, Impact, Nock, DrawStart, FullDraw, Release, Fire,
--   ReloadStart, Cock, BoltIn, Ready, WindUp, Hit2, Hit3 (extra hits inside finishers), Leap, Step, Step2,
--   Jump, Land, Collapse, Down, Grab, Drink, Wrap, Done, Cheer

function WeaponConfig.Get(weaponType: string): WeaponType
	local t = WeaponConfig.Types[weaponType]
	if not t then error("[WeaponKit] unknown weapon type " .. weaponType, 2) end
	return t
end

return WeaponConfig
