--!nonstrict
-- AnimPass3 (EDIT-TIME DATA, 2026-11-19): the animations rebuilt so the legs work with the body.
-- Returns { defs = {...}, moveVariants = { "Sword/Light1", ... } }.
--   * Movement Walk, Run, CrouchWalk: foot-path cycles (LegLayer.Cycle), 16 keys, planted feet, heel strike and
--     toe off, pelvis bob/sway/twist, arms against the legs.
--   * Melee Light1-3 and Heavy of Sword, Axe, Spear, Mace, Dagger, and the shield Bash: the same upper body as
--     before plus hips and legs (LegLayer.Attack): wind-up stance, lunge step into the hit, back to standing.
--     The old upper-body versions stay as "<name>Move" (same uploaded ids): WeaponAnimator plays those while the
--     fighter is moving, so attacking on the run never freezes the legs.
--   * Shield: strapped to the forearm now (WeaponConfig bone), so new arm poses: guard low in front, block high in
--     front of the chest and face (angles solved on the rig so the shield face really points forward).
local src = script.Parent
local L = require(src.LegLayer)
local D = require(src.AnimDefs)

local out = {}
local moveVariants = {}

local function K(t, p, e, reset) return { t = t, p = p, e = e, reset = reset } end

-- MOVEMENT ------------------------------------------------------------------------------------------
table.insert(out, (L.Cycle("Movement", "Walk", {
	len = 0.78, stride = 1.1, lift = 0.5, bob = 0.08, lean = 4, twist = 9, sway = 3, drop = 0.16,
	arm = 30, elbow = 16, heel = 14, toeOff = 28, stanceFrac = 0.6, footOut = 5, keys = 16,
})))
table.insert(out, (L.Cycle("Movement", "Run", {
	len = 0.56, stride = 1.55, lift = 0.95, bob = 0.13, lean = 12, twist = 13, sway = 2, drop = 0.3,
	arm = 52, elbow = 82, heel = 8, toeOff = 38, stanceFrac = 0.42, footOut = 3, keys = 16,
})))
table.insert(out, (L.Cycle("Movement", "CrouchWalk", {
	len = 0.9, stride = 0.85, lift = 0.32, bob = 0.04, lean = 16, twist = 7, sway = 2, drop = 0.78,
	arm = 14, elbow = 40, heel = 8, toeOff = 20, stanceFrac = 0.62, footOut = 8, width = 0.12, keys = 16,
})))

-- SHIELD (left forearm) -------------------------------------------------------------------------------
local GUARD = { LS = { -14, -70, 20 }, LE = { 139 }, LW = { 0 } }
local GUARD2 = { LS = { -12, -70, 20 }, LE = { 135 }, LW = { 0 } }
local BLOCK = { UT = { -6, 12, 0 }, HD = { 6, -8, 0 }, LS = { 64, -121, -41 }, LE = { 14 }, LW = { 0 } }
local BLOCK2 = { UT = { -7, 12, 0 }, HD = { 6, -8, 0 }, LS = { 61, -120, -41 }, LE = { 18 }, LW = { 0 } }
local BLOCKBACK = { UT = { 6, 10, 0 }, HD = { -4, -8, 0 }, LS = { 52, -116, -40 }, LE = { 30 }, LW = { 0 } }
local MID = { UT = { -3, 6, 0 }, LS = { 30, -95, -10 }, LE = { 80 }, LW = { 0 } }
local function S(name, opts, keys, marks)
	table.insert(out, { type = "Shield", name = name, loop = opts.loop, prio = opts.prio, keys = keys, marks = marks })
end
S("Idle", { loop = true, prio = "Idle" }, { K(0, GUARD, "InOut"), K(1.1, GUARD2, "InOut"), K(2.2, GUARD) })
S("Equip", { prio = "Movement" }, {
	K(0, { LS = { 0, 0, -10 }, LE = { 10 }, LW = { 0 } }),
	K(0.16, { LS = { 10, -50, 10 }, LE = { 110 }, LW = { 0 } }),
	K(0.34, GUARD, nil, true),
}, { { 0.02, "Equip" } })
S("BlockRaise", { prio = "Action" }, { K(0, GUARD), K(0.07, MID), K(0.15, BLOCK) }, { { 0.02, "BlockUp" } })
S("BlockHold", { loop = true, prio = "Action" }, { K(0, BLOCK, "InOut"), K(0.8, BLOCK2, "InOut"), K(1.6, BLOCK) })
S("BlockHit", { prio = "Action2" }, {
	K(0, BLOCK, "Lin"), K(0.05, BLOCKBACK), K(0.16, BLOCK2), K(0.32, BLOCK),
}, { { 0, "Impact" } })
local bash = {
	type = "Shield", name = "Bash", prio = "Action",
	keys = {
		K(0, GUARD),
		K(0.10, { UT = { 2, 28, 0 }, LS = { 10, -60, 10 }, LE = { 120 }, LW = { 0 } }, "Lin"),
		K(0.20, { UT = { -12, -26, 0 }, HD = { 6, 10, 0 }, LS = { 78, -121, -41 }, LE = { 6 }, LW = { 0 } }),
		K(0.30, { UT = { -10, -20, 0 }, LS = { 72, -121, -41 }, LE = { 12 } }),
		K(0.46, GUARD, nil, true),
	},
	marks = { { 0.18, "Hit" } },
}
table.insert(out, (L.Attack(bash, {})))
-- the old Bash was posed for the shield in the hand, so the moving version is the new upper body as "BashMove"
local bashMove = table.clone(bash)
bashMove.name = "BashMove"
table.insert(out, bashMove)

-- MELEE ATTACKS: same arms, legs added ----------------------------------------------------------------
local MELEE = { Sword = true, Axe = true, Spear = true, Mace = true, Dagger = true }
local ATTACKS = { Light1 = true, Light2 = true, Light3 = true, Heavy = true }
for _, def in D do
	if MELEE[def.type] and ATTACKS[def.name] then
		local full = L.Attack(def, { heavy = def.name == "Heavy" })
		table.insert(out, full)
		table.insert(moveVariants, def.type .. "/" .. def.name)
	end
end

return { defs = out, moveVariants = moveVariants }
