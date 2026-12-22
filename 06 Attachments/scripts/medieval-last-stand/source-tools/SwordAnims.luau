--!nonstrict
-- SwordAnims (EDIT-TIME DATA, 2026-11-19): a move set for every new sword type. Ideas from PVP sword games
-- (light / medium / heavy classes, katana draw-cuts, rapier fencing thrusts, slow overhead heavies, three hits then
-- a big finisher, mixing slash directions). Same pose language as AnimDefs (degrees; arm x>0 raises forward,
-- y>0 turns to the character's left; UT x<0 leans forward; LT may carry a position).
--   Katana      low guard, four fast cuts (flat, backhand, rising, diagonal), whirl finisher, crouched draw-cut dash
--   Rapier      side-on fencing stance, back hand up; thrusts (mid, high, low lunge, flick), flurry, long lunge
--   Cleaver     rests on the shoulder; overhead chop, flat hack, uppercut; leaping chop; spinning execution chop
--   Greatsword  two hands; huge flat sweeps both ways, overhead slam; double spin; rising launcher; blade block
--   Scythe      two hands; low reap, rising sweep, hook and pull; double spin reap; leaping slam; haft block
-- Build() returns the finished definitions: two-handed keys get the left hand solved onto the hilt
-- (LegLayer.TwoHand), attacks get legs (LegLayer.Attack) and keep their upper-body twin as "<name>Move".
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
-- kind: "attack" (gets legs + a Move twin), "heavy" (same, deeper lunge), "custom" (full body as written), "hold"
local function D(type, name, opts, keys, marks, kind)
	table.insert(defs, { type = type, name = name, loop = opts.loop, prio = opts.prio, keys = keys, marks = marks, kind = kind or "custom" })
end
local HOLD = { loop = true, prio = "Idle" }
local ACT = { prio = "Action" }
local MOVE = { prio = "Movement" }
local LEGBEND = { RH = { 35 }, RK = { -60 }, RA = { 20 }, LH = { 35 }, LK = { -60 }, LA = { 20 } }
local LEGLAND = { RH = { 52 }, RK = { -88 }, RA = { 28 }, LH = { 52 }, LK = { -88 }, LA = { 28 } }
local LEGZERO = { RH = { 0 }, RK = { 0 }, RA = { 0 }, LH = { 0 }, LK = { 0 }, LA = { 0 } }

------------------------------------------------------------------------------------------------------
-- KATANA: fast and sharp. One hand (a shield still fits), the free hand guides each cut.
------------------------------------------------------------------------------------------------------
-- the guard is placed with SW (fighter space): blade forward and up, across the body
local KT = { UT = { 0, -8, 0 }, LS = { 8, 0, -10 }, LE = { 25 }, SW = { space = "root", pos = { 0.75, 0.35, -1.25 }, dir = { -0.3, 0.5, -0.8 }, edge = { 0, 0, -1 } } }
local KT2 = M(KT, { SW = { space = "root", pos = { 0.75, 0.3, -1.25 }, dir = { -0.3, 0.48, -0.82 }, edge = { 0, 0, -1 } } })
D("Katana", "Idle", HOLD, { K(0, KT, "InOut"), K(0.9, KT2, "InOut"), K(1.8, KT) })
D("Katana", "Equip", MOVE, {
	K(0, { UT = { 0, 30, 0 }, RS = { 15, 70, 0 }, RE = { 100 }, RW = { -20 }, LS = { 20, 40, -10 }, LE = { 80 } }),
	K(0.12, { UT = { 0, -20, 0 }, RS = { 85, -60, 0 }, RE = { 8, 90, 0 }, RW = { -70 }, LS = { -10, 0, -25 }, LE = { 20 } }, "Lin"),
	K(0.36, KT, nil, true),
}, { { 0.02, "Equip" }, { 0.04, "TrailOn" }, { 0.2, "TrailOff" } })
D("Katana", "Light1", ACT, {
	K(0, KT),
	K(0.07, { UT = { 0, 30, 0 }, RS = { 80, 65, 0 }, RE = { 55, 90, 0 }, RW = { 25 }, LS = { 10, 0, -20 }, LE = { 30 } }, "Lin"),
	K(0.15, { UT = { 0, -30, 0 }, RS = { 82, -55, 0 }, RE = { 8, 90, 0 }, RW = { -70 }, LS = { 20, 0, -30 }, LE = { 40 } }),
	K(0.24, { UT = { 0, -24, 0 }, RS = { 78, -60, 0 }, RE = { 16, 90, 0 }, RW = { -62 } }),
	K(0.36, KT, nil, true),
}, { { 0.06, "TrailOn" }, { 0.12, "Hit" }, { 0.19, "TrailOff" } }, "attack")
D("Katana", "Light2", ACT, {
	K(0, KT),
	K(0.07, { UT = { 0, -34, 0 }, RS = { 80, -60, 0 }, RE = { 20, 90, 0 }, RW = { -75 }, LS = { 20, 0, -30 }, LE = { 40 } }, "Lin"),
	K(0.15, { UT = { 0, 32, 0 }, RS = { 82, 62, 0 }, RE = { 50, 90, 0 }, RW = { 15 }, LS = { -10, 0, -20 }, LE = { 25 } }),
	K(0.24, { UT = { 0, 26, 0 }, RS = { 78, 66, 0 }, RE = { 58, 90, 0 }, RW = { 20 } }),
	K(0.36, KT, nil, true),
}, { { 0.06, "TrailOn" }, { 0.12, "Hit" }, { 0.19, "TrailOff" } }, "attack")
D("Katana", "Light3", ACT, {
	K(0, KT),
	K(0.08, { UT = { 8, 25, 0 }, RS = { -15, 40, 10 }, RE = { 30 }, RW = { -60 }, LS = { 10, 0, -25 }, LE = { 30 } }, "Lin"),
	K(0.16, { UT = { -6, -25, 0 }, HD = { -6, 0, 0 }, RS = { 165, -30, 25 }, RE = { 20 }, RW = { -20 }, LS = { -20, 0, -30 }, LE = { 30 } }),
	K(0.26, { UT = { -4, -20, 0 }, RS = { 160, -32, 25 }, RE = { 28 }, RW = { -18 } }),
	K(0.38, KT, nil, true),
}, { { 0.07, "TrailOn" }, { 0.13, "Hit" }, { 0.2, "TrailOff" } }, "attack")
D("Katana", "Light4", ACT, {
	K(0, KT),
	K(0.08, { UT = { 4, -28, 0 }, RS = { 150, -25, 20 }, RE = { 75 }, RW = { -5 }, LS = { 25, 0, -25 }, LE = { 35 } }, "Lin"),
	K(0.16, { UT = { -12, 32, 0 }, RS = { 55, 45, 0 }, RE = { 8 }, RW = { -40 }, LS = { -20, 0, -18 }, LE = { 25 } }),
	K(0.26, { UT = { -10, 26, 0 }, RS = { 42, 52, 0 }, RE = { 18 }, RW = { -35 } }),
	K(0.38, KT, nil, true),
}, { { 0.07, "TrailOn" }, { 0.13, "Hit" }, { 0.2, "TrailOff" } }, "attack")
local KSPIN = { RS = { 88, -30, 0 }, RE = { 10, 90, 0 }, RW = { -72 }, LS = { 10, 0, -50 }, LE = { 20 } }
D("Katana", "Finisher", ACT, {
	K(0, M(KT, { LT = { 0, 0, 0, 0, 0, 0 } })),
	K(0.10, { LT = { 0, 30, 0, 0, -0.2, 0 }, UT = { 0, 25, 0 }, RS = { 85, 70, 0 }, RE = { 60, 90, 0 }, RW = { 30 }, LS = { 20, 0, -30 }, LE = { 30 } }, "Lin"),
	K(0.20, M(KSPIN, { LT = { 0, -120, 0, 0, -0.25, 0 }, UT = { 0, -20, 0 } }), "Lin"),
	K(0.30, M(KSPIN, { LT = { 0, -240, 0, 0, -0.25, 0 }, UT = { 0, -20, 0 } }), "Lin"),
	K(0.40, M(KSPIN, { LT = { 0, -360, 0, 0, -0.2, 0 }, UT = { 0, -24, 0 } }), "Lin"),
	K(0.50, { LT = { 0, -360, 0, 0, -0.3, -0.5 }, UT = { -8, -25, 0 }, HD = { -6, 0, 0 }, RS = { 165, -30, 25 }, RE = { 20 }, RW = { -20 }, LS = { -20, 0, -30 }, LE = { 30 } }),
	K(0.62, { LT = { 0, -360, 0, 0, -0.25, -0.4 }, UT = { -6, -22, 0 }, RS = { 160, -32, 25 }, RE = { 26 }, RW = { -18 } }),
	K(0.85, M(KT, { LT = { 0, -360, 0, 0, 0, 0 }, HD = { 0 } }), nil, true),
}, { { 0.09, "TrailOn" }, { 0.22, "Hit" }, { 0.38, "Hit2" }, { 0.48, "Hit3" }, { 0.56, "TrailOff" } })
-- Draw-cut: crouch with the blade at the left hip, hold, then a flash cut while the body dashes forward.
D("Katana", "Heavy", ACT, {
	K(0, KT),
	K(0.22, { UT = { 6, 45, 0 }, HD = { 0, -30, 0 }, RS = { 15, 75, 0 }, RE = { 105 }, RW = { -20 }, LS = { 20, 40, -10 }, LE = { 80 } }),
	K(0.31, { UT = { 7, 46, 0 }, HD = { 0, -30, 0 }, RS = { 16, 76, 0 }, RE = { 107 }, RW = { -20 }, LS = { 20, 40, -10 }, LE = { 80 } }, "Lin"),
	K(0.38, { UT = { -10, -50, 0 }, HD = { 0, 25, 0 }, RS = { 85, -65, 0 }, RE = { 5, 90, 0 }, RW = { -75 }, LS = { -30, 0, -40 }, LE = { 20 } }),
	K(0.60, { UT = { -8, -44, 0 }, HD = { 0, 20, 0 }, RS = { 80, -68, 0 }, RE = { 12, 90, 0 }, RW = { -70 }, LS = { -30, 0, -40 }, LE = { 20 } }),
	K(0.85, KT, nil, true),
}, { { 0.04, "Charge" }, { 0.32, "TrailOn" }, { 0.36, "Hit" }, { 0.44, "TrailOff" } }, "heavy")

------------------------------------------------------------------------------------------------------
-- RAPIER: side-on fencing stance, the back hand up for balance; everything is a thrust or a flick.
------------------------------------------------------------------------------------------------------
-- The blade is placed with SW in the fighter's own space (space = "root": x right, y up, -z forward), so every
-- thrust really points at the enemy; the right arm is solved to hold it there (LegLayer.SwordPose).
local function R(pos, dir, edge, extra)
	local p = { SW = { space = "root", pos = pos, dir = dir, edge = edge or { 0, 1, 0 } } }
	for k, v in extra or {} do p[k] = v end
	return p
end
local BACKHAND = { LS = { 30, 30, -80 }, LE = { 100 } }
local SIDE = { UT = { 0, -30, 0 }, HD = { 0, 25, 0 }, LS = { 30, 30, -80 }, LE = { 100 } }
local RP = R({ 0.75, 0.7, -1.3 }, { -0.15, 0.35, -0.92 }, nil, SIDE)
local RP2 = R({ 0.75, 0.65, -1.3 }, { -0.15, 0.33, -0.93 }, nil, SIDE)
D("Rapier", "Idle", HOLD, { K(0, RP, "InOut"), K(0.8, RP2, "InOut"), K(1.6, RP) })
D("Rapier", "Equip", MOVE, {
	K(0, R({ 1.2, -0.3, -0.5 }, { 0.2, -0.6, -0.75 }, { 0, 0, -1 }, { UT = { 0, -10, 0 }, HD = { 0, 0, 0 } })),
	K(0.14, R({ 0.35, 1.5, -0.7 }, { 0, 1, 0 }, { 0, 0, -1 }, M(BACKHAND, { UT = { 0, -20, 0 }, HD = { 0, 15, 0 } }))), -- salute: hilt at the chin
	K(0.28, R({ 0.9, 0.4, -1.3 }, { 0.3, -0.5, -0.8 }, nil, M(BACKHAND, { UT = { 0, -28, 0 }, HD = { 0, 25, 0 } }))),
	K(0.44, RP),
}, { { 0.02, "Equip" } })
local function thrust(name, pull, hit, hitAt, len, lean)
	D("Rapier", name, ACT, {
		K(0, RP),
		K(hitAt * 0.45, R(pull, { -0.1, 0.3, -0.95 }, nil, SIDE), "Lin"),
		K(hitAt, R(hit, { -0.05, (hit[2] - 1) * 0.3 + 0.05, -1 }, nil, M(SIDE, { UT = { lean, -38, 0 } }))),
		K(hitAt + 0.1, R(hit, { -0.05, (hit[2] - 1) * 0.3 + 0.05, -1 }, nil, M(SIDE, { UT = { lean, -38, 0 } }))),
		K(len, RP),
	}, { { hitAt * 0.5, "TrailOn" }, { hitAt - 0.01, "Hit" }, { hitAt + 0.06, "TrailOff" } }, "attack")
end
thrust("Light1", { 0.85, 0.8, -0.5 }, { 0.35, 1.0, -2.3 }, 0.11, 0.30, -6)
thrust("Light2", { 0.85, 1.1, -0.5 }, { 0.3, 1.6, -2.1 }, 0.11, 0.30, -4)
thrust("Light3", { 0.9, 0.4, -0.4 }, { 0.3, 0.3, -2.2 }, 0.12, 0.34, -16)
D("Rapier", "Light4", ACT, {
	K(0, RP),
	K(0.07, R({ 1.4, 1.2, -0.8 }, { 0.7, 0.3, -0.6 }, { -1, 0, 0 }, M(SIDE, { UT = { 0, 10, 0 } })), "Lin"),
	K(0.14, R({ -0.3, 1.0, -1.8 }, { -0.6, 0.05, -0.8 }, { -1, 0, 0 }, M(SIDE, { UT = { 0, -42, 0 } }))),
	K(0.22, R({ -0.5, 0.9, -1.6 }, { -0.75, 0, -0.65 }, { -1, 0, 0 }, M(SIDE, { UT = { 0, -38, 0 } }))),
	K(0.34, RP),
}, { { 0.06, "TrailOn" }, { 0.11, "Hit" }, { 0.18, "TrailOff" } }, "attack")
local FWD = { -0.05, 0.05, -1 }
local function rin(lt) return R({ 0.85, 0.8, -0.5 }, { -0.1, 0.3, -0.95 }, nil, M(SIDE, { UT = { -2, -32, 0 }, LT = lt })) end
local function rout(y, lt) return R({ 0.35, y, -2.5 }, FWD, nil, M(SIDE, { UT = { -8, -40, 0 }, LT = lt })) end
local LT0, LTIN, LTOUT = { 0, 0, 0, 0, 0, 0 }, { 0, 0, 0, 0, -0.15, 0 }, { 0, 0, 0, 0, -0.2, -0.3 }
D("Rapier", "Finisher", ACT, {
	K(0, M(RP, { LT = LT0 }, LEGZERO)),
	K(0.05, rin(LTIN), "Lin"),
	K(0.09, rout(1.0, LTOUT), "Lin"),
	K(0.14, rin(LTIN), "Lin"),
	K(0.18, rout(0.6, LTOUT), "Lin"),
	K(0.23, rin(LTIN), "Lin"),
	K(0.27, rout(1.4, LTOUT), "Lin"),
	K(0.36, R({ 1.0, 0.6, 0.2 }, { -0.1, 0.2, -1 }, nil, M(SIDE, { LT = { -6, 0, 0, 0, -0.25, 0.3 }, UT = { 6, -24, 0 } }))),
	K(0.46, R({ 0.35, 0.4, -3.6 }, FWD, nil, M(SIDE, { LT = { -10, 0, 0, 0, -0.55, -1.4 }, UT = { -16, -45, 0 }, RH = { 60 }, RK = { -70 }, RA = { 10 }, LH = { -30 }, LK = { -10 }, LA = { 30 } }))),
	K(0.64, R({ 0.35, 0.45, -3.5 }, FWD, nil, M(SIDE, { LT = { -8, 0, 0, 0, -0.5, -1.3 }, UT = { -14, -44, 0 }, RH = { 58 }, RK = { -70 }, RA = { 12 }, LH = { -28 }, LK = { -12 }, LA = { 28 } }))),
	K(0.9, M(RP, { LT = LT0 }, LEGZERO)),
}, { { 0.04, "TrailOn" }, { 0.09, "Hit2" }, { 0.18, "Hit3" }, { 0.27, "Hit4" }, { 0.45, "Hit" }, { 0.5, "TrailOff" } })
D("Rapier", "Heavy", ACT, {
	K(0, RP),
	K(0.25, R({ 1.0, 0.6, 0.2 }, { -0.1, 0.2, -1 }, nil, M(SIDE, { UT = { 6, -20, 0 } }))),
	K(0.31, R({ 1.0, 0.58, 0.25 }, { -0.1, 0.2, -1 }, nil, M(SIDE, { UT = { 7, -20, 0 } })), "Lin"),
	K(0.38, R({ 0.3, 0.6, -2.4 }, FWD, nil, M(SIDE, { UT = { -16, -45, 0 }, HD = { 10, 30, 0 } }))),
	K(0.62, R({ 0.3, 0.62, -2.35 }, FWD, nil, M(SIDE, { UT = { -14, -44, 0 }, HD = { 10, 30, 0 } }))),
	K(0.88, RP),
}, { { 0.04, "Charge" }, { 0.32, "TrailOn" }, { 0.37, "Hit" }, { 0.45, "TrailOff" } }, "heavy")

------------------------------------------------------------------------------------------------------
-- CLEAVER: resting on the shoulder, heavy chops that bury into the ground.
------------------------------------------------------------------------------------------------------
local CL = { UT = { 0, 0, 0 }, RS = { 62, -12, 10 }, RE = { 128 }, RW = { 8 }, LS = { 10, 0, -12 }, LE = { 20 } }
local CL2 = M(CL, { RS = { 64, -12, 10 }, RE = { 131 } })
D("Cleaver", "Idle", HOLD, { K(0, CL, "InOut"), K(1.2, CL2, "InOut"), K(2.4, CL) })
D("Cleaver", "Equip", MOVE, {
	K(0, { RS = { 10, 0, 10 }, RE = { 5 }, RW = { -85 } }),
	K(0.16, { UT = { 0, 10, 0 }, RS = { 140, 10, 15 }, RE = { 30 }, RW = { -30 } }), -- a flip over the head
	K(0.30, { UT = { -4, 0, 0 }, RS = { 90, -10, 10 }, RE = { 110 }, RW = { 0 } }),
	K(0.46, CL, nil, true),
}, { { 0.02, "Equip" }, { 0.06, "TrailOn" }, { 0.3, "TrailOff" } })
D("Cleaver", "Light1", ACT, {
	K(0, CL),
	K(0.15, { UT = { 10, -12, 0 }, RS = { 165, -5, 10 }, RE = { 85 }, RW = { 0 }, LS = { 30, 0, -22 }, LE = { 40 } }, "Lin"),
	K(0.26, { UT = { -18, 12, 0 }, HD = { 10, 0, 0 }, RS = { 36, 12, 0 }, RE = { 0 }, RW = { -48 }, LS = { -20, 0, -20 }, LE = { 20 } }),
	K(0.40, { UT = { -16, 10, 0 }, RS = { 32, 12, 0 }, RE = { 6 }, RW = { -44 } }),
	K(0.56, CL, nil, true),
}, { { 0.14, "TrailOn" }, { 0.22, "Hit" }, { 0.29, "TrailOff" } }, "attack")
D("Cleaver", "Light2", ACT, {
	K(0, CL),
	K(0.15, { UT = { 0, 40, 0 }, RS = { 85, 70, 0 }, RE = { 60, 90, 0 }, RW = { 30 }, LS = { 10, 0, -25 }, LE = { 30 } }, "Lin"),
	K(0.26, { UT = { -4, -38, 0 }, RS = { 85, -50, 0 }, RE = { 10, 90, 0 }, RW = { -70 }, LS = { 25, 0, -30 }, LE = { 40 } }),
	K(0.40, { UT = { -3, -32, 0 }, RS = { 80, -58, 0 }, RE = { 18, 90, 0 }, RW = { -62 } }),
	K(0.56, CL, nil, true),
}, { { 0.14, "TrailOn" }, { 0.22, "Hit" }, { 0.29, "TrailOff" } }, "attack")
D("Cleaver", "Light3", ACT, {
	K(0, CL),
	K(0.16, { UT = { -10, 32, 0 }, RS = { 25, 62, 0 }, RE = { 30 }, RW = { -70 }, LS = { 10, 0, -20 }, LE = { 30 } }, "Lin"),
	K(0.28, { UT = { 8, -28, 0 }, HD = { -8, 0, 0 }, RS = { 150, -35, 10 }, RE = { 20 }, RW = { -30 }, LS = { 30, 0, -30 }, LE = { 40 } }),
	K(0.42, { UT = { 6, -24, 0 }, RS = { 146, -38, 10 }, RE = { 30 }, RW = { -25 } }),
	K(0.60, CL, nil, true),
}, { { 0.15, "TrailOn" }, { 0.24, "Hit" }, { 0.31, "TrailOff" } }, "attack")
local CLOVER = { RS = { 170, 8, 6 }, RE = { 70 }, RW = { 0 }, LS = { 150, -10, -10 }, LE = { 40 } }
local CLSLAM = { RS = { 36, 15, 0 }, RE = { 2 }, RW = { -50 }, LS = { 0, 0, -40 }, LE = { 20 } }
D("Cleaver", "Finisher", ACT, {
	K(0, M(CL, { LT = { 0, 0, 0, 0, 0, 0 } }, LEGZERO)),
	K(0.18, M(LEGBEND, { LT = { -6, 0, 0, 0, -0.45, 0 }, UT = { 6, 0, 0 }, RS = { 120, 10, 6 }, RE = { 60 }, RW = { 0 }, LS = { 60, 0, -30 }, LE = { 40 } })),
	K(0.38, M(CLOVER, { LT = { 8, 0, 0, 0, 2.4, -0.6 }, UT = { 18, 0, 0 }, HD = { -8 }, RH = { 40 }, RK = { -80 }, RA = { 0 }, LH = { 10 }, LK = { -50 }, LA = { 0 } }), "Lin"),
	K(0.52, M(CLSLAM, LEGLAND, { LT = { -14, 0, 0, 0, -0.6, -1.2 }, UT = { -28, 0, 0 }, HD = { 12 } })),
	K(0.70, M(CLSLAM, LEGLAND, { LT = { -12, 0, 0, 0, -0.55, -1.1 }, UT = { -25, 0, 0 } }), "InOut"),
	K(0.98, M(CL, { LT = { 0, 0, 0, 0, 0, 0 }, HD = { 0 } }, LEGZERO), nil, true),
}, { { 0.04, "Charge" }, { 0.18, "Leap" }, { 0.40, "TrailOn" }, { 0.50, "Hit" }, { 0.58, "TrailOff" } })
D("Cleaver", "Heavy", ACT, {
	K(0, M(CL, { LT = { 0, 0, 0, 0, 0, 0 } })),
	K(0.16, { LT = { 0, 40, 0, 0, -0.2, 0 }, UT = { 0, 20, 0 }, RS = { 85, 70, 0 }, RE = { 60, 90, 0 }, RW = { 30 }, LS = { 20, 0, -30 }, LE = { 30 } }, "Lin"),
	K(0.30, { LT = { 0, -150, 0, 0, -0.2, 0 }, UT = { 0, -10, 0 }, RS = { 88, -30, 0 }, RE = { 10, 90, 0 }, RW = { -72 }, LS = { 10, 0, -55 }, LE = { 20 } }, "Lin"),
	K(0.44, M(CLOVER, { LT = { 6, -300, 0, 0, 0.3, 0 }, UT = { 16, 0, 0 }, HD = { -8 } }), "Lin"),
	K(0.56, M(CLSLAM, { LT = { -12, -360, 0, 0, -0.5, -0.6 }, UT = { -30, 0, 0 }, HD = { 14 } })),
	K(0.76, M(CLSLAM, { LT = { -10, -360, 0, 0, -0.45, -0.5 }, UT = { -27, 0, 0 } }), "InOut"),
	K(1.05, M(CL, { LT = { 0, -360, 0, 0, 0, 0 }, HD = { 0 } }), nil, true),
}, { { 0.04, "Charge" }, { 0.14, "TrailOn" }, { 0.54, "Hit" }, { 0.62, "TrailOff" } })

------------------------------------------------------------------------------------------------------
-- GREATSWORD: two hands, slow and huge, the hips drive every swing. Keys say where the SWORD is (SW: grip
-- position, blade direction, edge, in upper-torso space; x right, y up, -z forward) and both arms are solved to hold
-- it (LegLayer.SwordPose), so the hands never leave the hilt.
------------------------------------------------------------------------------------------------------
local function G(ut, pos, dir, edge, extra)
	local p = { UT = ut, SW = { pos = pos, dir = dir, edge = edge } }
	for k, v in extra or {} do p[k] = v end
	return p
end
local GS = G({ 0, -15, 0 }, { 0.15, -0.55, -1.25 }, { 0.15, 0.8, -0.55 }, { 0, 0.5, -1 })
local GS2 = G({ -2, -15, 0 }, { 0.15, -0.6, -1.25 }, { 0.15, 0.78, -0.58 }, { 0, 0.5, -1 })
local GSBACK = { 0.9, 0.55, -0.45 } -- grip by the right shoulder, blade pointing back
D("Greatsword", "Idle", HOLD, { K(0, GS, "InOut"), K(1.3, GS2, "InOut"), K(2.6, GS) }, nil, "two")
D("Greatsword", "Equip", MOVE, {
	K(0, G({ 0, 10, 0 }, { 0.6, 1.4, 0.2 }, { -0.2, 0.3, 0.9 }, { 0, 1, 0 })), -- drawn from over the back
	K(0.22, G({ 0, -20, 0 }, { 0.5, 1.1, -0.9 }, { 0.1, 0.9, -0.3 }, { 0, 0, -1 })),
	K(0.5, GS),
}, { { 0.02, "Equip" }, { 0.06, "TrailOn" }, { 0.36, "TrailOff" } }, "two")
D("Greatsword", "Light1", ACT, {
	K(0, GS),
	K(0.22, G({ 0, 45, 0 }, GSBACK, { 0.6, 0.3, 0.75 }, { -1, 0, 0 })),
	K(0.36, G({ -4, -48, 0 }, { -0.3, 0.05, -1.55 }, { -0.6, 0.05, -0.8 }, { -1, 0, 0 })),
	K(0.52, G({ -3, -52, 0 }, { -0.8, 0, -1.2 }, { -0.9, -0.05, -0.4 }, { -1, 0, 0 })),
	K(0.75, GS),
}, { { 0.2, "TrailOn" }, { 0.31, "Hit" }, { 0.4, "TrailOff" } }, "attack2")
D("Greatsword", "Light2", ACT, {
	K(0, GS),
	K(0.22, G({ 0, -50, 0 }, { -0.8, 0.45, -0.5 }, { -0.6, 0.3, 0.75 }, { 1, 0, 0 })),
	K(0.36, G({ -4, 46, 0 }, { 0.4, 0.05, -1.55 }, { 0.6, 0.05, -0.8 }, { 1, 0, 0 })),
	K(0.52, G({ -3, 50, 0 }, { 0.9, 0, -1.15 }, { 0.9, -0.05, -0.4 }, { 1, 0, 0 })),
	K(0.75, GS),
}, { { 0.2, "TrailOn" }, { 0.31, "Hit" }, { 0.4, "TrailOff" } }, "attack2")
D("Greatsword", "Light3", ACT, {
	K(0, GS),
	K(0.28, G({ 14, 0, 0 }, { 0.15, 1.5, -0.35 }, { 0, 0.45, 0.9 }, { 0, 1, 0 }, { HD = { -8, 0, 0 } })),
	K(0.42, G({ -26, 0, 0 }, { 0.1, -0.45, -1.55 }, { 0, -0.55, -0.85 }, { 0, -1, 0 }, { HD = { 12, 0, 0 } })),
	K(0.6, G({ -23, 0, 0 }, { 0.1, -0.5, -1.5 }, { 0, -0.6, -0.8 }, { 0, -1, 0 }, { HD = { 10, 0, 0 } })),
	K(0.85, G({ 0, -15, 0 }, { 0.15, -0.55, -1.25 }, { 0.15, 0.8, -0.55 }, { 0, 0.5, -1 }, { HD = { 0, 0, 0 } })),
}, { { 0.26, "TrailOn" }, { 0.39, "Hit" }, { 0.46, "TrailOff" } }, "attack2")
local GSPINP = { 0, 0.05, -1.5 }
local GSPIND = { -0.7, 0.05, -0.7 }
D("Greatsword", "Finisher", ACT, {
	K(0, G({ 0, -15, 0 }, GS.SW.pos, GS.SW.dir, GS.SW.edge, { LT = { 0, 0, 0, 0, 0, 0 } })),
	K(0.20, G({ 0, 30, 0 }, GSBACK, { 0.6, 0.3, 0.75 }, { -1, 0, 0 }, { LT = { 0, 40, 0, 0, -0.3, 0 } })),
	K(0.38, G({ 0, -10, 0 }, GSPINP, GSPIND, { -1, 0, 0 }, { LT = { 0, -140, 0, 0, -0.35, 0 } }), "Lin"),
	K(0.56, G({ 0, -10, 0 }, GSPINP, GSPIND, { -1, 0, 0 }, { LT = { 0, -320, 0, 0, -0.35, 0 } }), "Lin"),
	K(0.74, G({ 0, -10, 0 }, GSPINP, GSPIND, { -1, 0, 0 }, { LT = { 0, -500, 0, 0, -0.35, 0 } }), "Lin"),
	K(0.92, G({ 0, -10, 0 }, GSPINP, GSPIND, { -1, 0, 0 }, { LT = { 0, -680, 0, 0, -0.4, 0 } }), "Lin"),
	K(1.02, G({ -6, -40, 0 }, { -0.8, 0, -1.2 }, { -0.9, -0.05, -0.4 }, { -1, 0, 0 }, { LT = { 0, -720, 0, 0, -0.45, -0.3 } })),
	K(1.35, G({ 0, -15, 0 }, GS.SW.pos, GS.SW.dir, GS.SW.edge, { LT = { 0, -720, 0, 0, 0, 0 } })),
}, { { 0.04, "Charge" }, { 0.18, "TrailOn" }, { 0.42, "Hit" }, { 0.78, "Hit2" }, { 1.0, "TrailOff" } }, "two")
D("Greatsword", "Heavy", ACT, {
	K(0, G({ 0, -15, 0 }, GS.SW.pos, GS.SW.dir, GS.SW.edge, { HD = { 0, 0, 0 } })),
	K(0.30, G({ 10, 30, 0 }, { 0.8, -0.9, 0.1 }, { 0.5, -0.6, 0.6 }, { 0, 1, 0 }, { HD = { 0, -10, 0 } })),
	K(0.36, G({ 11, 31, 0 }, { 0.8, -0.95, 0.1 }, { 0.5, -0.6, 0.6 }, { 0, 1, 0 }, { HD = { 0, -10, 0 } }), "Lin"),
	K(0.46, G({ -2, -24, 0 }, { 0.2, 1.45, -0.9 }, { 0, 0.9, -0.4 }, { 0, 1, 0 }, { HD = { -14, 0, 0 } })),
	K(0.68, G({ 0, -22, 0 }, { 0.2, 1.4, -0.85 }, { 0, 0.92, -0.35 }, { 0, 1, 0 }, { HD = { -12, 0, 0 } })),
	K(1.0, G({ 0, -15, 0 }, GS.SW.pos, GS.SW.dir, GS.SW.edge, { HD = { 0, 0, 0 } })),
}, { { 0.04, "Charge" }, { 0.37, "TrailOn" }, { 0.42, "Hit" }, { 0.5, "TrailOff" } }, "heavy2")
local GBLOCK = G({ -6, 10, 0 }, { -0.5, 0.95, -1.05 }, { 1, 0.15, 0 }, { 0, 1, 0 }, { HD = { 6, -6, 0 } })
local GBLOCKHIT = G({ 6, 8, 0 }, { -0.45, 0.85, -0.85 }, { 1, 0.2, 0.1 }, { 0, 1, 0 }, { HD = { -4, -6, 0 } })
D("Greatsword", "BlockRaise", ACT, { K(0, G({ 0, -15, 0 }, GS.SW.pos, GS.SW.dir, GS.SW.edge, { HD = { 0, 0, 0 } })), K(0.15, GBLOCK) }, { { 0.02, "BlockUp" } }, "two")
D("Greatsword", "BlockHold", { loop = true, prio = "Action" }, { K(0, GBLOCK, "InOut"), K(0.8, G({ -6, 10, 0 }, { -0.5, 0.9, -1.05 }, { 1, 0.15, 0 }, { 0, 1, 0 }, { HD = { 6, -6, 0 } }), "InOut"), K(1.6, GBLOCK) }, nil, "two")
D("Greatsword", "BlockHit", { prio = "Action2" }, { K(0, GBLOCK, "Lin"), K(0.05, GBLOCKHIT), K(0.18, GBLOCK) }, { { 0, "Impact" } }, "two")

------------------------------------------------------------------------------------------------------
-- SCYTHE: two hands, wide reaping sweeps low and high, the longest reach.
------------------------------------------------------------------------------------------------------
local SC = G({ 0, -10, 0 }, { 0.2, -0.7, -1.05 }, { 0.35, 0.55, -0.75 }, { -1, 0, 0 })
local SC2 = G({ -2, -10, 0 }, { 0.2, -0.75, -1.05 }, { 0.35, 0.52, -0.78 }, { -1, 0, 0 })
D("Scythe", "Idle", HOLD, { K(0, SC, "InOut"), K(1.2, SC2, "InOut"), K(2.4, SC) }, nil, "two")
D("Scythe", "Equip", MOVE, {
	K(0, G({ 0, 20, 0 }, { 1.0, -0.2, -0.4 }, { 0.6, -0.1, 0.8 }, { -1, 0, 0 })),
	K(0.2, G({ 0, -40, 0 }, { -0.6, -0.3, -1.4 }, { -0.7, -0.15, -0.7 }, { -1, 0, 0 })), -- a twirl
	K(0.46, SC),
}, { { 0.02, "Equip" }, { 0.04, "TrailOn" }, { 0.3, "TrailOff" } }, "two")
D("Scythe", "Light1", ACT, {
	K(0, SC),
	K(0.18, G({ 6, 45, 0 }, { 1.1, -0.25, -0.35 }, { 0.6, -0.1, 0.8 }, { -1, 0, 0 })),
	K(0.32, G({ -10, -50, 0 }, { -0.45, -0.45, -1.5 }, { -0.6, -0.2, -0.75 }, { -1, 0, 0 })),
	K(0.46, G({ -8, -54, 0 }, { -0.95, -0.45, -1.0 }, { -0.9, -0.2, -0.3 }, { -1, 0, 0 })),
	K(0.64, SC),
}, { { 0.16, "TrailOn" }, { 0.27, "Hit" }, { 0.36, "TrailOff" } }, "attack2")
D("Scythe", "Light2", ACT, {
	K(0, SC),
	K(0.18, G({ 4, -45, 0 }, { -0.95, -0.5, -0.5 }, { -0.6, -0.3, 0.7 }, { 1, 0, 0 })),
	K(0.32, G({ -6, 40, 0 }, { 0.6, 0.85, -1.25 }, { 0.6, 0.5, -0.6 }, { 1, 0, 0 }, { HD = { -8, 0, 0 } })),
	K(0.46, G({ -4, 44, 0 }, { 0.95, 0.95, -0.9 }, { 0.75, 0.5, -0.4 }, { 1, 0, 0 }, { HD = { -6, 0, 0 } })),
	K(0.64, G({ 0, -10, 0 }, SC.SW.pos, SC.SW.dir, SC.SW.edge, { HD = { 0, 0, 0 } })),
}, { { 0.16, "TrailOn" }, { 0.27, "Hit" }, { 0.36, "TrailOff" } }, "attack2")
D("Scythe", "Light3", ACT, {
	K(0, SC),
	K(0.2, G({ 12, 0, 0 }, { 0.1, 1.6, -0.25 }, { 0, 0.5, 0.85 }, { 0, 1, 0 }, { HD = { -8, 0, 0 } })),
	K(0.32, G({ -22, 0, 0 }, { 0.1, -0.35, -1.65 }, { 0, -0.3, -0.95 }, { 0, -1, 0 }, { HD = { 12, 0, 0 } })),
	K(0.46, G({ -4, 0, 0 }, { 0.2, -0.25, -0.9 }, { 0, -0.1, -1 }, { 0, -1, 0 }, { HD = { 2, 0, 0 } })), -- the hook pulls back
	K(0.66, G({ 0, -10, 0 }, SC.SW.pos, SC.SW.dir, SC.SW.edge, { HD = { 0, 0, 0 } })),
}, { { 0.18, "TrailOn" }, { 0.29, "Hit" }, { 0.44, "TrailOff" } }, "attack2")
local SCSPINP = { 0, -0.4, -1.55 }
local SCSPIND = { -0.8, -0.15, -0.6 }
D("Scythe", "Finisher", ACT, {
	K(0, G({ 0, -10, 0 }, SC.SW.pos, SC.SW.dir, SC.SW.edge, { LT = { 0, 0, 0, 0, 0, 0 } })),
	K(0.16, G({ 6, 30, 0 }, { 1.1, -0.25, -0.35 }, { 0.6, -0.1, 0.8 }, { -1, 0, 0 }, { LT = { 0, 40, 0, 0, -0.4, 0 } })),
	K(0.30, G({ 0, -10, 0 }, SCSPINP, SCSPIND, { -1, 0, 0 }, { LT = { 0, -140, 0, 0, -0.5, 0 } }), "Lin"),
	K(0.44, G({ 0, -10, 0 }, SCSPINP, SCSPIND, { -1, 0, 0 }, { LT = { 0, -320, 0, 0, -0.55, 0 } }), "Lin"),
	K(0.58, G({ 0, -10, 0 }, SCSPINP, SCSPIND, { -1, 0, 0 }, { LT = { 0, -500, 0, 0, -0.55, 0 } }), "Lin"),
	K(0.72, G({ 0, -10, 0 }, SCSPINP, SCSPIND, { -1, 0, 0 }, { LT = { 0, -680, 0, 0, -0.5, 0 } }), "Lin"),
	K(0.80, G({ -8, -45, 0 }, { -0.95, -0.45, -1.0 }, { -0.9, -0.2, -0.3 }, { -1, 0, 0 }, { LT = { 0, -720, 0, 0, -0.45, 0 } })),
	K(1.1, G({ 0, -10, 0 }, SC.SW.pos, SC.SW.dir, SC.SW.edge, { LT = { 0, -720, 0, 0, 0, 0 } })),
}, { { 0.14, "TrailOn" }, { 0.34, "Hit" }, { 0.62, "Hit2" }, { 0.8, "TrailOff" } }, "two")
D("Scythe", "Heavy", ACT, {
	K(0, G({ 0, -10, 0 }, SC.SW.pos, SC.SW.dir, SC.SW.edge, M({ LT = { 0, 0, 0, 0, 0, 0 }, HD = { 0, 0, 0 } }, LEGZERO))),
	K(0.24, G({ 6, 30, 0 }, { 0.9, -0.6, 0.35 }, { 0.5, -0.2, 0.85 }, { -1, 0, 0 }, M(LEGBEND, { LT = { -8, 0, 0, 0, -0.5, 0 } }))),
	K(0.42, G({ 14, 0, 0 }, { 0.1, 1.7, -0.2 }, { 0, 0.5, 0.85 }, { 0, 1, 0 }, { LT = { 6, -180, 0, 0, 1.8, -0.4 }, HD = { -8, 0, 0 }, RH = { 40 }, RK = { -80 }, RA = { 0 }, LH = { 10 }, LK = { -50 }, LA = { 0 } }), "Lin"),
	K(0.54, G({ -26, 0, 0 }, { 0.1, -0.55, -1.6 }, { 0, -0.45, -0.9 }, { 0, -1, 0 }, M(LEGLAND, { LT = { -14, -360, 0, 0, -0.6, -1.0 }, HD = { 12, 0, 0 } }))),
	K(0.74, G({ -23, 0, 0 }, { 0.1, -0.6, -1.55 }, { 0, -0.5, -0.85 }, { 0, -1, 0 }, M(LEGLAND, { LT = { -12, -360, 0, 0, -0.55, -0.9 }, HD = { 10, 0, 0 } })), "InOut"),
	K(1.05, G({ 0, -10, 0 }, SC.SW.pos, SC.SW.dir, SC.SW.edge, M({ LT = { 0, -360, 0, 0, 0, 0 }, HD = { 0, 0, 0 } }, LEGZERO))),
}, { { 0.04, "Charge" }, { 0.2, "Leap" }, { 0.42, "TrailOn" }, { 0.52, "Hit" }, { 0.6, "TrailOff" } }, "two")
local SBLOCK = G({ -6, 15, 0 }, { -0.45, 0.9, -1.1 }, { 1, 0.3, 0 }, { 0, 1, 0 }, { HD = { 6, -8, 0 } })
local SBLOCKHIT = G({ 6, 12, 0 }, { -0.4, 0.8, -0.85 }, { 1, 0.35, 0.1 }, { 0, 1, 0 }, { HD = { -4, -8, 0 } })
D("Scythe", "BlockRaise", ACT, { K(0, G({ 0, -10, 0 }, SC.SW.pos, SC.SW.dir, SC.SW.edge, { HD = { 0, 0, 0 } })), K(0.15, SBLOCK) }, { { 0.02, "BlockUp" } }, "two")
D("Scythe", "BlockHold", { loop = true, prio = "Action" }, { K(0, SBLOCK, "InOut"), K(0.8, G({ -6, 15, 0 }, { -0.45, 0.85, -1.1 }, { 1, 0.3, 0 }, { 0, 1, 0 }, { HD = { 6, -8, 0 } }), "InOut"), K(1.6, SBLOCK) }, nil, "two")
D("Scythe", "BlockHit", { prio = "Action2" }, { K(0, SBLOCK, "Lin"), K(0.05, SBLOCKHIT), K(0.18, SBLOCK) }, { { 0, "Impact" } }, "two")

------------------------------------------------------------------------------------------------------
local TWO_HANDED = { Greatsword = -0.65, Scythe = -0.6 }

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
		local offset = TWO_HANDED[d.type]
		do
			-- keys that say where the sword is (SW): solve the arm(s) for it (both arms on two-handed types)
			local seed
			for _, k in d.keys do
				local sw = k.p.SW
				k.p.SW = nil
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
