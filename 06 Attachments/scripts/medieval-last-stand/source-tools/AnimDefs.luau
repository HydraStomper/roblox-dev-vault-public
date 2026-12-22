--!nonstrict
-- AnimDefs (EDIT-TIME DATA): every weapon animation as keyframe pose tables. Built by AnimBuilder.
-- Joints: UT waist, HD neck, RS/RE/RW right shoulder/elbow/wrist, LS/LE/LW left. Legs are never touched,
-- so every animation layers over walking, sprinting, jumping and crouching.
local D = {}

local function K(t, p, e, reset) return { t = t, p = p, e = e, reset = reset } end
local function A(type, name, opts, keys, marks)
	table.insert(D, { type = type, name = name, loop = opts.loop, prio = opts.prio, keys = keys, marks = marks })
end
local HOLD = { loop = true, prio = "Idle" }
local ACT = { prio = "Action" }
local MOVE = { prio = "Movement" }

-- SWORD_START
local SW = { RS = { 25, -10, 8 }, RE = { 55 }, RW = { -10 } }
A("Sword", "Idle", HOLD, {
	K(0, SW, "InOut"),
	K(1.0, { RS = { 28, -10, 8 }, RE = { 59 }, RW = { -12 } }, "InOut"),
	K(2.0, SW),
})
A("Sword", "Equip", MOVE, {
	K(0, { UT = { 0, 12, 0 }, RS = { 15, 65, 0 }, RE = { 95 }, RW = { -60 } }),
	K(0.16, { UT = { 0, -10, 0 }, RS = { 95, 25, 10 }, RE = { 35 }, RW = { -20 } }),
	K(0.30, { UT = { 0, -4, 0 }, RS = { 40, -15, 10 }, RE = { 50 }, RW = { -25 } }),
	K(0.42, SW, nil, true),
}, { { 0.02, "Equip" }, { 0.06, "TrailOn" }, { 0.28, "TrailOff" } })
A("Sword", "Light1", ACT, {
	K(0, SW),
	K(0.10, { UT = { 4, -28, 0 }, RS = { 150, -25, 20 }, RE = { 75 }, RW = { -5 }, LS = { 25, 0, -25 }, LE = { 35 } }, "Lin"),
	K(0.20, { UT = { -10, 32, 0 }, RS = { 55, 45, 0 }, RE = { 8 }, RW = { -40 }, LS = { -20, 0, -18 }, LE = { 25 } }),
	K(0.30, { UT = { -8, 26, 0 }, RS = { 42, 52, 0 }, RE = { 18 }, RW = { -35 } }),
	K(0.44, SW, nil, true),
}, { { 0.09, "TrailOn" }, { 0.16, "Hit" }, { 0.24, "TrailOff" } })
A("Sword", "Light2", ACT, {
	K(0, SW),
	K(0.10, { UT = { 0, 35, 0 }, RS = { 85, 70, 0 }, RE = { 60, 90, 0 }, RW = { 30 }, LS = { 10, 0, -20 }, LE = { 30 } }, "Lin"),
	K(0.20, { UT = { 0, -32, 0 }, RS = { 85, -50, 0 }, RE = { 10, 90, 0 }, RW = { -70 }, LS = { 25, 0, -30 }, LE = { 40 } }),
	K(0.30, { UT = { 0, -26, 0 }, RS = { 80, -58, 0 }, RE = { 18, 90, 0 }, RW = { -62 } }),
	K(0.44, SW, nil, true),
}, { { 0.09, "TrailOn" }, { 0.16, "Hit" }, { 0.24, "TrailOff" } })
A("Sword", "Light3", ACT, {
	K(0, SW),
	K(0.12, { UT = { 10, -8, 0 }, RS = { 160, 0, 10 }, RE = { 50 }, RW = { 0 }, LS = { 30, 0, -22 }, LE = { 40 } }, "Lin"),
	K(0.22, { UT = { -16, 6, 0 }, RS = { 38, 10, 0 }, RE = { 5 }, RW = { -42 }, LS = { -22, 0, -20 }, LE = { 20 } }),
	K(0.34, { UT = { -13, 5, 0 }, RS = { 30, 12, 0 }, RE = { 14 }, RW = { -38 } }),
	K(0.50, SW, nil, true),
}, { { 0.11, "TrailOn" }, { 0.18, "Hit" }, { 0.26, "TrailOff" } })
A("Sword", "Heavy", ACT, {
	K(0, SW),
	K(0.30, { UT = { 6, -48, 0 }, RS = { 125, -60, 25 }, RE = { 95 }, RW = { 0 }, LS = { 45, 20, -15 }, LE = { 25 } }),
	K(0.36, { UT = { 6, -50, 0 }, RS = { 128, -62, 25 }, RE = { 98 }, RW = { 0 } }, "Lin"),
	K(0.47, { UT = { -14, 48, 0 }, RS = { 58, 62, 0 }, RE = { 5 }, RW = { -42 }, LS = { -30, 0, -25 }, LE = { 30 } }),
	K(0.62, { UT = { -12, 42, 0 }, RS = { 46, 66, 0 }, RE = { 15 }, RW = { -38 } }),
	K(0.85, SW, nil, true),
}, { { 0.04, "Charge" }, { 0.35, "TrailOn" }, { 0.43, "Hit" }, { 0.52, "TrailOff" } })
-- SWORD_END

-- AXE: chops. Heavy is a two-handed overhead slam.
local AX = { RS = { 18, -8, 8 }, RE = { 40 }, RW = { 0 } }
A("Axe", "Idle", HOLD, {
	K(0, AX, "InOut"),
	K(1.1, { RS = { 21, -8, 8 }, RE = { 44 }, RW = { -2 } }, "InOut"),
	K(2.2, AX),
})
A("Axe", "Equip", MOVE, {
	K(0, { RS = { 165, 0, 12 }, RE = { 120 }, RW = { 0 } }),
	K(0.20, { RS = { 100, -5, 10 }, RE = { 50 }, RW = { -20 } }),
	K(0.42, AX, nil, true),
}, { { 0.02, "Equip" }, { 0.08, "TrailOn" }, { 0.30, "TrailOff" } })
A("Axe", "Light1", ACT, {
	K(0, AX),
	K(0.14, { UT = { 8, -15, 0 }, RS = { 160, -10, 12 }, RE = { 55 }, RW = { 0 }, LS = { 30, 0, -20 }, LE = { 40 } }, "Lin"),
	K(0.25, { UT = { -16, 14, 0 }, RS = { 35, 14, 0 }, RE = { 5 }, RW = { -35 }, LS = { -20, 0, -18 }, LE = { 20 } }),
	K(0.36, { UT = { -13, 12, 0 }, RS = { 28, 16, 0 }, RE = { 12 }, RW = { -30 } }),
	K(0.52, AX, nil, true),
}, { { 0.13, "TrailOn" }, { 0.21, "Hit" }, { 0.28, "TrailOff" } })
A("Axe", "Light2", ACT, {
	K(0, AX),
	K(0.14, { UT = { 0, -38, 0 }, RS = { 85, -70, 0 }, RE = { 70 }, RW = { 0 }, LS = { 20, 0, -25 }, LE = { 35 } }, "Lin"),
	K(0.25, { UT = { -4, 36, 0 }, RS = { 78, 52, 0 }, RE = { 10, 90, 0 }, RW = { -65 }, LS = { -15, 0, -20 }, LE = { 30 } }),
	K(0.36, { UT = { -3, 30, 0 }, RS = { 72, 58, 0 }, RE = { 20, 90, 0 }, RW = { -58 } }),
	K(0.52, AX, nil, true),
}, { { 0.13, "TrailOn" }, { 0.21, "Hit" }, { 0.28, "TrailOff" } })
A("Axe", "Heavy", ACT, {
	K(0, AX),
	K(0.32, { UT = { 14, 0, 0 }, HD = { -8, 0, 0 }, RS = { 168, 12, 4 }, RE = { 60 }, RW = { 0 }, LS = { 168, -12, -4 }, LE = { 60 } }),
	K(0.38, { UT = { 16, 0, 0 }, RS = { 170, 12, 4 }, RE = { 63 }, LS = { 170, -12, -4 }, LE = { 63 } }, "Lin"),
	K(0.48, { UT = { -24, 0, 0 }, HD = { 10, 0, 0 }, RS = { 42, 18, 0 }, RE = { 5 }, RW = { -45 }, LS = { 48, -22, 0 }, LE = { 12 } }),
	K(0.64, { UT = { -21, 0, 0 }, RS = { 36, 18, 0 }, RE = { 10 }, RW = { -40 }, LS = { 42, -22, 0 }, LE = { 16 } }),
	K(0.90, AX, nil, true),
}, { { 0.04, "Charge" }, { 0.37, "TrailOn" }, { 0.45, "Hit" }, { 0.54, "TrailOff" } })

-- SPEAR: two hands, thrusts and one sweep.
local SP = { RS = { -18, 0, 8 }, RE = { 62 }, RW = { -24 }, LS = { 42, -28, 0 }, LE = { 42 } }
A("Spear", "Idle", HOLD, {
	K(0, SP, "InOut"),
	K(1.1, { RS = { -16, 0, 8 }, RE = { 65 }, RW = { -25 }, LS = { 44, -28, 0 }, LE = { 44 } }, "InOut"),
	K(2.2, SP),
})
A("Spear", "Equip", MOVE, {
	K(0, { RS = { 25, 0, 14 }, RE = { 15 }, RW = { 60 } }),
	K(0.20, { RS = { 30, 10, 10 }, RE = { 40 }, RW = { 0 }, LS = { 30, -20, 0 }, LE = { 30 } }),
	K(0.45, SP, nil, true),
}, { { 0.02, "Equip" } })
A("Spear", "Light1", ACT, {
	K(0, SP),
	K(0.11, { UT = { 2, -26, 0 }, RS = { -48, 0, 10 }, RE = { 98 }, RW = { -50 }, LS = { 52, -18, 0 }, LE = { 30 } }, "Lin"),
	K(0.20, { UT = { -8, 26, 0 }, RS = { 66, 14, 0 }, RE = { 5 }, RW = { -71 }, LS = { 62, -34, 0 }, LE = { 10 } }),
	K(0.30, { UT = { -6, 20, 0 }, RS = { 58, 14, 0 }, RE = { 12 }, RW = { -70 }, LS = { 58, -34, 0 }, LE = { 14 } }),
	K(0.46, SP, nil, true),
}, { { 0.10, "TrailOn" }, { 0.17, "Hit" }, { 0.24, "TrailOff" } })
A("Spear", "Light2", ACT, {
	K(0, SP),
	K(0.13, { UT = { 0, 36, 0 }, RS = { 88, 55, 0 }, RE = { 45, 90, 0 }, RW = { -20 }, LS = { 55, 5, 0 }, LE = { 30 } }, "Lin"),
	K(0.24, { UT = { 0, -34, 0 }, RS = { 88, -42, 0 }, RE = { 10, 90, 0 }, RW = { -78 }, LS = { 20, 0, -30 }, LE = { 30 } }),
	K(0.35, { UT = { 0, -28, 0 }, RS = { 86, -50, 0 }, RE = { 16, 90, 0 }, RW = { -74 } }),
	K(0.50, SP, nil, true),
}, { { 0.12, "TrailOn" }, { 0.20, "Hit" }, { 0.27, "TrailOff" } })
A("Spear", "Heavy", ACT, {
	K(0, SP),
	K(0.30, { UT = { 8, -42, 0 }, HD = { 0, 30, 0 }, RS = { -60, 0, 12 }, RE = { 105 }, RW = { -45 }, LS = { 60, -10, 0 }, LE = { 20 } }),
	K(0.36, { UT = { 9, -44, 0 }, RS = { -62, 0, 12 }, RE = { 107 } }, "Lin"),
	K(0.46, { UT = { -12, 38, 0 }, HD = { 0, -20, 0 }, RS = { 82, 22, 0 }, RE = { 0 }, RW = { -82 }, LS = { -25, 0, -28 }, LE = { 30 } }),
	K(0.62, { UT = { -10, 32, 0 }, RS = { 76, 22, 0 }, RE = { 6 }, RW = { -80 } }),
	K(0.85, SP, nil, true),
}, { { 0.04, "Charge" }, { 0.35, "TrailOn" }, { 0.43, "Hit" }, { 0.52, "TrailOff" } })

-- MACE / HAMMER: rests on the shoulder, slow heavy swings. Heavy is a two-handed ground pound.
local MC = { RS = { 62, -12, 10 }, RE = { 128 }, RW = { 8 } }
A("Mace", "Idle", HOLD, {
	K(0, MC, "InOut"),
	K(1.2, { RS = { 64, -12, 10 }, RE = { 131 }, RW = { 8 } }, "InOut"),
	K(2.4, MC),
})
A("Mace", "Equip", MOVE, {
	K(0, { RS = { 12, 0, 10 }, RE = { 5 }, RW = { -85 } }),
	K(0.25, { UT = { -6, 0, 0 }, RS = { 70, -5, 10 }, RE = { 40 }, RW = { -20 } }),
	K(0.50, MC, nil, true),
}, { { 0.02, "Equip" }, { 0.10, "TrailOn" }, { 0.40, "TrailOff" } })
A("Mace", "Light1", ACT, {
	K(0, MC),
	K(0.18, { UT = { 10, -12, 0 }, RS = { 165, -5, 10 }, RE = { 85 }, RW = { 0 }, LS = { 30, 0, -22 }, LE = { 40 } }, "Lin"),
	K(0.30, { UT = { -18, 12, 0 }, RS = { 36, 12, 0 }, RE = { 0 }, RW = { -48 }, LS = { -20, 0, -20 }, LE = { 20 } }),
	K(0.44, { UT = { -16, 10, 0 }, RS = { 32, 12, 0 }, RE = { 6 }, RW = { -44 } }),
	K(0.62, MC, nil, true),
}, { { 0.17, "TrailOn" }, { 0.26, "Hit" }, { 0.33, "TrailOff" } })
A("Mace", "Light2", ACT, {
	K(0, MC),
	K(0.18, { UT = { -10, 32, 0 }, RS = { 25, 62, 0 }, RE = { 30 }, RW = { -70 }, LS = { 10, 0, -20 }, LE = { 30 } }, "Lin"),
	K(0.30, { UT = { 8, -28, 0 }, RS = { 140, -35, 10 }, RE = { 20 }, RW = { -30 }, LS = { 30, 0, -30 }, LE = { 40 } }),
	K(0.44, { UT = { 6, -24, 0 }, RS = { 146, -38, 10 }, RE = { 30 }, RW = { -25 } }),
	K(0.62, MC, nil, true),
}, { { 0.17, "TrailOn" }, { 0.26, "Hit" }, { 0.33, "TrailOff" } })
A("Mace", "Heavy", ACT, {
	K(0, MC),
	K(0.38, { UT = { 16, 0, 0 }, HD = { -10, 0, 0 }, RS = { 172, 14, 4 }, RE = { 70 }, RW = { 0 }, LS = { 172, -14, -4 }, LE = { 70 } }),
	K(0.45, { UT = { 18, 0, 0 }, RS = { 174, 14, 4 }, RE = { 73 }, LS = { 174, -14, -4 }, LE = { 73 } }, "Lin"),
	K(0.55, { UT = { -30, 0, 0 }, HD = { 14, 0, 0 }, RS = { 30, 20, 0 }, RE = { 0 }, RW = { -50 }, LS = { 36, -24, 0 }, LE = { 8 } }),
	K(0.74, { UT = { -27, 0, 0 }, RS = { 27, 20, 0 }, RE = { 5 }, RW = { -46 }, LS = { 32, -24, 0 }, LE = { 12 } }),
	K(1.00, MC, nil, true),
}, { { 0.05, "Charge" }, { 0.44, "TrailOn" }, { 0.52, "Hit" }, { 0.60, "TrailOff" } })

-- DAGGER: fast three-hit combo, plunging stab as the heavy.
local DG = { RS = { 22, 26, 5 }, RE = { 88 }, RW = { -22 } }
A("Dagger", "Idle", HOLD, {
	K(0, DG, "InOut"),
	K(0.8, { RS = { 24, 26, 5 }, RE = { 92 }, RW = { -24 } }, "InOut"),
	K(1.6, DG),
})
A("Dagger", "Equip", MOVE, {
	K(0, { RS = { -10, 0, 10 }, RE = { 30 }, RW = { -40 } }),
	K(0.12, { RS = { 50, 10, 8 }, RE = { 60 }, RW = { 30 } }),
	K(0.30, DG, nil, true),
}, { { 0.02, "Equip" } })
A("Dagger", "Light1", ACT, {
	K(0, DG),
	K(0.06, { UT = { 0, -18, 0 }, RS = { -15, 0, 10 }, RE = { 112 }, RW = { -95 } }, "Lin"),
	K(0.13, { UT = { -4, 22, 0 }, RS = { 72, 20, 0 }, RE = { 5 }, RW = { -78 } }),
	K(0.19, { UT = { -3, 16, 0 }, RS = { 64, 20, 0 }, RE = { 14 }, RW = { -76 } }),
	K(0.28, DG, nil, true),
}, { { 0.05, "TrailOn" }, { 0.10, "Hit" }, { 0.15, "TrailOff" } })
A("Dagger", "Light2", ACT, {
	K(0, DG),
	K(0.06, { UT = { 0, -22, 0 }, RS = { 78, -52, 0 }, RE = { 72 }, RW = { -10 } }, "Lin"),
	K(0.13, { UT = { 0, 26, 0 }, RS = { 74, 56, 0 }, RE = { 28, 90, 0 }, RW = { -55 } }),
	K(0.19, { UT = { 0, 20, 0 }, RS = { 70, 60, 0 }, RE = { 34, 90, 0 }, RW = { -50 } }),
	K(0.28, DG, nil, true),
}, { { 0.05, "TrailOn" }, { 0.10, "Hit" }, { 0.15, "TrailOff" } })
A("Dagger", "Light3", ACT, {
	K(0, DG),
	K(0.07, { UT = { 0, 28, 0 }, RS = { 78, 66, 0 }, RE = { 70, 90, 0 }, RW = { 25 } }, "Lin"),
	K(0.15, { UT = { 0, -28, 0 }, RS = { 78, -48, 0 }, RE = { 12, 90, 0 }, RW = { -66 } }),
	K(0.22, { UT = { 0, -22, 0 }, RS = { 74, -54, 0 }, RE = { 18, 90, 0 }, RW = { -60 } }),
	K(0.32, DG, nil, true),
}, { { 0.06, "TrailOn" }, { 0.12, "Hit" }, { 0.17, "TrailOff" } })
A("Dagger", "Heavy", ACT, {
	K(0, DG),
	K(0.20, { UT = { 8, -24, 0 }, RS = { 155, -12, 18 }, RE = { 95 }, RW = { -10 }, LS = { 40, 10, -15 }, LE = { 30 } }),
	K(0.25, { UT = { 9, -25, 0 }, RS = { 157, -12, 18 }, RE = { 97 } }, "Lin"),
	K(0.34, { UT = { -22, 24, 0 }, RS = { 48, 26, 0 }, RE = { 18 }, RW = { -62 }, LS = { -25, 0, -20 }, LE = { 30 } }),
	K(0.46, { UT = { -19, 20, 0 }, RS = { 42, 28, 0 }, RE = { 24 }, RW = { -58 } }),
	K(0.60, DG, nil, true),
}, { { 0.03, "Charge" }, { 0.24, "TrailOn" }, { 0.31, "Hit" }, { 0.38, "TrailOff" } })

-- THROWN (knife, hatchet, javelin): wind-up ends cocked, hold loops, release whips forward.
local TH = { RS = { 32, -6, 10 }, RE = { 84 }, RW = { 0 } }
local COCK = { UT = { 6, -42, 0 }, HD = { 0, 32, 0 }, RS = { 122, -52, 20 }, RE = { 102 }, RW = { 0 }, LS = { 72, 22, -8 }, LE = { 8 } }
A("Thrown", "Idle", HOLD, {
	K(0, TH, "InOut"),
	K(0.9, { RS = { 34, -6, 10 }, RE = { 88 }, RW = { 0 } }, "InOut"),
	K(1.8, TH),
})
A("Thrown", "Equip", MOVE, {
	K(0, { RS = { -10, 0, 10 }, RE = { 40 }, RW = { 0 } }),
	K(0.30, TH, nil, true),
}, { { 0.02, "Equip" } })
A("Thrown", "WindUp", ACT, {
	K(0, TH),
	K(0.25, COCK),
}, { { 0.02, "WindUp" }, { 0.25, "Ready" } })
A("Thrown", "WindUpHold", { loop = true, prio = "Action" }, {
	K(0, COCK, "InOut"),
	K(0.5, { UT = { 7, -43, 0 }, HD = { 0, 32, 0 }, RS = { 124, -54, 20 }, RE = { 105 }, RW = { 0 }, LS = { 73, 22, -8 }, LE = { 8 } }, "InOut"),
	K(1.0, COCK),
})
A("Thrown", "Release", ACT, {
	K(0, COCK, "Lin"),
	K(0.09, { UT = { -16, 42, 0 }, HD = { 0, -25, 0 }, RS = { 62, 42, 0 }, RE = { 5 }, RW = { -50 }, LS = { -20, 0, -25 }, LE = { 30 } }),
	K(0.20, { UT = { -14, 38, 0 }, RS = { 25, 52, 0 }, RE = { 12 }, RW = { -40 } }),
	K(0.42, TH, nil, true),
}, { { 0, "TrailOn" }, { 0.06, "Release" }, { 0.12, "TrailOff" } })

-- SHIELD: left arm only, so it layers with whatever the right hand holds.
local SH = { LS = { 22, -28, -4 }, LE = { 72 } }
local BLOCK = { UT = { -6, 12, 0 }, HD = { 6, -8, 0 }, LS = { 74, -68, 0 }, LE = { 72 }, LW = { 0 } }
A("Shield", "Idle", HOLD, {
	K(0, SH, "InOut"),
	K(1.1, { LS = { 24, -28, -4 }, LE = { 75 } }, "InOut"),
	K(2.2, SH),
})
A("Shield", "Equip", MOVE, {
	K(0, { LS = { -20, 0, -30 }, LE = { 90 } }),
	K(0.18, { LS = { 50, -40, -5 }, LE = { 60 } }),
	K(0.35, SH, nil, true),
}, { { 0.02, "Equip" } })
A("Shield", "BlockRaise", ACT, {
	K(0, SH),
	K(0.10, { UT = { -8, 14, 0 }, HD = { 6, -8, 0 }, LS = { 80, -72, 0 }, LE = { 78 }, LW = { 0 } }),
	K(0.16, BLOCK),
}, { { 0.02, "BlockUp" } })
A("Shield", "BlockHold", { loop = true, prio = "Action" }, {
	K(0, BLOCK, "InOut"),
	K(0.8, { UT = { -7, 12, 0 }, HD = { 6, -8, 0 }, LS = { 75, -68, 0 }, LE = { 74 }, LW = { 0 } }, "InOut"),
	K(1.6, BLOCK),
})
A("Shield", "BlockHit", { prio = "Action2" }, {
	K(0, BLOCK, "Lin"),
	K(0.05, { UT = { 7, 10, 0 }, HD = { -4, -8, 0 }, LS = { 58, -66, 0 }, LE = { 92 }, LW = { 0 } }),
	K(0.16, { UT = { -9, 13, 0 }, HD = { 7, -8, 0 }, LS = { 78, -70, 0 }, LE = { 70 }, LW = { 0 } }),
	K(0.32, BLOCK),
}, { { 0, "Impact" } })

-- BOW: left hand holds the bow, body turns side-on, right hand draws to the cheek.
local BW = { LS = { 28, -12, -8 }, LE = { 42 }, LW = { 0 } }
local FULL = { UT = { 0, -68, 0 }, HD = { 0, 60, 0 }, LS = { 90, 68, 0 }, LE = { 3 }, LW = { 0 }, RS = { 0, -46, 90 }, RE = { -141 }, RW = { 0 } }
A("Bow", "Idle", HOLD, {
	K(0, BW, "InOut"),
	K(1.1, { LS = { 30, -12, -8 }, LE = { 45 }, LW = { 0 } }, "InOut"),
	K(2.2, BW),
})
A("Bow", "Equip", MOVE, {
	K(0, { LS = { -25, 0, -25 }, LE = { 95 }, LW = { 0 } }),
	K(0.20, { LS = { 60, -10, -10 }, LE = { 30 }, LW = { 0 } }),
	K(0.40, BW, nil, true),
}, { { 0.02, "Equip" } })
A("Bow", "Draw", ACT, {
	K(0, BW),
	K(0.16, { UT = { 0, -60, 0 }, HD = { 0, 54, 0 }, LS = { 88, 62, 0 }, LE = { 6 }, LW = { 0 }, RS = { 88, 80, 0 }, RE = { 8 }, RW = { 0 } }, "InOut"),
	K(0.50, FULL),
	K(0.55, FULL),
}, { { 0.08, "Nock" }, { 0.16, "DrawStart" }, { 0.50, "FullDraw" } })
A("Bow", "AimHold", { loop = true, prio = "Action" }, {
	K(0, FULL, "InOut"),
	K(0.7, { UT = { 0, -68, 0 }, HD = { 0, 60, 0 }, LS = { 91.5, 68, 0 }, LE = { 3 }, LW = { 0 }, RS = { 0, -47, 90 }, RE = { -139 }, RW = { 0 } }, "InOut"),
	K(1.4, FULL),
})
A("Bow", "Release", ACT, {
	K(0, FULL, "Lin"),
	K(0.05, { LS = { 92, 68, 0 }, LW = { -14 }, RS = { 0, -60, 90 }, RE = { -112 } }),
	K(0.20, { UT = { 0, -50, 0 }, HD = { 0, 44, 0 }, LS = { 80, 55, 0 }, LE = { 10 }, LW = { -6 }, RS = { 0, -40, 70 }, RE = { -60 } }),
	K(0.40, BW, nil, true),
}, { { 0.01, "Release" } })

-- CROSSBOW: right hand on the trigger, left hand supports.
local CB = { RS = { 8, 18, 4 }, RE = { 62 }, RW = { -95 }, LS = { 38, -36, 0 }, LE = { 52 } }
local CBAIM = { UT = { 0, -18, 0 }, HD = { 0, 14, 0 }, RS = { 62, 22, 0 }, RE = { 32 }, RW = { -94 }, LS = { 72, -12, 0 }, LE = { 22 } }
A("Crossbow", "Idle", HOLD, {
	K(0, CB, "InOut"),
	K(1.1, { RS = { 10, 18, 4 }, RE = { 64 }, RW = { -96 }, LS = { 40, -36, 0 }, LE = { 54 } }, "InOut"),
	K(2.2, CB),
})
A("Crossbow", "Equip", MOVE, {
	K(0, { RS = { -15, 0, 10 }, RE = { 20 }, RW = { -30 } }),
	K(0.20, { RS = { 40, 20, 0 }, RE = { 50 }, RW = { -60 }, LS = { 50, -30, 0 }, LE = { 30 } }),
	K(0.40, CB, nil, true),
}, { { 0.02, "Equip" } })
A("Crossbow", "Aim", { loop = true, prio = "Action" }, {
	K(0, CBAIM, "InOut"),
	K(0.8, { UT = { 0, -18, 0 }, HD = { 0, 14, 0 }, RS = { 63, 22, 0 }, RE = { 33 }, RW = { -95 }, LS = { 73, -12, 0 }, LE = { 23 } }, "InOut"),
	K(1.6, CBAIM),
})
A("Crossbow", "Fire", { prio = "Action2" }, {
	K(0, CBAIM, "Lin"),
	K(0.05, { UT = { 5, -18, 0 }, HD = { 0, 14, 0 }, RS = { 68, 22, 0 }, RE = { 38 }, RW = { -92 }, LS = { 78, -12, 0 }, LE = { 26 } }),
	K(0.18, { UT = { -1, -18, 0 }, HD = { 0, 14, 0 }, RS = { 61, 22, 0 }, RE = { 31 }, RW = { -94 }, LS = { 71, -12, 0 }, LE = { 21 } }),
	K(0.36, CBAIM),
}, { { 0, "Fire" } })
A("Crossbow", "Reload", ACT, {
	K(0, CB),
	K(0.22, { UT = { -14, 8, 0 }, HD = { 14, 0, 0 }, RS = { 14, 24, 0 }, RE = { 40 }, RW = { -128 }, LS = { 24, -42, 0 }, LE = { 18 } }),
	K(0.50, { UT = { -8, 4, 0 }, LS = { 34, -36, 0 }, LE = { 100 } }),
	K(0.60, { LS = { 32, -36, 0 }, LE = { 104 } }),
	K(0.80, { LS = { 8, 0, -12 }, LE = { 60 } }),
	K(1.02, { LS = { 28, -42, 0 }, LE = { 30 } }),
	K(1.30, CB, nil, true),
}, { { 0.05, "ReloadStart" }, { 0.50, "Cock" }, { 1.02, "BoltIn" }, { 1.25, "Ready" } })

----------------------------------------------------------------------------------------------------
-- PASS 2 (2026-11-16): bow rework, combo finishers, movement, actions, social.
-- A later definition with the same type and name replaces the earlier one (see the end of the file).
----------------------------------------------------------------------------------------------------
local function M(...)
	local out = {}
	for _, t in { ... } do for k, v in t do out[k] = v end end
	return out
end
local FULLBODY = { prio = "Action" }

-- BOW v2: whole body turns side-on (hips and chest share the turn), hand draws to the cheek, elbow back.
-- Arm angles were solved numerically on the rig so the hand really lands by the cheek.
local STANCE = { LT = { 0, -25, 0 }, UT = { 0, -35, 0 }, HD = { 0, 54, 0 } }
local NOCK = M(STANCE, { LS = { 92, 60, 0 }, LE = { 4 }, LW = { 0 }, RS = { -30, 160, 90 }, RE = { 20 }, RW = { 0 } })
local FULL2 = M(STANCE, { LS = { 92, 60, 0 }, LE = { 3 }, LW = { 0 }, RS = { -15, 45, 90 }, RE = { 150 }, RW = { 0 } })
A("Bow", "Draw", ACT, {
	K(0, BW, "InOut"),
	K(0.14, { LT = { 0, -12, 0 }, UT = { 0, -18, 0 }, HD = { 0, 28, 0 }, LS = { 62, 30, -4 }, LE = { 20 }, LW = { 0 }, RS = { 30, 70, 40 }, RE = { 55 }, RW = { 0 } }, "InOut"),
	K(0.28, NOCK, "InOut"),
	K(0.46, M(STANCE, { LS = { 92, 60, 0 }, LE = { 4 }, LW = { 0 }, RS = { -22, 100, 90 }, RE = { 90 }, RW = { 0 } }), "Lin"),
	K(0.62, FULL2),
	K(0.70, FULL2),
}, { { 0.22, "Nock" }, { 0.28, "DrawStart" }, { 0.62, "FullDraw" } })
A("Bow", "AimHold", { loop = true, prio = "Action" }, {
	K(0, FULL2, "InOut"),
	K(0.8, M(FULL2, { UT = { -1, -35, 0 }, LS = { 93, 60, 0 }, RS = { -15, 44, 90 }, RE = { 148 } }), "InOut"),
	K(1.6, FULL2),
})
A("Bow", "Release", ACT, {
	K(0, FULL2, "Lin"),
	K(0.06, M(FULL2, { LS = { 93, 60, 0 }, LW = { -12 }, RS = { -15, 22, 90 }, RE = { 118 } })),
	K(0.24, M(FULL2, { LW = { -4 }, RS = { -10, 8, 90 }, RE = { 70 } }), "InOut"),
	K(0.50, BW, nil, true),
}, { { 0.01, "Release" } })
-- Combo shot: stays in the stance, short draw, loose, ready again.
A("Bow", "QuickShot", ACT, {
	K(0, NOCK, "Lin"),
	K(0.20, FULL2),
	K(0.24, M(FULL2, { LW = { -12 }, RS = { -15, 22, 90 }, RE = { 118 } })),
	K(0.45, NOCK),
}, { { 0, "DrawStart" }, { 0.21, "Release" } })

-- COMBO FINISHERS and third hits. Finishers move the whole body (spins, leaps).
local SPINARM = { RS = { 88, -30, 0 }, RE = { 10, 90, 0 }, RW = { -72 } }
A("Sword", "Finisher", FULLBODY, {
	K(0, SW),
	K(0.12, { LT = { 0, 30, 0 }, UT = { 0, 25, 0 }, RS = { 85, 70, 0 }, RE = { 60, 90, 0 }, RW = { 30 }, LS = { 20, 0, -30 }, LE = { 30 } }, "Lin"),
	K(0.24, M(SPINARM, { LT = { 0, -90, 0 }, UT = { 0, -20, 0 }, LS = { 10, 0, -45 }, LE = { 20 } }), "Lin"),
	K(0.34, M(SPINARM, { LT = { 0, -200, 0 }, UT = { 0, -20, 0 } }), "Lin"),
	K(0.44, M(SPINARM, { LT = { 0, -300, 0 }, UT = { 0, -24, 0 } }), "Lin"),
	K(0.52, { LT = { 0, -360, 0 }, UT = { -6, -30, 0 }, RS = { 85, -55, 0 }, RE = { 14, 90, 0 }, RW = { -66 } }),
	K(0.78, SW, nil, true),
}, { { 0.12, "TrailOn" }, { 0.26, "Hit" }, { 0.46, "Hit2" }, { 0.56, "TrailOff" } })

A("Axe", "Light3", ACT, {
	K(0, AX),
	K(0.15, { UT = { -12, 30, 0 }, RS = { 20, 55, 0 }, RE = { 25 }, RW = { -60 }, LS = { 10, 0, -20 }, LE = { 30 } }, "Lin"),
	K(0.27, { UT = { 8, -25, 0 }, RS = { 150, -25, 10 }, RE = { 15 }, RW = { -30 }, LS = { 30, 0, -30 }, LE = { 40 } }),
	K(0.40, { UT = { 6, -21, 0 }, RS = { 156, -28, 10 }, RE = { 26 }, RW = { -25 } }),
	K(0.56, AX, nil, true),
}, { { 0.14, "TrailOn" }, { 0.23, "Hit" }, { 0.30, "TrailOff" } })
local LEGBEND = { RH = { 35 }, RK = { -60 }, RA = { 20 }, LH = { 35 }, LK = { -60 }, LA = { 20 } }
local LEGLAND = { RH = { 52 }, RK = { -88 }, RA = { 28 }, LH = { 52 }, LK = { -88 }, LA = { 28 } }
local OVERHEAD = { RS = { 172, 12, 4 }, RE = { 66 }, RW = { 0 }, LS = { 172, -12, -4 }, LE = { 66 } }
local SLAMARMS = { RS = { 36, 18, 0 }, RE = { 4 }, RW = { -48 }, LS = { 42, -22, 0 }, LE = { 10 } }
A("Axe", "Finisher", FULLBODY, {
	K(0, AX),
	K(0.20, M(LEGBEND, { LT = { -6, 0, 0, 0, -0.4, 0 }, UT = { 4, 0, 0 }, RS = { 120, 10, 6 }, RE = { 60 }, RW = { 0 }, LS = { 120, -10, -6 }, LE = { 60 } })),
	K(0.42, M(OVERHEAD, { LT = { 6, 0, 0, 0, 2.2, 0 }, UT = { 16, 0, 0 }, HD = { -8 }, RH = { 40 }, RK = { -80 }, RA = { 0 }, LH = { 10 }, LK = { -50 }, LA = { 0 } }), "Lin"),
	K(0.56, M(SLAMARMS, LEGLAND, { LT = { -14, 0, 0, 0, -0.6, 0 }, UT = { -26, 0, 0 }, HD = { 12 } })),
	K(0.72, M(SLAMARMS, LEGLAND, { LT = { -12, 0, 0, 0, -0.55, 0 }, UT = { -23, 0, 0 } }), "InOut"),
	K(0.98, AX, nil, true),
}, { { 0.04, "Charge" }, { 0.2, "Leap" }, { 0.44, "TrailOn" }, { 0.54, "Hit" }, { 0.62, "TrailOff" } })

A("Spear", "Light3", ACT, {
	K(0, SP),
	K(0.12, { UT = { 4, -24, 0 }, RS = { 20, 0, 12 }, RE = { 110 }, RW = { -110 }, LS = { 70, -10, 0 }, LE = { 30 } }, "Lin"),
	K(0.21, { UT = { -4, 24, 0 }, RS = { 95, 12, 0 }, RE = { 5 }, RW = { -92 }, LS = { 80, -30, 0 }, LE = { 10 } }),
	K(0.32, { UT = { -3, 19, 0 }, RS = { 88, 12, 0 }, RE = { 12 }, RW = { -92 } }),
	K(0.48, SP, nil, true),
}, { { 0.11, "TrailOn" }, { 0.18, "Hit" }, { 0.25, "TrailOff" } })
local SPEAROUT = { RS = { 88, -20, 0 }, RE = { 10, 90, 0 }, RW = { -78 }, LS = { -20, 0, -30 }, LE = { 20 } }
A("Spear", "Finisher", FULLBODY, {
	K(0, SP),
	K(0.14, { LT = { 0, 30, 0 }, UT = { 0, 28, 0 }, RS = { 88, 55, 0 }, RE = { 45, 90, 0 }, RW = { -20 }, LS = { 55, 5, 0 }, LE = { 30 } }, "Lin"),
	K(0.27, M(SPEAROUT, { LT = { 0, -90, 0 }, UT = { 0, -18, 0 } }), "Lin"),
	K(0.38, M(SPEAROUT, { LT = { 0, -200, 0 }, UT = { 0, -18, 0 } }), "Lin"),
	K(0.49, M(SPEAROUT, { LT = { 0, -300, 0 }, UT = { 0, -22, 0 } }), "Lin"),
	K(0.58, M(SPEAROUT, { LT = { 0, -360, 0 }, UT = { -6, -30, 0 } })),
	K(0.85, SP, nil, true),
}, { { 0.14, "TrailOn" }, { 0.29, "Hit" }, { 0.5, "Hit2" }, { 0.62, "TrailOff" } })

A("Mace", "Light3", ACT, {
	K(0, MC),
	K(0.18, { UT = { 0, -38, 0 }, RS = { 85, -70, 0 }, RE = { 80 }, RW = { 0 }, LS = { 20, 0, -25 }, LE = { 35 } }, "Lin"),
	K(0.30, { UT = { -4, 36, 0 }, RS = { 78, 52, 0 }, RE = { 10, 90, 0 }, RW = { -65 }, LS = { -15, 0, -20 }, LE = { 30 } }),
	K(0.44, { UT = { -3, 30, 0 }, RS = { 72, 58, 0 }, RE = { 20, 90, 0 }, RW = { -58 } }),
	K(0.62, MC, nil, true),
}, { { 0.17, "TrailOn" }, { 0.26, "Hit" }, { 0.33, "TrailOff" } })
local MACEOUT = { RS = { 88, -25, 0 }, RE = { 10, 90, 0 }, RW = { -70 }, LS = { 10, 0, -45 }, LE = { 20 } }
A("Mace", "Finisher", FULLBODY, {
	K(0, MC),
	K(0.14, { LT = { 0, 30, 0 }, UT = { 0, 25, 0 }, RS = { 85, 70, 0 }, RE = { 60, 90, 0 }, RW = { 20 }, LS = { 20, 0, -30 }, LE = { 30 } }, "Lin"),
	K(0.26, M(MACEOUT, { LT = { 0, -120, 0 }, UT = { 0, -15, 0 } }), "Lin"),
	K(0.38, M(MACEOUT, { LT = { 0, -240, 0 }, UT = { 0, -15, 0 } }), "Lin"),
	K(0.52, M(OVERHEAD, { LT = { 6, -360, 0, 0, 0.5, 0 }, UT = { 16, 0, 0 }, HD = { -8 } }), "Lin"),
	K(0.63, M(SLAMARMS, LEGLAND, { LT = { -14, -360, 0, 0, -0.6, 0 }, UT = { -28, 0, 0 }, HD = { 14 } })),
	K(0.80, M(SLAMARMS, LEGLAND, { LT = { -12, -360, 0, 0, -0.55, 0 }, UT = { -25, 0, 0 } }), "InOut"),
	K(1.08, MC, nil, true),
}, { { 0.04, "Charge" }, { 0.14, "TrailOn" }, { 0.3, "Hit2" }, { 0.61, "Hit" }, { 0.7, "TrailOff" } })

local DGBACK = { UT = { 0, -18, 0 }, RS = { -15, 0, 10 }, RE = { 112 }, RW = { -95 } }
A("Dagger", "Finisher", ACT, {
	K(0, DG),
	K(0.05, DGBACK, "Lin"),
	K(0.10, { UT = { -4, 20, 0 }, RS = { 62, 20, 0 }, RE = { 5 }, RW = { -68 } }, "Lin"),
	K(0.15, DGBACK, "Lin"),
	K(0.20, { UT = { -2, 22, 0 }, RS = { 92, 14, 0 }, RE = { 5 }, RW = { -94 } }, "Lin"),
	K(0.25, DGBACK, "Lin"),
	K(0.33, { UT = { -12, 32, 0 }, RS = { 76, 24, 0 }, RE = { 0 }, RW = { -80 }, LS = { -30, 0, -25 }, LE = { 30 } }),
	K(0.46, { UT = { -10, 26, 0 }, RS = { 70, 24, 0 }, RE = { 8 }, RW = { -78 } }),
	K(0.60, DG, nil, true),
}, { { 0.05, "TrailOn" }, { 0.09, "Hit2" }, { 0.19, "Hit3" }, { 0.31, "Hit" }, { 0.38, "TrailOff" } })

A("Shield", "Bash", ACT, {
	K(0, SH),
	K(0.10, { UT = { 0, 25, 0 }, LS = { 40, -20, -10 }, LE = { 100 }, LW = { 0 } }, "Lin"),
	K(0.20, { UT = { -10, -30, 0 }, LS = { 85, -55, 0 }, LE = { 35 }, LW = { 0 } }),
	K(0.30, { UT = { -8, -24, 0 }, LS = { 80, -55, 0 }, LE = { 42 } }),
	K(0.45, SH, nil, true),
}, { { 0.18, "Hit" } })

A("Thrown", "QuickThrow", ACT, {
	K(0, TH),
	K(0.10, { UT = { 0, -30, 0 }, RS = { 70, -70, 0 }, RE = { 80 }, RW = { 0 }, LS = { 30, 10, -20 }, LE = { 30 } }, "Lin"),
	K(0.18, { UT = { -6, 30, 0 }, RS = { 75, 40, 0 }, RE = { 10, 90, 0 }, RW = { -60 }, LS = { -10, 0, -25 }, LE = { 30 } }),
	K(0.28, { UT = { -5, 25, 0 }, RS = { 60, 48, 0 }, RE = { 16, 90, 0 }, RW = { -50 } }),
	K(0.40, TH, nil, true),
}, { { 0.1, "TrailOn" }, { 0.15, "Release" }, { 0.2, "TrailOff" } })

A("Crossbow", "Bash", ACT, {
	K(0, CB),
	K(0.12, { UT = { 4, -20, 0 }, RS = { -20, 10, 5 }, RE = { 100 }, RW = { -80 }, LS = { 30, -30, 0 }, LE = { 80 } }, "Lin"),
	K(0.22, { UT = { -8, 20, 0 }, RS = { 70, 15, 0 }, RE = { 10 }, RW = { -80 }, LS = { 72, -30, 0 }, LE = { 20 } }),
	K(0.32, { UT = { -6, 16, 0 }, RS = { 64, 15, 0 }, RE = { 16 }, RW = { -80 } }),
	K(0.50, CB, nil, true),
}, { { 0.2, "Hit" } })

-- MOVEMENT (full body, Core priority so weapon holds and attacks layer on top).
local CORE, CORELOOP = { prio = "Core" }, { loop = true, prio = "Core" }
A("Movement", "Idle", CORELOOP, {
	K(0, { LT = { 0, 0, 0, 0, 0, 0 }, UT = { 0 }, HD = { 0 }, RS = { 0, 0, 4 }, RE = { 6 }, LS = { 0, 0, -4 }, LE = { 6 }, RH = { 0 }, RK = { 0 }, LH = { 0 }, LK = { 0 } }, "InOut"),
	K(1.5, { LT = { 0, 0, 0, 0, -0.05, 0 }, UT = { -2.5 }, HD = { 2 }, RS = { 2, 0, 6 }, RE = { 10 }, LS = { 2, 0, -6 }, LE = { 10 }, RH = { 3 }, RK = { -6 }, LH = { 3 }, LK = { -6 } }, "InOut"),
	K(3.0, { LT = { 0, 0, 0, 0, 0, 0 }, UT = { 0 }, HD = { 0 }, RS = { 0, 0, 4 }, RE = { 6 }, LS = { 0, 0, -4 }, LE = { 6 }, RH = { 0 }, RK = { 0 }, LH = { 0 }, LK = { 0 } }),
})
-- One stride: `a` = right leg forward contact, `b` = passing with the left leg lifting. Mirrors make the other half.
local function cycle(type, name, len, a, b, mirror)
	local q = len / 4
	A(type, name, CORELOOP, {
		K(0, a, "Lin"), K(q, b, "Lin"), K(q * 2, mirror(a), "Lin"), K(q * 3, mirror(b), "Lin"), K(len, a, "Lin"),
	}, { { 0, "Step" }, { q * 2, "Step2" } })
end
local SWAP = { RS = "LS", RE = "LE", RW = "LW", LS = "RS", LE = "RE", LW = "RW", RH = "LH", RK = "LK", RA = "LA", LH = "RH", LK = "RK", LA = "RA" }
local function mirror(p)
	local out = {}
	for j, v in p do
		local m = { v[1], -(v[2] or 0), -(v[3] or 0), v[4] and -v[4] or nil, v[5], v[6] }
		out[SWAP[j] or j] = m
	end
	return out
end
cycle("Movement", "Walk", 0.8,
	{ LT = { 0, 5, 0, 0, -0.08, 0 }, UT = { -3, -9, 0 }, HD = { 0, 4, 0 }, RH = { 28 }, RK = { -8 }, RA = { -6 }, LH = { -24 }, LK = { -20 }, LA = { 12 },
		RS = { -24, 0, 4 }, RE = { 12 }, LS = { 26, 0, -4 }, LE = { 24 } },
	{ LT = { 0, 0, 0, 0, 0.06, 0 }, UT = { -3, 0, 0 }, HD = { 0, 0, 0 }, RH = { 2 }, RK = { -4 }, RA = { 0 }, LH = { 14 }, LK = { -58 }, LA = { 5 },
		RS = { 0, 0, 4 }, RE = { 14 }, LS = { 0, 0, -4 }, LE = { 16 } }, mirror)
cycle("Movement", "Run", 0.52,
	{ LT = { -8, 7, 0, 0, -0.12, 0 }, UT = { -10, -12, 0 }, HD = { 8, 5, 0 }, RH = { 52 }, RK = { -28 }, RA = { -8 }, LH = { -38 }, LK = { -48 }, LA = { 20 },
		RS = { -42, 0, 6 }, RE = { 78 }, LS = { 48, 0, -6 }, LE = { 84 } },
	{ LT = { -8, 0, 0, 0, 0.16, 0 }, UT = { -10, 0, 0 }, HD = { 8, 0, 0 }, RH = { 8 }, RK = { -12 }, RA = { 4 }, LH = { 28 }, LK = { -98 }, LA = { 10 },
		RS = { 0, 0, 6 }, RE = { 80 }, LS = { 4, 0, -6 }, LE = { 82 } }, mirror)
local AIR = { LT = { -4, 0, 0, 0, 0, 0 }, UT = { -4 }, HD = { 6 }, RH = { 24 }, RK = { -40 }, RA = { 10 }, LH = { -6 }, LK = { -26 }, LA = { 14 },
	RS = { 35, 0, 45 }, RE = { 25 }, LS = { 35, 0, -45 }, LE = { 25 } }
A("Movement", "JumpStart", CORE, {
	K(0, M(LEGBEND, { LT = { -8, 0, 0, 0, -0.35, 0 }, UT = { -10 }, HD = { 4 }, RS = { -30, 0, 8 }, RE = { 20 }, LS = { -30, 0, -8 }, LE = { 20 } }), "Lin"),
	K(0.12, { LT = { 4, 0, 0, 0, 0.1, 0 }, UT = { 6 }, HD = { -6 }, RH = { -8 }, RK = { -5 }, RA = { 25 }, LH = { -8 }, LK = { -5 }, LA = { 25 },
		RS = { 150, 0, 12 }, RE = { 15 }, LS = { 150, 0, -12 }, LE = { 15 } }),
	K(0.32, AIR),
}, { { 0, "Jump" } })
A("Movement", "Fall", CORELOOP, {
	K(0, AIR, "InOut"),
	K(0.3, M(AIR, { RH = { 16 }, RK = { -32 }, LH = { 2 }, LK = { -34 }, RS = { 42, 0, 52 }, LS = { 42, 0, -52 } }), "InOut"),
	K(0.6, AIR),
})
A("Movement", "Land", CORE, {
	K(0, M(LEGLAND, { LT = { -12, 0, 0, 0, -0.6, 0 }, UT = { -16 }, HD = { 10 }, RS = { 20, 0, 25 }, RE = { 30 }, LS = { 20, 0, -25 }, LE = { 30 } })),
	K(0.12, M(LEGLAND, { LT = { -10, 0, 0, 0, -0.5, 0 }, UT = { -13 }, HD = { 8 }, RS = { 16, 0, 20 }, RE = { 30 }, LS = { 16, 0, -20 }, LE = { 30 } }), "InOut"),
	K(0.36, { LT = { 0, 0, 0, 0, 0, 0 }, UT = { 0 }, HD = { 0 }, RH = { 0 }, RK = { 0 }, RA = { 0 }, LH = { 0 }, LK = { 0 }, LA = { 0 }, RS = { 0, 0, 4 }, RE = { 6 }, LS = { 0, 0, -4 }, LE = { 6 } }),
}, { { 0, "Land" } })
local CROUCH = { LT = { -10, 0, 0, 0, -0.75, 0 }, UT = { -14 }, HD = { 16 }, RH = { 62 }, RK = { -100 }, RA = { 30 }, LH = { 62 }, LK = { -100 }, LA = { 30 },
	RS = { 15, 0, 10 }, RE = { 40 }, LS = { 15, 0, -10 }, LE = { 40 } }
A("Movement", "CrouchIdle", CORELOOP, {
	K(0, CROUCH, "InOut"),
	K(1.2, M(CROUCH, { LT = { -10, 0, 0, 0, -0.8, 0 }, UT = { -16 }, RH = { 64 }, RK = { -103 }, LH = { 64 }, LK = { -103 } }), "InOut"),
	K(2.4, CROUCH),
})
cycle("Movement", "CrouchWalk", 0.9,
	M(CROUCH, { LT = { -10, 4, 0, 0, -0.78, 0 }, RH = { 84 }, RK = { -92 }, RA = { 10 }, LH = { 38 }, LK = { -92 }, LA = { 44 }, RS = { 0, 0, 10 }, LS = { 30, 0, -10 } }),
	M(CROUCH, { LT = { -10, 0, 0, 0, -0.7, 0 }, RH = { 62 }, RK = { -98 }, RA = { 30 }, LH = { 70 }, LK = { -122 }, LA = { 30 } }), mirror)

-- ACTIONS
A("Action", "HitReact", { prio = "Action2" }, {
	K(0, { UT = { 0 }, HD = { 0 }, RS = { 0, 0, 4 }, LS = { 0, 0, -4 } }, "Lin"),
	K(0.06, { UT = { 13, 10, 0 }, HD = { -12, 8, 0 }, RS = { 12, 0, 28 }, LS = { 12, 0, -28 } }),
	K(0.18, { UT = { -4, -3, 0 }, HD = { 4, 0, 0 }, RS = { 4, 0, 10 }, LS = { 4, 0, -10 } }, "InOut"),
	K(0.30, { UT = { 0 }, HD = { 0 }, RS = { 0, 0, 4 }, LS = { 0, 0, -4 } }),
}, { { 0, "Impact" } })
A("Action", "Stagger", { prio = "Action3" }, {
	K(0, { LT = { 0, 0, 0, 0, 0, 0 } }, "Lin"),
	K(0.08, { LT = { 10, 0, 0, 0, -0.1, 0.3 }, UT = { 16, -12, 0 }, HD = { -14, 0, 0 }, RS = { 40, 0, 60 }, RE = { 30 }, LS = { 30, 0, -70 }, LE = { 30 },
		RH = { -20 }, RK = { -20 }, LH = { 25 }, LK = { -30 } }),
	K(0.30, { LT = { 6, 0, 0, 0, -0.15, 0.45 }, UT = { 10, -6, 0 }, HD = { -6, 0, 0 }, RS = { 30, 0, 45 }, LS = { 24, 0, -50 }, RH = { 10 }, RK = { -30 }, LH = { -15 }, LK = { -15 } }, "InOut"),
	K(0.50, { LT = { -6, 0, 0, 0, -0.1, 0.2 }, UT = { -12, 8, 0 }, HD = { 10, 0, 0 }, RS = { 10, 0, 15 }, RE = { 30 }, LS = { 10, 0, -15 }, LE = { 30 }, RH = { 15 }, RK = { -25 }, LH = { 5 }, LK = { -15 } }, "InOut"),
	K(0.72, { LT = { 0, 0, 0, 0, 0, 0 } }, nil, true),
}, { { 0, "Impact" } })
-- Elimination: knocked back, drops to the knees, falls forward and stays down. No gore.
A("Action", "Death", { prio = "Action4" }, {
	K(0, { LT = { 0, 0, 0, 0, 0, 0 } }, "Lin"),
	K(0.12, { LT = { 8, 0, 0, 0, 0, 0.2 }, UT = { 18 }, HD = { -20 }, RS = { 60, 0, 50 }, RE = { 30 }, LS = { 60, 0, -50 }, LE = { 30 }, RH = { 0 }, RK = { -10 }, LH = { 0 }, LK = { -10 } }, "InOut"),
	K(0.42, { LT = { -8, 0, 0, 0, -1.25, 0 }, UT = { -12 }, HD = { 14 }, RS = { 5, 0, 12 }, RE = { 20 }, LS = { 5, 0, -12 }, LE = { 20 }, RH = { 10 }, RK = { -112 }, RA = { 30 }, LH = { 10 }, LK = { -112 }, LA = { 30 } }, "In"),
	K(0.78, { LT = { -84, 0, 0, 0, -2.25, -1.3 }, UT = { -4 }, HD = { 18, 30, 0 }, RS = { 150, 0, 25 }, RE = { 20 }, LS = { 140, 0, -30 }, LE = { 35 }, RH = { -4 }, RK = { -12 }, RA = { 40 }, LH = { -4 }, LK = { -20 }, LA = { 40 } }),
	K(1.20, { LT = { -86, 0, 0, 0, -2.3, -1.3 }, UT = { -2 }, HD = { 18, 30, 0 }, RS = { 152, 0, 25 }, RE = { 20 }, LS = { 142, 0, -30 }, LE = { 35 }, RH = { -4 }, RK = { -10 }, RA = { 40 }, LH = { -4 }, LK = { -18 }, LA = { 40 } }),
}, { { 0, "Impact" }, { 0.42, "Collapse" }, { 0.76, "Down" } })
A("Action", "Pickup", ACT, {
	K(0, { LT = { 0, 0, 0, 0, 0, 0 } }),
	K(0.18, { LT = { -8, 0, 0, 0, -0.4, 0 }, UT = { -46 }, HD = { 22 }, RS = { 72, 10, 0 }, RE = { 18 }, RW = { 0 }, RH = { 40 }, RK = { -70 }, RA = { 25 }, LH = { 40 }, LK = { -70 }, LA = { 25 }, LS = { -20, 0, -15 }, LE = { 20 } }, "InOut"),
	K(0.26, { LT = { -8, 0, 0, 0, -0.4, 0 }, UT = { -44 }, HD = { 20 }, RS = { 66, 12, 0 }, RE = { 50 }, RH = { 40 }, RK = { -70 }, RA = { 25 }, LH = { 40 }, LK = { -70 }, LA = { 25 } }, "InOut"),
	K(0.50, { LT = { 0, 0, 0, 0, 0, 0 } }, nil, true),
}, { { 0.2, "Grab" } })
A("Action", "DrinkPotion", ACT, {
	K(0, { UT = { 0 }, HD = { 0 }, RS = { 20, 10, 5 }, RE = { 60 }, RW = { 0 } }),
	K(0.25, { UT = { 4 }, HD = { -10 }, RS = { 95, 38, 0 }, RE = { 122 }, RW = { -15 } }, "InOut"),
	K(0.45, { UT = { 8 }, HD = { -26 }, RS = { 104, 38, 0 }, RE = { 132 }, RW = { -30 } }, "InOut"),
	K(0.95, { UT = { 9 }, HD = { -28 }, RS = { 106, 38, 0 }, RE = { 134 }, RW = { -34 } }, "InOut"),
	K(1.25, { UT = { 0 }, HD = { 0 }, RS = { 20, 10, 5 }, RE = { 60 }, RW = { 0 } }),
}, { { 0.4, "Drink" }, { 1.0, "Done" } })
local WRAPA = { UT = { -8, 6, 0 }, HD = { 14, -10, 0 }, LS = { 52, -26, 0 }, LE = { 82 }, LW = { 0 }, RS = { 58, 36, 0 }, RE = { 92 }, RW = { 0 } }
local WRAPB = M(WRAPA, { RS = { 44, 30, 0 }, RE = { 112 } })
A("Action", "Bandage", ACT, {
	K(0, { UT = { 0 }, HD = { 0 }, LS = { 0, 0, -4 }, LE = { 6 }, RS = { 0, 0, 4 }, RE = { 6 } }),
	K(0.22, WRAPA, "InOut"), K(0.42, WRAPB, "InOut"), K(0.62, WRAPA, "InOut"), K(0.82, WRAPB, "InOut"), K(1.02, WRAPA, "InOut"),
	K(1.16, M(WRAPA, { RS = { 50, 20, 10 }, RE = { 70 } }), "InOut"),
	K(1.40, { UT = { 0 }, HD = { 0 }, LS = { 0, 0, -4 }, LE = { 6 }, RS = { 0, 0, 4 }, RE = { 6 } }),
}, { { 0.42, "Wrap" }, { 0.82, "Wrap2" }, { 1.16, "Done" } })

-- SOCIAL
local VIC = { LT = { 0, 0, 0, 0, 0, 0 }, UT = { 6 }, HD = { -12 }, RS = { 165, 0, 25 }, RE = { 10 }, LS = { 165, 0, -25 }, LE = { 10 }, RH = { 0 }, RK = { 0 }, LH = { 0 }, LK = { 0 } }
A("Social", "Victory", { loop = true, prio = "Action" }, {
	K(0, M(VIC, { LT = { -4, 0, 0, 0, -0.3, 0 }, RH = { 28 }, RK = { -50 }, LH = { 28 }, LK = { -50 }, RS = { 140, 0, 30 }, RE = { 50 }, LS = { 140, 0, -30 }, LE = { 50 } })),
	K(0.22, M(VIC, { LT = { 2, 0, 0, 0, 0.7, 0 }, RH = { -6 }, RK = { -20 }, LH = { 10 }, LK = { -35 } }), "In"),
	K(0.44, M(VIC, { LT = { -4, 0, 0, 0, -0.3, 0 }, RH = { 28 }, RK = { -50 }, LH = { 28 }, LK = { -50 }, RS = { 140, 0, 30 }, RE = { 50 }, LS = { 140, 0, -30 }, LE = { 50 } })),
	K(0.66, M(VIC, { LT = { 2, 0, 0, 0, 0.7, 0 }, RH = { 10 }, RK = { -35 }, LH = { -6 }, LK = { -20 } }), "In"),
	K(0.88, M(VIC, { LT = { -4, 0, 0, 0, -0.3, 0 }, RH = { 28 }, RK = { -50 }, LH = { 28 }, LK = { -50 }, RS = { 140, 0, 30 }, RE = { 50 }, LS = { 140, 0, -30 }, LE = { 50 } })),
}, { { 0.22, "Cheer" } })
local LOB = { LT = { 0, 0, 0, 0, 0, 0 }, UT = { 0, 0, 0 }, HD = { 0, 0, 0 }, RS = { 0, 0, 4 }, RE = { 6 }, LS = { 0, 0, -4 }, LE = { 6 } }
A("Social", "LobbyIdle", { loop = true, prio = "Idle" }, {
	K(0, LOB, "InOut"),
	K(1.2, M(LOB, { UT = { -2, 8, 0 }, HD = { 2, 28, 0 }, LT = { 0, 0, 2, 0, -0.04, 0 } }), "InOut"),
	K(2.4, M(LOB, { UT = { -2, -8, 0 }, HD = { 2, -28, 0 }, LT = { 0, 0, -2, 0, -0.04, 0 } }), "InOut"),
	K(3.4, LOB, "InOut"),
	K(4.2, M(LOB, { UT = { 10, 0, 0 }, HD = { -16, 0, 0 }, RS = { 172, 0, 22 }, RE = { 30 }, LS = { 172, 0, -22 }, LE = { 30 } }), "InOut"),
	K(5.0, M(LOB, { UT = { 12, 0, 0 }, HD = { -18, 0, 0 }, RS = { 176, 0, 30 }, RE = { 16 }, LS = { 176, 0, -30 }, LE = { 16 } }), "InOut"),
	K(6.0, LOB),
})
local WAVE = { UT = { 0, 0, -4 }, HD = { 0, 0, -6 }, RS = { 0, 0, 150 }, RE = { 0, 0, -30 }, RW = { 0 } }
A("Social", "Wave", ACT, {
	K(0, { UT = { 0 }, HD = { 0 }, RS = { 0, 0, 4 }, RE = { 6 } }, "InOut"),
	K(0.3, WAVE, "InOut"), K(0.55, M(WAVE, { RE = { 0, 0, 25 } }), "InOut"), K(0.8, WAVE, "InOut"),
	K(1.05, M(WAVE, { RE = { 0, 0, 25 } }), "InOut"), K(1.3, WAVE, "InOut"),
	K(1.7, { UT = { 0 }, HD = { 0 }, RS = { 0, 0, 4 }, RE = { 6 } }),
})
A("Social", "Cheer", ACT, {
	K(0, { LT = { 0, 0, 0, 0, 0, 0 } }),
	K(0.18, M(LEGBEND, { LT = { -6, 0, 0, 0, -0.35, 0 }, UT = { -8 }, RS = { -20, 0, 10 }, RE = { 60 }, LS = { -20, 0, -10 }, LE = { 60 } })),
	K(0.36, { LT = { 4, 0, 0, 0, 1.3, 0 }, UT = { 8 }, HD = { -12 }, RS = { 170, 0, 30 }, RE = { 5 }, LS = { 170, 0, -30 }, LE = { 5 }, RH = { 20 }, RK = { -70 }, RA = { 0 }, LH = { -10 }, LK = { -40 }, LA = { 0 } }, "In"),
	K(0.56, M(LEGBEND, { LT = { -6, 0, 0, 0, -0.35, 0 }, UT = { -8 }, HD = { 0 }, RS = { 120, 0, 30 }, RE = { 40 }, LS = { 120, 0, -30 }, LE = { 40 } })),
	K(0.74, { LT = { 4, 0, 0, 0, 1.3, 0 }, UT = { 8 }, HD = { -12 }, RS = { 170, 0, 30 }, RE = { 5 }, LS = { 170, 0, -30 }, LE = { 5 }, RH = { -10 }, RK = { -40 }, RA = { 0 }, LH = { 20 }, LK = { -70 }, LA = { 0 } }, "In"),
	K(0.94, M(LEGBEND, { LT = { -6, 0, 0, 0, -0.3, 0 }, UT = { -6 }, HD = { 0 }, RS = { 60, 0, 20 }, RE = { 40 }, LS = { 60, 0, -20 }, LE = { 40 } })),
	K(1.20, { LT = { 0, 0, 0, 0, 0, 0 } }, nil, true),
}, { { 0.3, "Cheer" } })

-- Keep only the last definition of each type/name.
do
	local last = {}
	for i, def in D do last[def.type .. "/" .. def.name] = i end
	local kept = {}
	for i, def in D do
		if last[def.type .. "/" .. def.name] == i then table.insert(kept, def) end
	end
	table.clear(D)
	for _, def in kept do table.insert(D, def) end
end

return D

