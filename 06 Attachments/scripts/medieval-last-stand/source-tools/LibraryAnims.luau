--!nonstrict
-- LibraryAnims (EDIT-TIME DATA, 2026-11-19, MLS Library pass): move sets for the new weapon types. Same pose
-- language as SwordAnims (keys say where the WEAPON is: SW = { pos = right-hand grip, dir = where the tip points,
-- edge = which way the blade or hammer face looks }, in upper-torso space unless space = "root"; both arms are solved
-- to hold it, LegLayer.SwordPose / TwoHand). Ideas from PVP games, kept simple for kids:
--   Halberd  two hands, long reach: overhead chop, hooking backhand sweep, straight thrust; spin then chop; leaping
--            chop. Anticipation (a clear wind-up), a fast strike, a follow-through that settles.
--   Pike     two hands, a low forward stance like a spear wall: pokes at three heights; three-jab flurry; a long
--            charging lunge. Keep enemies away.
--   Hammer   two hands, slow and heavy: big side sweeps both ways, overhead slam; a jumping slam; a spinning slam.
--            Long wind-ups so the other player can see it coming.
--   Staff    two hands, fast: swings with both ends, rising strike, overhead; a three-hit spin; a vaulting slam.
--   Hand Crossbow  one hand (the shield stays on): aim, a small kick when it fires, cock it against the chest.
--   Repeater       two hands: short kick per bolt, a pump reload after the clip.
--   Javelin        carried over the shoulder; a big wind-up and a throw with a step (Release at 0.30 s).
--   Throwing Axes  an overhand throw (Release at 0.18 s).
-- Build() returns finished definitions: two-handed keys get the left hand solved onto the shaft (offset along the
-- weapon from the right hand, + = toward the head), attacks get legs (LegLayer.Attack) and keep an upper-body twin
-- "<name>Move".
local src = script.Parent
local L = require(src.LegLayer)

local A = {}
local defs = {}

local function K(t, p, e, reset) return { t = t, p = p, e = e, reset = reset } end
local function M(...)
	local out = {}
	for _, t in { ... } do for k, v in t do out[k] = v end end
	return out
end
local function D(type, name, opts, keys, marks, kind)
	table.insert(defs, { type = type, name = name, loop = opts.loop, prio = opts.prio, keys = keys, marks = marks, kind = kind or "custom" })
end
local HOLD = { loop = true, prio = "Idle" }
local ACT = { prio = "Action" }
local MOVE = { prio = "Movement" }
local LEGBEND = { RH = { 35 }, RK = { -60 }, RA = { 20 }, LH = { 35 }, LK = { -60 }, LA = { 20 } }
local LEGLAND = { RH = { 52 }, RK = { -88 }, RA = { 28 }, LH = { 52 }, LK = { -88 }, LA = { 28 } }
local LEGZERO = { RH = { 0 }, RK = { 0 }, RA = { 0 }, LH = { 0 }, LK = { 0 }, LA = { 0 } }

-- a key: upper torso turn, where the weapon is, and anything else (LT, HD, legs)
local function G(ut, pos, dir, edge, extra)
	local p = { UT = ut, SW = { pos = pos, dir = dir, edge = edge } }
	for k, v in extra or {} do p[k] = v end
	return p
end
-- the same weapon place with another body (copy of a key's SW)
local function same(key, ut, extra)
	return G(ut or key.UT, key.SW.pos, key.SW.dir, key.SW.edge, extra)
end
-- a key in the fighter's own space (one-handed ranged weapons)
local function R(pos, dir, edge, extra)
	local p = { SW = { space = "root", pos = pos, dir = dir, edge = edge or { 0, -1, 0 } } }
	for k, v in extra or {} do p[k] = v end
	return p
end
-- block keys for a shaft held across the body
local function blockSet(type, guard, hit)
	D(type, "BlockRaise", ACT, { K(0, guard), K(0.14, guard) }, { { 0.02, "BlockUp" } }, "two")
	D(type, "BlockHold", { loop = true, prio = "Action" }, { K(0, guard, "InOut"), K(0.8, guard, "InOut"), K(1.6, guard) }, nil, "two")
	D(type, "BlockHit", { prio = "Action2" }, { K(0, guard, "Lin"), K(0.05, hit), K(0.18, guard) }, { { 0, "Impact" } }, "two")
end

------------------------------------------------------------------------------------------------------
-- HALBERD (left hand 1.5 studs up the shaft)
------------------------------------------------------------------------------------------------------
local HB = G({ 0, -20, 0 }, { 0.55, -0.65, -0.35 }, { -0.25, 0.7, -0.67 }, { 0, 0.3, -1 })
local HB2 = G({ -2, -20, 0 }, { 0.55, -0.7, -0.35 }, { -0.25, 0.68, -0.69 }, { 0, 0.3, -1 })
D("Halberd", "Idle", HOLD, { K(0, HB, "InOut"), K(1.3, HB2, "InOut"), K(2.6, HB) }, nil, "two")
D("Halberd", "Equip", MOVE, {
	K(0, G({ 0, 15, 0 }, { 0.8, 0.2, 0.5 }, { 0.2, 0.9, 0.35 }, { 0, 0, -1 })),
	K(0.22, G({ 0, -25, 0 }, { 0.5, -0.3, -0.7 }, { -0.3, 0.6, -0.75 }, { 0, 0.3, -1 })),
	K(0.5, HB),
}, { { 0.02, "Equip" } }, "two")
D("Halberd", "Light1", ACT, { -- overhead chop
	K(0, HB),
	K(0.18, G({ 12, 15, 0 }, { 0.6, 0.55, 0.25 }, { -0.1, 0.85, 0.5 }, { 0, 1, 0 }, { HD = { -6, 0, 0 } })),
	K(0.30, G({ -16, -10, 0 }, { 0.3, -0.45, -1.0 }, { -0.05, -0.35, -0.94 }, { 0, -1, 0 }, { HD = { 10, 0, 0 } })),
	K(0.44, G({ -14, -12, 0 }, { 0.3, -0.55, -0.95 }, { -0.05, -0.45, -0.9 }, { 0, -1, 0 }, { HD = { 8, 0, 0 } })),
	K(0.66, same(HB, nil, { HD = { 0, 0, 0 } })),
}, { { 0.17, "TrailOn" }, { 0.28, "Hit" }, { 0.36, "TrailOff" } }, "attack2")
D("Halberd", "Light2", ACT, { -- hooking backhand sweep, right to left... then pulled back
	K(0, HB),
	K(0.18, G({ 0, 45, 0 }, { 0.9, -0.1, 0.1 }, { 0.75, 0.25, 0.6 }, { 1, 0, 0 })),
	K(0.30, G({ -4, -45, 0 }, { -0.2, -0.2, -1.2 }, { -0.8, 0.1, -0.6 }, { -1, 0, 0 })),
	K(0.44, G({ -2, -50, 0 }, { -0.6, -0.25, -0.8 }, { -0.95, 0.05, -0.3 }, { -1, 0, 0 })),
	K(0.66, HB),
}, { { 0.17, "TrailOn" }, { 0.28, "Hit" }, { 0.38, "TrailOff" } }, "attack2")
D("Halberd", "Light3", ACT, { -- straight thrust
	K(0, HB),
	K(0.14, G({ 4, -10, 0 }, { 0.65, -0.45, 0.35 }, { -0.1, 0.15, -0.98 }, { 0, 1, 0 })),
	K(0.27, G({ -10, -30, 0 }, { 0.3, -0.15, -1.35 }, { -0.05, 0.1, -1 }, { 0, 1, 0 }, { HD = { 4, 0, 0 } })),
	K(0.42, G({ -8, -28, 0 }, { 0.32, -0.2, -1.3 }, { -0.05, 0.08, -1 }, { 0, 1, 0 }, { HD = { 3, 0, 0 } })),
	K(0.70, same(HB, nil, { HD = { 0, 0, 0 } })),
}, { { 0.16, "TrailOn" }, { 0.26, "Hit" }, { 0.34, "TrailOff" } }, "attack2")
local HSPINP = { -0.2, -0.25, -1.3 }
local HSPIND = { -0.85, 0.05, -0.5 }
D("Halberd", "Finisher", ACT, { -- spin sweep, then a big overhead chop
	K(0, same(HB, nil, { LT = { 0, 0, 0, 0, 0, 0 } })),
	K(0.16, G({ 0, 35, 0 }, { 0.9, -0.1, 0.1 }, { 0.75, 0.25, 0.6 }, { 1, 0, 0 }, { LT = { 0, 40, 0, 0, -0.3, 0 } })),
	K(0.30, G({ 0, -10, 0 }, HSPINP, HSPIND, { -1, 0, 0 }, { LT = { 0, -120, 0, 0, -0.35, 0 } }), "Lin"),
	K(0.42, G({ 0, -10, 0 }, HSPINP, HSPIND, { -1, 0, 0 }, { LT = { 0, -300, 0, 0, -0.35, 0 } }), "Lin"),
	K(0.56, G({ 14, 10, 0 }, { 0.6, 0.6, 0.25 }, { -0.1, 0.85, 0.5 }, { 0, 1, 0 }, { LT = { 0, -360, 0, 0, -0.1, 0 }, HD = { -8, 0, 0 } })),
	K(0.72, G({ -20, -10, 0 }, { 0.3, -0.5, -1.05 }, { -0.05, -0.4, -0.92 }, { 0, -1, 0 }, { LT = { 0, -360, 0, 0, -0.45, -0.5 }, HD = { 12, 0, 0 } })),
	K(0.88, G({ -18, -12, 0 }, { 0.3, -0.6, -1.0 }, { -0.05, -0.5, -0.86 }, { 0, -1, 0 }, { LT = { 0, -360, 0, 0, -0.4, -0.45 }, HD = { 10, 0, 0 } })),
	K(1.15, same(HB, nil, { LT = { 0, -360, 0, 0, 0, 0 }, HD = { 0, 0, 0 } })),
}, { { 0.04, "Charge" }, { 0.16, "TrailOn" }, { 0.36, "Hit" }, { 0.70, "Hit2" }, { 0.8, "TrailOff" } }, "two")
D("Halberd", "Heavy", ACT, { -- leaping chop
	K(0, same(HB, nil, M({ LT = { 0, 0, 0, 0, 0, 0 }, HD = { 0, 0, 0 } }, LEGZERO))),
	K(0.26, G({ 14, 25, 0 }, { 0.7, 0.75, 0.45 }, { 0, 0.75, 0.66 }, { 0, 1, 0 }, M(LEGBEND, { LT = { 8, 0, 0, 0, -0.45, 0.2 }, HD = { -8, 0, 0 } }))),
	K(0.38, G({ 16, 10, 0 }, { 0.5, 1.0, 0.1 }, { 0, 0.95, 0.3 }, { 0, 1, 0 }, { LT = { -6, 0, 0, 0, 1.4, -0.6 }, HD = { -8, 0, 0 }, RH = { 40 }, RK = { -80 }, RA = { 0 }, LH = { 10 }, LK = { -50 }, LA = { 0 } }), "Lin"),
	K(0.50, G({ -26, -10, 0 }, { 0.3, -0.55, -1.1 }, { -0.05, -0.5, -0.86 }, { 0, -1, 0 }, M(LEGLAND, { LT = { -12, 0, 0, 0, -0.6, -1.0 }, HD = { 14, 0, 0 } }))),
	K(0.72, G({ -22, -10, 0 }, { 0.3, -0.6, -1.05 }, { -0.05, -0.55, -0.83 }, { 0, -1, 0 }, M(LEGLAND, { LT = { -10, 0, 0, 0, -0.55, -0.95 }, HD = { 10, 0, 0 } })), "InOut"),
	K(1.05, same(HB, nil, M({ LT = { 0, 0, 0, 0, 0, 0 }, HD = { 0, 0, 0 } }, LEGZERO))),
}, { { 0.04, "Charge" }, { 0.24, "Leap" }, { 0.40, "TrailOn" }, { 0.48, "Hit" }, { 0.56, "TrailOff" } }, "two")
blockSet("Halberd", G({ -6, 5, 0 }, { 0.75, 0.35, -0.85 }, { -0.97, 0.22, 0 }, { 0, 1, 0 }, { HD = { 6, -6, 0 } }),
	G({ 6, 3, 0 }, { 0.7, 0.3, -0.65 }, { -0.95, 0.28, 0.1 }, { 0, 1, 0 }, { HD = { -4, -6, 0 } }))

------------------------------------------------------------------------------------------------------
-- PIKE (left hand 1.8 studs up the shaft): a low, steady spear-wall stance
------------------------------------------------------------------------------------------------------
local PK = G({ 0, -25, 0 }, { 0.55, -0.5, 0.05 }, { -0.15, 0.18, -0.97 }, { 0, 1, 0 }, { HD = { 0, 15, 0 } })
local PK2 = G({ -2, -25, 0 }, { 0.55, -0.55, 0.05 }, { -0.15, 0.16, -0.97 }, { 0, 1, 0 }, { HD = { 0, 15, 0 } })
D("Pike", "Idle", HOLD, { K(0, PK, "InOut"), K(1.1, PK2, "InOut"), K(2.2, PK) }, nil, "two")
D("Pike", "Equip", MOVE, {
	K(0, G({ 0, 10, 0 }, { 0.7, -0.3, 0.3 }, { 0.1, 0.98, 0.1 }, { 0, 0, -1 })), -- upright, then lowered
	K(0.28, G({ -4, -20, 0 }, { 0.55, -0.4, 0 }, { -0.1, 0.45, -0.88 }, { 0, 1, 0 })),
	K(0.5, PK),
}, { { 0.02, "Equip" } }, "two")
local function poke(name, pull, hitPos, hitDir, hitAt, len, lean)
	D("Pike", name, ACT, {
		K(0, PK),
		K(hitAt * 0.5, G({ 2, -20, 0 }, pull, { -0.12, 0.2, -0.97 }, { 0, 1, 0 }, { HD = { 0, 15, 0 } })),
		K(hitAt, G({ lean, -32, 0 }, hitPos, hitDir, { 0, 1, 0 }, { HD = { 2, 20, 0 } })),
		K(hitAt + 0.12, G({ lean, -30, 0 }, hitPos, hitDir, { 0, 1, 0 }, { HD = { 2, 20, 0 } })),
		K(len, PK),
	}, { { hitAt * 0.6, "TrailOn" }, { hitAt, "Hit" }, { hitAt + 0.08, "TrailOff" } }, "attack2")
end
poke("Light1", { 0.65, -0.45, 0.55 }, { 0.25, -0.3, -1.25 }, { -0.05, 0.12, -0.99 }, 0.22, 0.56, -8)
poke("Light2", { 0.65, -0.3, 0.55 }, { 0.25, 0.05, -1.2 }, { -0.05, 0.32, -0.95 }, 0.22, 0.56, -4)
poke("Light3", { 0.7, -0.6, 0.6 }, { 0.2, -0.55, -1.35 }, { -0.05, -0.08, -1 }, 0.25, 0.60, -16)
local PIN = G({ 2, -20, 0 }, { 0.65, -0.45, 0.5 }, { -0.12, 0.18, -0.97 }, { 0, 1, 0 }, { HD = { 0, 15, 0 } })
local function pout(y) return G({ -10, -32, 0 }, { 0.25, y, -1.3 }, { -0.05, 0.12, -0.99 }, { 0, 1, 0 }, { HD = { 2, 20, 0 } }) end
D("Pike", "Finisher", ACT, { -- three quick jabs
	K(0, PK), K(0.12, PIN), K(0.24, pout(-0.25)), K(0.33, PIN), K(0.42, pout(0)), K(0.52, PIN), K(0.62, pout(-0.4)), K(0.76, pout(-0.4)), K(1.0, PK),
}, { { 0.18, "TrailOn" }, { 0.24, "Hit" }, { 0.42, "Hit2" }, { 0.62, "Hit3" }, { 0.7, "TrailOff" } }, "attack2")
D("Pike", "Heavy", ACT, { -- a long charging lunge
	K(0, PK),
	K(0.28, G({ 8, -10, 0 }, { 0.8, -0.35, 0.9 }, { -0.1, 0.2, -0.97 }, { 0, 1, 0 }, { HD = { -4, 10, 0 } })),
	K(0.36, G({ 9, -10, 0 }, { 0.82, -0.36, 0.92 }, { -0.1, 0.2, -0.97 }, { 0, 1, 0 }, { HD = { -4, 10, 0 } }), "Lin"),
	K(0.46, G({ -18, -35, 0 }, { 0.15, -0.3, -1.45 }, { -0.03, 0.1, -1 }, { 0, 1, 0 }, { HD = { 6, 25, 0 } })),
	K(0.70, G({ -16, -34, 0 }, { 0.17, -0.32, -1.4 }, { -0.03, 0.08, -1 }, { 0, 1, 0 }, { HD = { 5, 25, 0 } })),
	K(1.0, PK),
}, { { 0.04, "Charge" }, { 0.38, "TrailOn" }, { 0.46, "Hit" }, { 0.54, "TrailOff" } }, "heavy2")
blockSet("Pike", G({ -4, 0, 0 }, { 0.6, 0.2, -0.7 }, { -0.85, 0.5, -0.1 }, { 0, 1, 0 }, { HD = { 4, -4, 0 } }),
	G({ 6, 0, 0 }, { 0.55, 0.15, -0.55 }, { -0.85, 0.52, 0 }, { 0, 1, 0 }, { HD = { -4, -4, 0 } }))

------------------------------------------------------------------------------------------------------
-- HAMMER (grip near the end, left hand 0.8 up): slow and heavy, rests on the shoulder
------------------------------------------------------------------------------------------------------
local HM = G({ 0, -10, 0 }, { 0.55, -0.45, -0.55 }, { 0.15, 0.9, 0.4 }, { 0, 0, -1 })
local HM2 = G({ -2, -10, 0 }, { 0.55, -0.5, -0.55 }, { 0.15, 0.88, 0.45 }, { 0, 0, -1 })
D("Hammer", "Idle", HOLD, { K(0, HM, "InOut"), K(1.4, HM2, "InOut"), K(2.8, HM) }, nil, "two")
D("Hammer", "Equip", MOVE, {
	K(0, G({ 0, 10, 0 }, { 0.6, -0.9, -0.2 }, { 0.1, -0.2, -0.97 }, { 0, 1, 0 })), -- dragged up from the ground
	K(0.3, G({ -4, -10, 0 }, { 0.55, -0.3, -0.7 }, { 0.1, 0.8, -0.3 }, { 0, 0, -1 })),
	K(0.6, HM),
}, { { 0.02, "Equip" } }, "two")
D("Hammer", "Light1", ACT, { -- big sweep, right to left
	K(0, HM),
	K(0.26, G({ 4, 55, 0 }, { 0.9, 0.05, 0.4 }, { 0.6, 0.45, 0.65 }, { 0, 0, 1 })),
	K(0.40, G({ -6, -40, 0 }, { 0, -0.2, -1.1 }, { -0.65, 0.1, -0.75 }, { -1, 0, 0 })),
	K(0.58, G({ -4, -55, 0 }, { -0.5, -0.3, -0.85 }, { -0.9, -0.05, -0.4 }, { -1, 0, 0 })),
	K(0.88, HM),
}, { { 0.26, "TrailOn" }, { 0.38, "Hit" }, { 0.48, "TrailOff" } }, "attack2")
D("Hammer", "Light2", ACT, { -- backhand sweep, left to right
	K(0, HM),
	K(0.26, G({ 4, -55, 0 }, { -0.7, 0, -0.3 }, { -0.7, 0.45, 0.55 }, { 0, 0, 1 })),
	K(0.40, G({ -6, 40, 0 }, { 0.45, -0.2, -1.0 }, { 0.7, 0.05, -0.7 }, { 1, 0, 0 })),
	K(0.58, G({ -4, 52, 0 }, { 0.85, -0.25, -0.6 }, { 0.95, -0.05, -0.3 }, { 1, 0, 0 })),
	K(0.88, HM),
}, { { 0.26, "TrailOn" }, { 0.38, "Hit" }, { 0.48, "TrailOff" } }, "attack2")
D("Hammer", "Light3", ACT, { -- overhead slam
	K(0, HM),
	K(0.30, G({ 14, 0, 0 }, { 0.3, 1.25, 0.2 }, { 0, 0.55, 0.83 }, { 0, 1, 0 }, { HD = { -8, 0, 0 } })),
	K(0.46, G({ -26, 0, 0 }, { 0.2, -0.7, -1.1 }, { 0, -0.55, -0.83 }, { 0, -1, 0 }, { HD = { 12, 0, 0 } })),
	K(0.64, G({ -24, 0, 0 }, { 0.2, -0.75, -1.05 }, { 0, -0.6, -0.8 }, { 0, -1, 0 }, { HD = { 10, 0, 0 } })),
	K(0.95, same(HM, nil, { HD = { 0, 0, 0 } })),
}, { { 0.30, "TrailOn" }, { 0.44, "Hit" }, { 0.52, "TrailOff" } }, "attack2")
D("Hammer", "Finisher", ACT, { -- jumping slam
	K(0, same(HM, nil, M({ LT = { 0, 0, 0, 0, 0, 0 }, HD = { 0, 0, 0 } }, LEGZERO))),
	K(0.34, G({ 10, 10, 0 }, { 0.6, 0.1, 0.6 }, { 0.2, 0.3, 0.93 }, { 0, 1, 0 }, M(LEGBEND, { LT = { 8, 0, 0, 0, -0.5, 0.2 }, HD = { -6, 0, 0 } }))),
	K(0.56, G({ 18, 0, 0 }, { 0.3, 1.35, 0.15 }, { 0, 0.65, 0.76 }, { 0, 1, 0 }, { LT = { -4, 0, 0, 0, 1.6, -0.6 }, HD = { -10, 0, 0 }, RH = { 40 }, RK = { -80 }, RA = { 0 }, LH = { 10 }, LK = { -50 }, LA = { 0 } }), "Lin"),
	K(0.76, G({ -30, 0, 0 }, { 0.2, -0.75, -1.15 }, { 0, -0.6, -0.8 }, { 0, -1, 0 }, M(LEGLAND, { LT = { -14, 0, 0, 0, -0.65, -1.0 }, HD = { 14, 0, 0 } }))),
	K(1.0, G({ -28, 0, 0 }, { 0.2, -0.8, -1.1 }, { 0, -0.65, -0.76 }, { 0, -1, 0 }, M(LEGLAND, { LT = { -12, 0, 0, 0, -0.6, -0.95 }, HD = { 12, 0, 0 } })), "InOut"),
	K(1.4, same(HM, nil, M({ LT = { 0, 0, 0, 0, 0, 0 }, HD = { 0, 0, 0 } }, LEGZERO))),
}, { { 0.04, "Charge" }, { 0.36, "Leap" }, { 0.56, "TrailOn" }, { 0.74, "Hit" }, { 0.84, "TrailOff" } }, "two")
D("Hammer", "Heavy", ACT, { -- a spin with the hammer out, then down into the ground
	K(0, same(HM, nil, { LT = { 0, 0, 0, 0, 0, 0 } })),
	K(0.22, G({ 0, 40, 0 }, { 0.9, 0, 0.3 }, { 0.75, 0.3, 0.6 }, { 0, 0, 1 }, { LT = { 0, 30, 0, 0, -0.3, 0 } })),
	K(0.38, G({ 0, -10, 0 }, { -0.1, -0.1, -1.3 }, { -0.85, 0.15, -0.5 }, { -1, 0, 0 }, { LT = { 0, -150, 0, 0, -0.35, 0 } }), "Lin"),
	K(0.52, G({ 0, -10, 0 }, { -0.1, -0.1, -1.3 }, { -0.85, 0.15, -0.5 }, { -1, 0, 0 }, { LT = { 0, -330, 0, 0, -0.35, 0 } }), "Lin"),
	K(0.64, G({ -26, 0, 0 }, { 0.2, -0.75, -1.1 }, { 0, -0.6, -0.8 }, { 0, -1, 0 }, { LT = { -8, -360, 0, 0, -0.55, -0.4 }, HD = { 12, 0, 0 } })),
	K(0.88, G({ -24, 0, 0 }, { 0.2, -0.8, -1.05 }, { 0, -0.62, -0.78 }, { 0, -1, 0 }, { LT = { -6, -360, 0, 0, -0.5, -0.35 }, HD = { 10, 0, 0 } })),
	K(1.25, same(HM, nil, { LT = { 0, -360, 0, 0, 0, 0 }, HD = { 0, 0, 0 } })),
}, { { 0.04, "Charge" }, { 0.22, "TrailOn" }, { 0.62, "Hit" }, { 0.7, "TrailOff" } }, "two")
blockSet("Hammer", G({ -6, 5, 0 }, { 0.65, 0.25, -0.85 }, { -0.95, 0.3, 0 }, { 0, 1, 0 }, { HD = { 6, -6, 0 } }),
	G({ 6, 3, 0 }, { 0.6, 0.2, -0.65 }, { -0.93, 0.35, 0.1 }, { 0, 1, 0 }, { HD = { -4, -6, 0 } }))

------------------------------------------------------------------------------------------------------
-- STAFF (left hand 1.7 up): fast, both ends hit
------------------------------------------------------------------------------------------------------
local ST = G({ 0, -15, 0 }, { 0.6, -0.35, -0.5 }, { -0.85, 0.42, -0.3 }, { 0, 1, 0 })
local ST2 = G({ -2, -15, 0 }, { 0.6, -0.4, -0.5 }, { -0.85, 0.4, -0.33 }, { 0, 1, 0 })
D("Staff", "Idle", HOLD, { K(0, ST, "InOut"), K(1.0, ST2, "InOut"), K(2.0, ST) }, nil, "two")
D("Staff", "Equip", MOVE, {
	K(0, G({ 0, 20, 0 }, { 0.7, 0.2, 0.3 }, { -0.2, 0.95, 0.2 }, { 0, 0, -1 })),
	K(0.16, G({ 0, -30, 0 }, { 0.3, -0.2, -0.9 }, { -0.95, 0.1, -0.3 }, { 0, 1, 0 })), -- a twirl
	K(0.36, ST),
}, { { 0.02, "Equip" }, { 0.04, "TrailOn" }, { 0.26, "TrailOff" } }, "two")
D("Staff", "Light1", ACT, {
	K(0, ST),
	K(0.08, G({ 0, 40, 0 }, { 0.9, -0.1, 0 }, { 0.6, 0.3, 0.75 }, { 0, 1, 0 })),
	K(0.16, G({ -4, -40, 0 }, { -0.1, -0.15, -1.1 }, { -0.85, 0.2, -0.5 }, { 0, 1, 0 })),
	K(0.26, G({ -2, -45, 0 }, { -0.45, -0.2, -0.85 }, { -0.95, 0.15, -0.25 }, { 0, 1, 0 })),
	K(0.40, ST),
}, { { 0.07, "TrailOn" }, { 0.15, "Hit" }, { 0.21, "TrailOff" } }, "attack2")
D("Staff", "Light2", ACT, {
	K(0, ST),
	K(0.08, G({ 0, -40, 0 }, { -0.4, -0.1, -0.5 }, { -0.7, 0.35, 0.6 }, { 0, 1, 0 })),
	K(0.16, G({ -4, 40, 0 }, { 0.6, -0.15, -1.0 }, { 0.8, 0.2, -0.55 }, { 0, 1, 0 })),
	K(0.26, G({ -2, 45, 0 }, { 0.85, -0.2, -0.7 }, { 0.95, 0.15, -0.25 }, { 0, 1, 0 })),
	K(0.40, ST),
}, { { 0.07, "TrailOn" }, { 0.15, "Hit" }, { 0.21, "TrailOff" } }, "attack2")
D("Staff", "Light3", ACT, { -- the bottom end swings up
	K(0, ST),
	K(0.09, G({ 6, 20, 0 }, { 0.5, 0.4, -0.3 }, { 0.1, 0.95, 0.3 }, { 0, 0, -1 })),
	K(0.17, G({ -8, -20, 0 }, { 0.4, 0.1, -0.9 }, { 0.1, 0.7, 0.7 }, { 0, 0, -1 }, { HD = { -6, 0, 0 } })),
	K(0.27, G({ -6, -22, 0 }, { 0.4, 0.2, -0.85 }, { 0.1, 0.8, 0.6 }, { 0, 0, -1 }, { HD = { -4, 0, 0 } })),
	K(0.42, same(ST, nil, { HD = { 0, 0, 0 } })),
}, { { 0.08, "TrailOn" }, { 0.16, "Hit" }, { 0.22, "TrailOff" } }, "attack2")
D("Staff", "Light4", ACT, { -- overhead strike
	K(0, ST),
	K(0.09, G({ 12, 0, 0 }, { 0.4, 1.0, 0.1 }, { -0.1, 0.6, 0.8 }, { 0, 1, 0 }, { HD = { -8, 0, 0 } })),
	K(0.17, G({ -18, 0, 0 }, { 0.3, -0.3, -1.0 }, { -0.1, -0.3, -0.95 }, { 0, -1, 0 }, { HD = { 10, 0, 0 } })),
	K(0.27, G({ -16, 0, 0 }, { 0.3, -0.35, -0.95 }, { -0.1, -0.35, -0.93 }, { 0, -1, 0 }, { HD = { 8, 0, 0 } })),
	K(0.42, same(ST, nil, { HD = { 0, 0, 0 } })),
}, { { 0.08, "TrailOn" }, { 0.16, "Hit" }, { 0.22, "TrailOff" } }, "attack2")
local SSP = { -0.1, -0.1, -1.15 }
local SSD = { -0.9, 0.2, -0.4 }
D("Staff", "Finisher", ACT, { -- three-hit spin
	K(0, same(ST, nil, { LT = { 0, 0, 0, 0, 0, 0 } })),
	K(0.12, G({ 0, 30, 0 }, { 0.9, -0.1, 0 }, { 0.6, 0.3, 0.75 }, { 0, 1, 0 }, { LT = { 0, 30, 0, 0, -0.25, 0 } })),
	K(0.32, G({ 0, -10, 0 }, SSP, SSD, { 0, 1, 0 }, { LT = { 0, -240, 0, 0, -0.3, 0 } }), "Lin"),
	K(0.52, G({ 0, -10, 0 }, SSP, SSD, { 0, 1, 0 }, { LT = { 0, -480, 0, 0, -0.3, 0 } }), "Lin"),
	K(0.70, G({ 0, -10, 0 }, SSP, SSD, { 0, 1, 0 }, { LT = { 0, -720, 0, 0, -0.3, 0 } }), "Lin"),
	K(0.95, same(ST, nil, { LT = { 0, -720, 0, 0, 0, 0 } })),
}, { { 0.12, "TrailOn" }, { 0.22, "Hit" }, { 0.42, "Hit2" }, { 0.62, "Hit3" }, { 0.72, "TrailOff" } }, "two")
D("Staff", "Heavy", ACT, { -- vault up on the staff and slam it down
	K(0, same(ST, nil, M({ LT = { 0, 0, 0, 0, 0, 0 }, HD = { 0, 0, 0 } }, LEGZERO))),
	K(0.18, G({ 10, 0, 0 }, { 0.4, -0.6, -0.6 }, { 0, -0.7, -0.7 }, { 0, 0, -1 }, M(LEGBEND, { LT = { 6, 0, 0, 0, -0.4, 0 } }))),
	K(0.30, G({ 16, 0, 0 }, { 0.35, 1.1, 0.05 }, { -0.05, 0.6, 0.8 }, { 0, 1, 0 }, { LT = { -8, 0, 0, 0, 1.3, -0.5 }, HD = { -8, 0, 0 }, RH = { 40 }, RK = { -80 }, RA = { 0 }, LH = { 10 }, LK = { -50 }, LA = { 0 } }), "Lin"),
	K(0.42, G({ -24, 0, 0 }, { 0.3, -0.45, -1.05 }, { -0.05, -0.45, -0.9 }, { 0, -1, 0 }, M(LEGLAND, { LT = { -12, 0, 0, 0, -0.55, -0.8 }, HD = { 12, 0, 0 } }))),
	K(0.62, G({ -20, 0, 0 }, { 0.3, -0.5, -1.0 }, { -0.05, -0.5, -0.86 }, { 0, -1, 0 }, M(LEGLAND, { LT = { -10, 0, 0, 0, -0.5, -0.75 }, HD = { 10, 0, 0 } })), "InOut"),
	K(0.9, same(ST, nil, M({ LT = { 0, 0, 0, 0, 0, 0 }, HD = { 0, 0, 0 } }, LEGZERO))),
}, { { 0.04, "Charge" }, { 0.16, "Leap" }, { 0.32, "TrailOn" }, { 0.40, "Hit" }, { 0.48, "TrailOff" } }, "two")
blockSet("Staff", G({ -6, 5, 0 }, { 0.8, 0.3, -0.75 }, { -1, 0.1, 0 }, { 0, 1, 0 }, { HD = { 6, -6, 0 } }),
	G({ 6, 3, 0 }, { 0.75, 0.25, -0.6 }, { -0.98, 0.15, 0.1 }, { 0, 1, 0 }, { HD = { -4, -6, 0 } }))

------------------------------------------------------------------------------------------------------
-- HAND CROSSBOW (one hand: the left arm stays free for the shield)
------------------------------------------------------------------------------------------------------
local FREE = { LS = { 10, 0, -12 }, LE = { 25 } }
local HC = R({ 0.85, 0.95, -1.35 }, { -0.05, 0.02, -1 }, nil, M(FREE, { UT = { 0, -10, 0 } }))
local HC2 = R({ 0.85, 0.9, -1.35 }, { -0.05, 0, -1 }, nil, M(FREE, { UT = { 0, -10, 0 } }))
D("HandCrossbow", "Idle", HOLD, { K(0, HC, "InOut"), K(1.0, HC2, "InOut"), K(2.0, HC) })
D("HandCrossbow", "Equip", MOVE, {
	K(0, R({ 1.1, -0.2, -0.3 }, { 0, -0.9, -0.4 }, nil, FREE)),
	K(0.25, HC),
}, { { 0.02, "Equip" } })
D("HandCrossbow", "Aim", ACT, { K(0, HC), K(0.1, HC) })
D("HandCrossbow", "Fire", ACT, {
	K(0, HC),
	K(0.04, R({ 0.85, 1.05, -1.2 }, { -0.05, 0.35, -0.94 }, nil, M(FREE, { UT = { 4, -10, 0 } }))),
	K(0.2, HC),
}, { { 0, "Fire" } })
D("HandCrossbow", "Reload", ACT, {
	K(0, HC),
	K(0.2, R({ 0.4, 0.75, -0.8 }, { -0.4, 0.55, -0.73 }, nil, { UT = { 0, 10, 0 }, LS = { 70, -45, 0 }, LE = { 80 } })),
	K(0.4, R({ 0.4, 0.7, -0.85 }, { -0.4, 0.5, -0.76 }, nil, { UT = { 0, 10, 0 }, LS = { 55, -30, 0 }, LE = { 110 } })), -- pull the string back
	K(0.6, HC),
}, { { 0.18, "ReloadStart" }, { 0.4, "Cock" }, { 0.58, "Ready" } })

------------------------------------------------------------------------------------------------------
-- REPEATER (two hands: left hand 0.9 forward on the stock)
------------------------------------------------------------------------------------------------------
local RP = G({ 0, -10, 0 }, { 0.45, 0.15, -0.75 }, { -0.05, 0.05, -1 }, { 0, -1, 0 })
local RP2 = G({ -1, -10, 0 }, { 0.45, 0.1, -0.75 }, { -0.05, 0.03, -1 }, { 0, -1, 0 })
D("Repeater", "Idle", HOLD, { K(0, RP, "InOut"), K(1.0, RP2, "InOut"), K(2.0, RP) }, nil, "two")
D("Repeater", "Equip", MOVE, {
	K(0, G({ 0, 10, 0 }, { 0.6, -0.4, -0.3 }, { 0, -0.6, -0.8 }, { 0, -1, 0 })),
	K(0.3, RP),
}, { { 0.02, "Equip" } }, "two")
D("Repeater", "Aim", ACT, { K(0, RP), K(0.1, RP) }, nil, "two")
D("Repeater", "Fire", ACT, {
	K(0, RP),
	K(0.04, G({ 3, -10, 0 }, { 0.45, 0.22, -0.6 }, { -0.05, 0.22, -0.97 }, { 0, -1, 0 })),
	K(0.16, RP),
}, { { 0, "Fire" } }, "two")
D("Repeater", "Reload", ACT, { -- tip it up and work the lever twice
	K(0, RP),
	K(0.25, G({ 0, 10, 0 }, { 0.4, 0.3, -0.55 }, { -0.2, 0.6, -0.77 }, { 0, -1, 0 })),
	K(0.55, G({ 0, 12, 0 }, { 0.4, 0.15, -0.35 }, { -0.2, 0.6, -0.77 }, { 0, -1, 0 })),
	K(0.85, G({ 0, 10, 0 }, { 0.4, 0.3, -0.55 }, { -0.2, 0.6, -0.77 }, { 0, -1, 0 })),
	K(1.15, G({ 0, 12, 0 }, { 0.4, 0.15, -0.35 }, { -0.2, 0.6, -0.77 }, { 0, -1, 0 })),
	K(1.5, RP),
}, { { 0.2, "ReloadStart" }, { 0.55, "Cock" }, { 1.15, "Cock" }, { 1.45, "Ready" } }, "two")

------------------------------------------------------------------------------------------------------
-- JAVELIN (one hand, carried over the shoulder)
------------------------------------------------------------------------------------------------------
local BAL = { LS = { 40, 0, -15 }, LE = { 30 } }
local JV = R({ 0.95, 1.55, -0.15 }, { -0.05, 0.25, -0.97 }, nil, M(BAL, { UT = { 0, 10, 0 } }))
local JV2 = R({ 0.95, 1.5, -0.15 }, { -0.05, 0.23, -0.97 }, nil, M(BAL, { UT = { 0, 10, 0 } }))
D("Javelin", "Idle", HOLD, { K(0, JV, "InOut"), K(1.1, JV2, "InOut"), K(2.2, JV) })
D("Javelin", "Equip", MOVE, {
	K(0, R({ 1.1, 0, -0.5 }, { 0, 0.9, -0.4 }, nil, BAL)),
	K(0.3, JV),
}, { { 0.02, "Equip" } })
D("Javelin", "Throw", ACT, {
	K(0, JV),
	K(0.2, R({ 1.15, 1.7, 0.75 }, { -0.05, 0.35, -0.94 }, nil, { UT = { 4, 40, 0 }, LS = { 80, 0, -10 }, LE = { 10 }, HD = { 0, -25, 0 } })), -- aim with the free hand
	K(0.30, R({ 0.55, 1.65, -1.4 }, { -0.05, 0.05, -1 }, nil, { UT = { -10, -35, 0 }, LS = { 10, 0, -40 }, LE = { 30 }, HD = { 0, 20, 0 } })),
	K(0.46, R({ 0.2, 0.7, -1.2 }, { -0.1, -0.4, -0.9 }, nil, { UT = { -16, -40, 0 }, LS = { -10, 0, -35 }, LE = { 30 }, HD = { 0, 25, 0 } })),
	K(0.8, JV),
}, { { 0.18, "WindUp" }, { 0.30, "Release" } }, "attack")

------------------------------------------------------------------------------------------------------
-- THROWING AXES (one hand, overhand throw)
------------------------------------------------------------------------------------------------------
local TA = R({ 1.0, 0.35, -0.65 }, { 0, 0.6, -0.8 }, { 0, 0, -1 }, M(BAL, { UT = { 0, -5, 0 } }))
local TA2 = R({ 1.0, 0.3, -0.65 }, { 0, 0.58, -0.81 }, { 0, 0, -1 }, M(BAL, { UT = { 0, -5, 0 } }))
D("ThrowingAxes", "Idle", HOLD, { K(0, TA, "InOut"), K(1.0, TA2, "InOut"), K(2.0, TA) })
D("ThrowingAxes", "Equip", MOVE, { K(0, R({ 1.1, -0.2, -0.3 }, { 0, -0.6, -0.8 }, { 0, 0, -1 }, BAL)), K(0.25, TA) }, { { 0.02, "Equip" } })
D("ThrowingAxes", "Throw", ACT, {
	K(0, TA),
	K(0.11, R({ 1.0, 1.9, 0.4 }, { 0, 0.7, 0.7 }, { 0, 1, 0 }, { UT = { 6, 30, 0 }, LS = { 70, 0, -10 }, LE = { 10 } })),
	K(0.19, R({ 0.6, 1.2, -1.3 }, { 0, -0.3, -0.95 }, { 0, -1, 0 }, { UT = { -12, -30, 0 }, LS = { 10, 0, -35 }, LE = { 30 } })),
	K(0.32, R({ 0.4, 0.6, -1.0 }, { 0, -0.7, -0.7 }, { 0, -1, 0 }, { UT = { -14, -32, 0 }, LS = { 0, 0, -30 }, LE = { 30 } })),
	K(0.6, TA),
}, { { 0.1, "WindUp" }, { 0.18, "Release" } }, "attack")

------------------------------------------------------------------------------------------------------
-- left hand spacing up the shaft: tried -1.0 .. 1.8 on every key; wider spacings left the left hand short of the
-- shaft on forward strikes (arm length), these keep the worst miss near 0.3 stud
A.TWO_HANDED = { Halberd = 0.35, Pike = 0.35, Hammer = 0.3, Staff = 0.3, Repeater = 0.6 }
-- the blade faces where the key says (the halberd's chop first landed with the axe blade sideways): the edge counts
-- more than the sword sets' 0.35 for weapons with one cutting side (halberd, and the hammer's Battle Axe skin)
A.EDGE_WEIGHT = { Halberd = 1.5, Hammer = 1.2 }

local function copyDef(def, name)
	local keys = {}
	for _, k in def.keys do
		local p = {}
		for j, v in k.p do p[j] = if j == "SW" then v else table.clone(v) end
		table.insert(keys, { t = k.t, p = p, e = k.e, reset = k.reset })
	end
	return { type = def.type, name = name or def.name, loop = def.loop, prio = def.prio, keys = keys, marks = def.marks }
end

-- Finished definitions, and the worst grip / two-hand / foot errors for checking.
function A.Build()
	local out = {}
	local worstGrip, worstHand, worstFoot = 0, 0, 0
	local bad = {}
	for _, def in defs do
		local d = copyDef(def)
		local offset = A.TWO_HANDED[d.type]
		local seed
		for _, k in d.keys do
			local sw = k.p.SW
			k.p.SW = nil
			if sw and A.EDGE_WEIGHT[d.type] then
				sw = table.clone(sw)
				sw.edgeWeight = A.EDGE_WEIGHT[d.type]
			end
			if sw then
				local posErr, handErr
				posErr, handErr, seed = L.SwordPose(k.p, sw, offset, seed)
				worstGrip = math.max(worstGrip, posErr)
				worstHand = math.max(worstHand, handErr)
				if posErr > 0.2 or handErr > 0.2 then
					table.insert(bad, string.format("%s/%s t=%.2f grip %.2f hand %.2f", d.type, d.name, k.t, posErr, handErr))
				end
			end
		end
		if def.kind == "attack" or def.kind == "heavy" or def.kind == "attack2" or def.kind == "heavy2" then
			local heavy = def.kind == "heavy" or def.kind == "heavy2"
			local full, err = L.Attack(d, { heavy = heavy })
			worstFoot = math.max(worstFoot, err)
			table.insert(out, full)
			table.insert(out, copyDef(d, d.name .. "Move"))
		else
			table.insert(out, d)
		end
	end
	return out, worstGrip, worstHand, worstFoot, bad
end

-- Hit times per attack (from the markers), for Config.Weapons.
function A.HitTimes()
	local out = {}
	for _, def in defs do
		local hits = {}
		for _, m in def.marks or {} do
			if m[2]:match("^Hit") then table.insert(hits, m[1]) end
		end
		table.sort(hits)
		out[def.type .. "/" .. def.name] = { hits = hits, length = def.keys[#def.keys].t }
	end
	return out
end

return A
