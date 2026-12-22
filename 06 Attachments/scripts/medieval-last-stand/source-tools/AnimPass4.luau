--!nonstrict
-- AnimPass4 (EDIT-TIME TOOL, 2026-11-20): the animations remade after the owner's reference videos (Roblox sword
-- packs by Uby Studio, devArbrim, DevPablooo, Rexnet and Valkyrjur). What they all do, and what this pass does:
--   * ATTACKS: anticipation, snap, hold. A clear wind-up, a very fast strike (the wind-up eases out into the hit),
--     and the hit pose HELD for a moment before recovering. The whole body takes part: a deeper, longer lunge
--     (LegLayer stances below), the hips carry more of the twist and lean. Hit times stay the same (combat timing in
--     Config is unchanged); only the recovery after the hit gets longer.
--   * MOVEMENT: a combat-ready idle (knees soft, weight low, breathing), a run that leans hard into it with high
--     knees and big arm swing, a livelier walk, a jump with a crouch before it, tucked legs in the air, a squash on
--     landing.
--   * BOW: a real archer. Side-on stance with the feet apart; the right hand takes an arrow from the quiver over the
--     shoulder, nocks it on the bow, raises the bow and draws to the cheek (anchor) with the elbow high; the bow arm
--     is straight; on release the drawing hand flies back past the ear and the bow hand follows through. The bow is
--     placed with its own geometry: arrow rest on the aim line, limbs up. (RangedController also shows the arrow on
--     the string while drawing.)
--   * CROSSBOW: two hands, stock to the shoulder and the cheek down on it when aiming; a sharp kick when it fires;
--     the reload tips the nose down, both hands haul the string back (lean into it), then load a bolt and raise it.
-- Every full-body ranged animation also gets an upper-body twin "<name>Move" for shooting on the move.
-- Run: require(ServerStorage.WeaponKitSource.AnimPass4).Build() -> defs, report
local src = script.Parent
local L = require(src.LegLayer)
local B = require(src.AnimBuilder)

local P = {}

------------------------------------------------------------------------------------------------------
-- Deeper stances (all attacks are built through LegLayer.Attack with these)
------------------------------------------------------------------------------------------------------
P.STANCE = {
	guard = { drop = 0.24, pz = 0.05, front = -0.6, back = 0.55, frontYaw = 12, backYaw = 40 },
	windup = { drop = 0.36, pz = 0.24, front = -0.72, back = 0.7, frontYaw = 14, backYaw = 44 },
	strike = { drop = 0.56, pz = -0.42, front = -1.5, back = 0.78, frontYaw = 8, backYaw = 46, backPitch = -24 },
	heavy = { drop = 0.72, pz = -0.5, front = -1.72, back = 0.9, frontYaw = 6, backYaw = 50, backPitch = -30 },
}
function P.ApplyStances()
	for k, v in P.STANCE do L.Stance[k] = v end
	L.TwistShare = 0.55 -- the hips take more of the turn
	L.LeanShare = 0.5
	L.LeanMin = -22
end

------------------------------------------------------------------------------------------------------
-- Snap and hold
------------------------------------------------------------------------------------------------------
local function deepKey(k)
	local p = {}
	for j, v in k.p do p[j] = table.clone(v) end
	return { t = k.t, e = k.e, p = p, reset = k.reset }
end

-- hold: seconds the hit pose is held (added after the strike key; later keys and markers move later).
function P.Snap(def, hold)
	if def.loop then return def end
	local hit
	for _, m in def.marks or {} do
		if m[2] == "Hit" then hit = m[1] break end
	end
	if not hit then return def end
	local keys = def.keys
	local s
	for i, k in keys do
		if k.t >= hit - 1e-4 then s = i break end
	end
	if not s or s < 2 then return def end
	keys[s - 1].e = "Out" -- wind-up -> strike: fast, decelerating into the hit pose
	if s >= 3 then keys[s - 2].e = "InOut" end -- the wind-up itself builds smoothly
	if s < #keys then
		local strikeT = keys[s].t
		for i = s + 1, #keys do keys[i].t += hold end
		local copy = deepKey(keys[s])
		copy.t = strikeT + hold
		copy.e = "InOut"
		keys[s].e = "Out"
		table.insert(keys, s + 1, copy)
		local marks = {}
		for _, m in def.marks or {} do
			table.insert(marks, { if m[1] > strikeT + 1e-4 then m[1] + hold else m[1], m[2] })
		end
		def.marks = marks
	end
	return def
end

------------------------------------------------------------------------------------------------------
-- Forward kinematics on the PreviewRig (the standard blocky R15), root space
------------------------------------------------------------------------------------------------------
local rig = src.PreviewRig
local J = {}
for _, d in rig:GetDescendants() do
	if d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
		J[d.Name] = { a0 = d.Attachment0.CFrame, a1 = d.Attachment1.CFrame }
	elseif d:IsA("Motor6D") then
		J[d.Name] = { a0 = d.C0, a1 = d.C1 }
	end
end
local GRIP = rig.RightHand.RightGripAttachment.CFrame
local function joint(parent, name, pose)
	local j = J[name]
	return parent * j.a0 * pose * j.a1:Inverse()
end
local cf = B.cf
local function lowerTorso(p) return joint(CFrame.identity, "Root", cf(p.LT or { 0, 0, 0 })) end
local function upperTorso(p) return joint(lowerTorso(p), "Waist", cf(p.UT or { 0, 0, 0 })) end
local function head(p) return joint(upperTorso(p), "Neck", cf(p.HD or { 0, 0, 0 })) end
local function shoulder(p, side) return (upperTorso(p) * J[side .. "Shoulder"].a0).Position end
local function gripOf(ut, side, q)
	local ua = joint(ut, side .. "Shoulder", cf({ q[1], q[2], q[3] }))
	local la = joint(ua, side .. "Elbow", cf({ q[4], q[5], 0 }))
	local hand = joint(la, side .. "Wrist", cf({ q[6], 0, q[7] }))
	return hand * GRIP
end

-- Solve one arm so its hand's grip is at `pos` (root space) with the grip's +Y along `up` and -Z along `look`
-- (either may be nil). Writes S/E/W poses for that side. Returns the position error.
local function solveArm(poses, side, pos, up, look, w, seed)
	w = w or {}
	local ut = upperTorso(poses)
	local code = side:sub(1, 1)
	local upV = up and Vector3.new(up[1], up[2], up[3]).Unit
	local lookV = look and Vector3.new(look[1], look[2], look[3]).Unit
	local target = Vector3.new(pos[1], pos[2], pos[3])
	local function cost(q)
		if q[4] < 0 or q[4] > 150 then return 1e9 end
		local g = gripOf(ut, side, q)
		local c = (g.Position - target).Magnitude * (w.pos or 1)
		if upV then c += (w.up or 0.6) * (1 - g.UpVector:Dot(upV)) end
		if lookV then c += (w.look or 0.4) * (1 - g.LookVector:Dot(lookV)) end
		return c
	end
	local s = if side == "Left" then -1 else 1
	local starts = { { 60, 0, 10 * s, 40, 0, -20, 0 }, { 90, 40 * s, 0, 20, 90 * s, 0, 0 }, { 90, -40 * s, 0, 20, 90 * s, -60, 0 },
		{ 150, 0, 10 * s, 60, 0, 0, 0 }, { 20, 30 * s, 10 * s, 60, 0, -60, 0 }, { 90, 60 * s, 0, 5, 0, 0, 0 }, { 0, -40 * s, 90 * s, 140, 0, 0, 0 } }
	if seed then table.insert(starts, 1, seed) end
	local best, p = math.huge, nil
	for _, st in starts do
		local c = cost(st)
		if c < best then best, p = c, table.clone(st) end
	end
	local step = 20
	for _ = 1, 200 do
		local improved = false
		for idx = 1, 7 do
			for _, d in { 1, -1 } do
				local q = table.clone(p)
				q[idx] += d * step
				local c = cost(q)
				if c < best then best, p, improved = c, q, true end
			end
		end
		if not improved then
			step /= 2
			if step < 0.08 then break end
		end
	end
	poses[code .. "S"] = { p[1], p[2], p[3] }
	poses[code .. "E"] = { p[4], p[5], 0 }
	poses[code .. "W"] = { p[6], 0, p[7] }
	return (gripOf(ut, side, p).Position - target).Magnitude, p
end
P.SolveArm = solveArm

-- feet for a stance: front (left) foot and back (right) foot, both turned `yaw` degrees; returns leg poses
local function legs(lt, front, back, yaw, seeds)
	local R = L.Rest
	local feet = {
		Left = { pos = Vector3.new(R.Left.X + front[1], L.Ground, front[2]), yaw = yaw + 10 },
		Right = { pos = Vector3.new(R.Right.X + back[1], L.Ground, back[2]), yaw = yaw - 25 },
	}
	return L.SolveLegs(lt, feet, seeds)
end

local function K(t, p, e, reset) return { t = t, p = p, e = e, reset = reset } end
local function M(...)
	local out = {}
	for _, t in { ... } do for k, v in t do out[k] = if type(v) == "table" then table.clone(v) else v end end
	return out
end
local LEGJ = { "LT", "RH", "RK", "RA", "LH", "LK", "LA" }

-- the upper-body twin of a full-body animation: no hips or legs, the hips' turn moves into the waist
local function moveTwin(def)
	local keys = {}
	for _, k in def.keys do
		local p = {}
		for j, v in k.p do p[j] = table.clone(v) end
		local lt = p.LT
		if lt then
			local ut = p.UT or { 0, 0, 0 }
			p.UT = { (ut[1] or 0) + (lt[1] or 0), (ut[2] or 0) + (lt[2] or 0), ut[3] or 0 }
		end
		for _, j in LEGJ do p[j] = nil end
		table.insert(keys, { t = k.t, e = k.e, p = p, reset = k.reset })
	end
	return { type = def.type, name = def.name .. "Move", loop = def.loop, prio = def.prio, keys = keys, marks = def.marks }
end

------------------------------------------------------------------------------------------------------
-- MOVEMENT
------------------------------------------------------------------------------------------------------
local function movement(out, report)
	local walk, ew = L.Cycle("Movement", "Walk", {
		len = 0.74, stride = 1.2, lift = 0.62, bob = 0.1, lean = 7, twist = 11, sway = 3, drop = 0.2,
		arm = 36, elbow = 22, heel = 16, toeOff = 32, stanceFrac = 0.6, footOut = 5, keys = 16,
	})
	local run, er = L.Cycle("Movement", "Run", {
		len = 0.5, stride = 1.6, lift = 1.2, bob = 0.17, lean = 22, twist = 17, sway = 3, drop = 0.36,
		arm = 72, elbow = 92, heel = 6, toeOff = 46, stanceFrac = 0.38, footOut = 3, keys = 16,
	})
	local crouch, ec = L.Cycle("Movement", "CrouchWalk", {
		len = 0.88, stride = 0.8, lift = 0.32, bob = 0.05, lean = 18, twist = 8, sway = 2, drop = 0.72,
		arm = 16, elbow = 48, heel = 8, toeOff = 22, stanceFrac = 0.62, footOut = 8, width = 0.14, keys = 16,
	})
	table.insert(out, walk)
	table.insert(out, run)
	table.insert(out, crouch)
	table.insert(report, string.format("cycles foot err walk %.2f run %.2f crouch %.2f", ew, er, ec))

	-- combat-ready idle: weight low, left foot a little forward, breathing (3 s)
	local seeds = {}
	local function idleKey(breath)
		local lt = { -3, 6, 0, 0, -0.14 - breath * 0.03, 0 }
		local lg = legs(lt, { -0.08, -0.3 }, { 0.1, 0.32 }, -6, seeds)
		return M(lg, {
			LT = lt, UT = { -4 + breath * 2.5, -6, 0 }, HD = { 4 - breath * 2, 2, 0 },
			RS = { 4 + breath * 2, 0, 8 }, RE = { 14 + breath * 3 }, RW = { 0 },
			LS = { 4 + breath * 2, 0, -8 }, LE = { 14 + breath * 3 }, LW = { 0 },
		})
	end
	table.insert(out, { type = "Movement", name = "Idle", loop = true, prio = "Core", keys = {
		K(0, idleKey(0), "InOut", true), K(1.5, idleKey(1), "InOut", true), K(3.0, idleKey(0), nil, true),
	} })
	local cseeds = {}
	local function crouchKey(breath)
		local lt = { -12, 4, 0, 0, -0.8 - breath * 0.04, 0.05 }
		local lg = legs(lt, { -0.1, -0.45 }, { 0.12, 0.35 }, -4, cseeds)
		return M(lg, { LT = lt, UT = { -14 + breath * 2, -4, 0 }, HD = { 16, 2, 0 }, RS = { 18, 0, 12 }, RE = { 44 }, LS = { 18, 0, -12 }, LE = { 44 } })
	end
	table.insert(out, { type = "Movement", name = "CrouchIdle", loop = true, prio = "Core", keys = {
		K(0, crouchKey(0), "InOut", true), K(1.3, crouchKey(1), "InOut", true), K(2.6, crouchKey(0), nil, true),
	} })

	-- jump: crouch, spring (arms swing up), tuck
	local SPRING = { LT = { 6, 0, 0, 0, 0.15, 0 }, UT = { 6 }, HD = { -8 }, RH = { -6 }, RK = { -4 }, RA = { 30 }, LH = { 8 }, LK = { -10 }, LA = { 28 },
		RS = { 165, 0, 14 }, RE = { 12 }, RW = { 0 }, LS = { 165, 0, -14 }, LE = { 12 }, LW = { 0 } }
	local TUCK = { LT = { -6, 0, 0, 0, 0.05, 0 }, UT = { -6 }, HD = { 8 }, RH = { 70 }, RK = { -95 }, RA = { 20 }, LH = { 18 }, LK = { -60 }, LA = { 18 },
		RS = { 60, 0, 55 }, RE = { 30 }, RW = { 0 }, LS = { 60, 0, -55 }, LE = { 30 }, LW = { 0 } }
	table.insert(out, { type = "Movement", name = "JumpStart", prio = "Core", keys = {
		K(0, { LT = { -10, 0, 0, 0, -0.42, 0 }, UT = { -14 }, HD = { 6 }, RH = { 40 }, RK = { -72 }, RA = { 30 }, LH = { 40 }, LK = { -72 }, LA = { 30 },
			RS = { -40, 0, 10 }, RE = { 25 }, RW = { 0 }, LS = { -40, 0, -10 }, LE = { 25 }, LW = { 0 } }, "Lin", true),
		K(0.1, SPRING, "Out", true),
		K(0.32, TUCK, nil, true),
	}, marks = { { 0, "Jump" } } })
	table.insert(out, { type = "Movement", name = "Fall", loop = true, prio = "Core", keys = {
		K(0, TUCK, "InOut", true),
		K(0.35, M(TUCK, { RH = { 50 }, RK = { -70 }, LH = { 30 }, LK = { -80 }, RS = { 72, 0, 62 }, LS = { 72, 0, -62 }, UT = { -4 } }), "InOut", true),
		K(0.7, TUCK, nil, true),
	} })
	table.insert(out, { type = "Movement", name = "Land", prio = "Core", keys = {
		K(0, { LT = { -14, 0, 0, 0, -0.7, 0 }, UT = { -20 }, HD = { 12 }, RH = { 58 }, RK = { -98 }, RA = { 34 }, LH = { 58 }, LK = { -98 }, LA = { 34 },
			RS = { 30, 0, 32 }, RE = { 36 }, RW = { 0 }, LS = { 30, 0, -32 }, LE = { 36 }, LW = { 0 } }, nil, true),
		K(0.1, { LT = { -11, 0, 0, 0, -0.55, 0 }, UT = { -15 }, HD = { 9 }, RH = { 50 }, RK = { -86 }, RA = { 30 }, LH = { 50 }, LK = { -86 }, LA = { 30 },
			RS = { 20, 0, 22 }, RE = { 30 }, RW = { 0 }, LS = { 20, 0, -22 }, LE = { 30 }, LW = { 0 } }, "InOut", true),
		K(0.34, idleKey(0), nil, true),
	}, marks = { { 0, "Land" } } })
end

------------------------------------------------------------------------------------------------------
-- BOW (left hand holds the bow; grip frame: +Y up the limb, -Z along the arrow)
------------------------------------------------------------------------------------------------------
local REST = Vector3.new(0, 0.18, -0.14) -- arrow rest in the bow's grip space
local function bowKeys(report)
	local seeds = { L = nil, R = nil, legs = {} }
	local worst = 0
	-- body: total turn (degrees, negative = left shoulder toward the target), share in the hips, crouch
	local function body(turn, drop, lean, headYaw, headPitch)
		local lt = { lean * 0.4, turn * 0.45, 0, 0, -drop, 0 }
		local p = { LT = lt, UT = { lean * 0.6, turn * 0.55, 0 }, HD = { headPitch or 0, headYaw or -turn * 0.85, 0 } }
		local lg = legs(lt, { -0.2, -0.45 }, { 0.3, 0.42 }, turn * 0.7, seeds.legs)
		for k, v in lg do p[k] = v end
		return p
	end
	local function arms(p, bowPos, bowUp, bowLook, handPos, handUp)
		local e1, sl = solveArm(p, "Left", bowPos, bowUp, bowLook, { up = 0.9, look = 0.9 }, seeds.L)
		seeds.L = sl
		local e2, sr = solveArm(p, "Right", handPos, handUp, nil, { up = 0.25 }, seeds.R)
		seeds.R = sr
		worst = math.max(worst, e1, e2)
		return p
	end
	-- the aim line runs from the anchor (right side of the jaw) straight forward
	local function anchorOf(p)
		local h = head(p)
		return (h * CFrame.new(0.32, -0.32, 0.05)).Position
	end
	-- bow grip on the aim line, as far forward as the straight left arm reaches
	local function bowOnLine(p, anchor, reach)
		local sh = shoulder(p, "Left")
		local dir = Vector3.new(0, 0, -1)
		local best, bestD = math.huge, 1.5
		for d = 0.8, 3.5, 0.02 do
			local rest = anchor + dir * d
			local grip = rest - REST.Y * Vector3.yAxis
			local err = math.abs((grip - sh).Magnitude - reach)
			if err < best then best, bestD = err, d end
		end
		local grip = anchor + dir * bestD - Vector3.new(0, REST.Y, 0)
		return { grip.X, grip.Y, grip.Z }
	end

	-- idle: bow low at the left side, pointing down and forward; right hand relaxed
	local function idle(b)
		local p = { UT = { -2, -8, 0 }, HD = { 2, 6, 0 } }
		local e = solveArm(p, "Left", { -1.05, -0.05 - b * 0.03, -0.55 }, { 0.15, 0.85, -0.5 }, { 0.25, -0.35, -0.9 }, { up = 0.8, look = 0.5 })
		worst = math.max(worst, e)
		p.RS = { 6 + b * 2, 0, 10 }
		p.RE = { 22 + b * 3 }
		p.RW = { 0 }
		return p
	end
	local IDLE, IDLE2 = idle(0), idle(1)

	-- draw stages (full body)
	local quiver = body(-25, 0.12, -3, 15, -4)
	arms(quiver, { -0.95, 0.35, -0.9 }, { 0.3, 0.8, -0.5 }, { 0.2, -0.3, -0.93 }, { 0.55, 1.75, 0.55 }, { 0, 1, 0 })
	local nock = body(-55, 0.16, -6, 45, 6)
	local nb = { -0.45, 0.75, -1.55 }
	arms(nock, nb, { 0.55, 0.83, 0 }, { 0, 0, -1 }, { nb[1] + 0.1, nb[2] + 0.35, nb[3] + 0.75 }, { 0, 0.2, -1 })
	local half = body(-75, 0.18, -4, 68, 2)
	local ha = anchorOf(half)
	local hb = bowOnLine(half, ha, 2.05)
	arms(half, hb, { 0.12, 1, 0 }, { 0, 0, -1 }, { ha.X - 0.05, ha.Y - 0.02, ha.Z - 0.85 }, { 0, 0, -1 })
	local full = body(-82, 0.2, -3, 74, 2)
	local fa = anchorOf(full)
	local fb = bowOnLine(full, fa, 2.12)
	arms(full, fb, { 0.1, 1, 0 }, { 0, 0, -1 }, { fa.X, fa.Y, fa.Z }, { 0, 0, -1 })
	local breath = M(full, { UT = { full.UT[1] - 1.2, full.UT[2], 0 } })
	arms(breath, { fb[1], fb[2] + 0.03, fb[3] }, { 0.1, 1, 0 }, { 0, 0, -1 }, { fa.X, fa.Y + 0.02, fa.Z + 0.02 }, { 0, 0, -1 })
	-- release: the drawing hand flies back past the ear and opens, the bow arm pushes on through
	local loose = M(full, {})
	arms(loose, { fb[1] - 0.05, fb[2] - 0.08, fb[3] - 0.08 }, { 0.25, 0.97, 0.1 }, { 0, -0.15, -1 }, { fa.X + 0.3, fa.Y + 0.08, fa.Z + 0.55 }, { 0.3, 0.5, 0.8 })
	local follow = M(full, { UT = { full.UT[1] + 2, full.UT[2] + 4, 0 } })
	arms(follow, { fb[1] - 0.05, fb[2] - 0.12, fb[3] - 0.05 }, { 0.3, 0.95, 0.1 }, { 0, -0.2, -1 }, { fa.X + 0.4, fa.Y + 0.05, fa.Z + 0.7 }, { 0.3, 0.2, 0.9 })

	local out = {}
	local function A(name, opts, keys, marks)
		local d = { type = "Bow", name = name, loop = opts.loop, prio = opts.prio, keys = keys, marks = marks }
		table.insert(out, d)
		return d
	end
	A("Idle", { loop = true, prio = "Idle" }, { K(0, IDLE, "InOut"), K(1.2, IDLE2, "InOut"), K(2.4, IDLE) })
	local equipStart = { UT = { 0, 10, 0 } }
	worst = math.max(worst, (solveArm(equipStart, "Left", { -0.6, 1.4, 0.6 }, { 0.6, 0.2, 0.8 }, { 0.5, -0.8, 0 }, nil)))
	equipStart.RS = { 0, 0, 10 }; equipStart.RE = { 20 }; equipStart.RW = { 0 }
	A("Equip", { prio = "Movement" }, { K(0, equipStart), K(0.32, IDLE, nil, true) }, { { 0.02, "Equip" } })
	local draw = A("Draw", { prio = "Action" }, {
		K(0, M(IDLE, { LT = { 0, 0, 0, 0, 0, 0 }, RH = { 0 }, RK = { 0 }, RA = { 0 }, LH = { 0 }, LK = { 0 }, LA = { 0 } }), "InOut", true),
		K(0.18, quiver, "InOut", true),
		K(0.32, nock, "InOut", true),
		K(0.44, half, "InOut", true),
		K(0.68, full, "Out", true),
		K(0.8, breath, nil, true),
	}, { { 0.18, "Grab" }, { 0.3, "Nock" }, { 0.34, "DrawStart" }, { 0.68, "FullDraw" } })
	local aim = A("AimHold", { loop = true, prio = "Action" }, { K(0, breath, "InOut", true), K(0.9, full, "InOut", true), K(1.8, breath, nil, true) })
	local release = A("Release", { prio = "Action" }, {
		K(0, breath, "Lin", true),
		K(0.05, loose, "Out", true),
		K(0.28, follow, "InOut", true),
		K(0.58, M(IDLE, { LT = { 0, 0, 0, 0, 0, 0 }, RH = { 0 }, RK = { 0 }, RA = { 0 }, LH = { 0 }, LK = { 0 }, LA = { 0 } }), nil, true),
	}, { { 0.01, "Release" } })
	local quick = A("QuickShot", { prio = "Action" }, {
		K(0, nock, "InOut", true),
		K(0.16, half, "Out", true),
		K(0.24, full, "Lin", true),
		K(0.28, loose, "Out", true),
		K(0.5, nock, nil, true),
	}, { { 0, "DrawStart" }, { 0.25, "Release" } })
	for _, d in { draw, aim, release, quick } do table.insert(out, moveTwin(d)) end
	table.insert(report, string.format("bow worst hand error %.2f", worst))
	return out
end

------------------------------------------------------------------------------------------------------
-- CROSSBOWS (grip frame: +Y toward the muzzle, -Z down; left hand forward under the stock)
------------------------------------------------------------------------------------------------------
local function crossbowKeys(report, typeName, offset)
	local worst = 0
	local seeds = { legs = {} }
	local function key(pos, dir, ut, hd, stance, extra)
		local p = { UT = ut, HD = hd }
		if stance then
			local lt = { stance.lean * 0.4, stance.turn * 0.4, 0, 0, -stance.drop, stance.pz or 0 }
			p.LT = lt
			p.UT = { ut[1] - stance.lean * 0.4, ut[2] - stance.turn * 0.4, ut[3] or 0 }
			for k, v in legs(lt, stance.front or { -0.15, -0.5 }, stance.back or { 0.22, 0.42 }, stance.turn * 0.5, seeds.legs) do p[k] = v end
		end
		for k, v in extra or {} do p[k] = v end
		local posErr, handErr
		posErr, handErr, seeds.sw = L.SwordPose(p, { space = "root", pos = pos, dir = dir, edge = { 0, -1, 0 }, edgeWeight = 1.6 }, offset, seeds.sw)
		worst = math.max(worst, posErr, handErr)
		return p
	end
	local AIMST = { turn = -18, drop = 0.2, lean = -6 }
	local IDLE = key({ 0.55, -0.05, -0.75 }, { -0.1, -0.4, -0.9 }, { -2, -6, 0 }, { 2, 4, 0 })
	local IDLE2 = key({ 0.55, -0.08, -0.75 }, { -0.1, -0.42, -0.9 }, { -3, -6, 0 }, { 3, 4, 0 })
	local AIM = key({ 0.38, 1.02, -0.8 }, { -0.04, 0.02, -1 }, { -4, -18, 0 }, { -6, 16, -12 }, AIMST)
	local AIM2 = key({ 0.38, 1.0, -0.8 }, { -0.04, 0.01, -1 }, { -5, -18, 0 }, { -6, 16, -12 }, AIMST)
	local KICK = key({ 0.38, 1.14, -0.6 }, { -0.04, 0.24, -0.97 }, { 6, -18, 0 }, { -14, 16, -10 }, { turn = -18, drop = 0.18, lean = 4 })
	local SETTLE = key({ 0.38, 1.0, -0.76 }, { -0.04, -0.03, -1 }, { -6, -18, 0 }, { -5, 16, -12 }, AIMST)
	local NOSEDOWN = key({ 0.35, 0.2, -0.95 }, { -0.05, -0.85, -0.5 }, { -24, -10, 0 }, { 22, 6, 0 }, { turn = -10, drop = 0.42, lean = -18 })
	local HAUL = key({ 0.3, 0.55, -0.45 }, { -0.05, -0.75, -0.65 }, { 10, -8, 0 }, { 8, 6, 0 }, { turn = -10, drop = 0.36, lean = 6, pz = 0.1 })
	local LOAD = key({ 0.3, 0.6, -0.95 }, { -0.1, 0.1, -1 }, { -12, -6, 0 }, { 26, 4, 0 }, { turn = -10, drop = 0.24, lean = -10 })
	local LOAD2 = key({ 0.3, 0.52, -0.95 }, { -0.1, 0.06, -1 }, { -14, -6, 0 }, { 28, 4, 0 }, { turn = -10, drop = 0.26, lean = -12 })
	local EQUIP = key({ 1.0, -0.3, -0.25 }, { 0, -0.95, -0.3 }, { 0, 8, 0 }, { 0, 0, 0 })

	local out = {}
	local function A(name, opts, keys, marks)
		local d = { type = typeName, name = name, loop = opts.loop, prio = opts.prio, keys = keys, marks = marks }
		table.insert(out, d)
		return d
	end
	local upperIdle, upperIdle2 = M(IDLE), M(IDLE2)
	A("Idle", { loop = true, prio = "Idle" }, { K(0, upperIdle, "InOut", true), K(1.1, upperIdle2, "InOut", true), K(2.2, upperIdle, nil, true) })
	A("Equip", { prio = "Movement" }, { K(0, EQUIP, nil, true), K(0.3, upperIdle, nil, true) }, { { 0.02, "Equip" } })
	local aim = A("Aim", { loop = true, prio = "Action" }, { K(0, AIM, "InOut", true), K(0.8, AIM2, "InOut", true), K(1.6, AIM, nil, true) })
	local fire = A("Fire", { prio = "Action2" }, {
		K(0, AIM, "Lin", true), K(0.035, KICK, "Out", true), K(0.16, SETTLE, "InOut", true), K(0.38, AIM, nil, true),
	}, { { 0, "Fire" } })
	local reload = A("Reload", { prio = "Action" }, {
		K(0, AIM, "InOut", true),
		K(0.24, NOSEDOWN, "InOut", true),
		K(0.36, NOSEDOWN, "In", true),
		K(0.62, HAUL, "Out", true),
		K(0.82, LOAD, "InOut", true),
		K(0.98, LOAD2, "InOut", true),
		K(1.12, LOAD, "InOut", true),
		K(1.36, AIM, nil, true),
	}, { { 0.05, "ReloadStart" }, { 0.6, "Cock" }, { 0.98, "BoltIn" }, { 1.3, "Ready" } })
	for _, d in { aim, fire, reload } do table.insert(out, moveTwin(d)) end
	table.insert(report, string.format("%s worst grip/hand error %.2f", typeName, worst))
	return out
end

------------------------------------------------------------------------------------------------------
-- HAND CROSSBOW (one hand; the left arm is free for the shield): arm out straight at eye level when aiming,
-- a wrist kick when it fires, the left hand hauls the string back to reload.
------------------------------------------------------------------------------------------------------
local function handCrossbowKeys(report)
	local worst = 0
	local seeds = { legs = {} }
	local function key(pos, dir, ut, hd, stance, leftPos)
		local p = { UT = ut, HD = hd, LS = { 12, 0, -14 }, LE = { 30 }, LW = { 0 } }
		if stance then
			local lt = { stance.lean * 0.4, stance.turn * 0.4, 0, 0, -stance.drop, 0 }
			p.LT = lt
			p.UT = { ut[1] - stance.lean * 0.4, ut[2] - stance.turn * 0.4, ut[3] or 0 }
			for k, v in legs(lt, { -0.15, -0.5 }, { 0.25, 0.42 }, stance.turn * 0.5, seeds.legs) do p[k] = v end
		end
		local e
		e, _, seeds.sw = L.SwordPose(p, { space = "root", pos = pos, dir = dir, edge = { 0, -1, 0 }, edgeWeight = 1.6 }, nil, seeds.sw)
		worst = math.max(worst, e)
		if leftPos then
			local e2 = solveArm(p, "Left", leftPos, nil, nil, nil)
			worst = math.max(worst, e2)
		end
		return p
	end
	local ST = { turn = -30, drop = 0.18, lean = -4 }
	local IDLE = key({ 0.75, 0.55, -0.95 }, { -0.05, -0.15, -1 }, { -2, -8, 0 }, { 2, 6, 0 })
	local IDLE2 = key({ 0.75, 0.5, -0.95 }, { -0.05, -0.17, -1 }, { -3, -8, 0 }, { 3, 6, 0 })
	local AIM = key({ 0.55, 1.3, -1.75 }, { -0.12, 0.02, -1 }, { -2, -30, 0 }, { -2, 28, 0 }, ST)
	local KICK = key({ 0.55, 1.5, -1.55 }, { -0.12, 0.4, -0.9 }, { 4, -30, 0 }, { -6, 28, 0 }, ST)
	local PULLA = key({ 0.35, 0.75, -0.85 }, { -0.4, 0.5, -0.75 }, { -6, 10, 0 }, { 14, -6, 0 }, nil, { 0.25, 1.05, -1.4 })
	local PULLB = key({ 0.35, 0.72, -0.85 }, { -0.4, 0.5, -0.75 }, { -4, 12, 0 }, { 14, -6, 0 }, nil, { 0.1, 0.85, -0.55 })
	local out = {}
	local function A(name, opts, keys, marks)
		local d = { type = "HandCrossbow", name = name, loop = opts.loop, prio = opts.prio, keys = keys, marks = marks }
		table.insert(out, d)
		return d
	end
	A("Idle", { loop = true, prio = "Idle" }, { K(0, IDLE, "InOut", true), K(1.0, IDLE2, "InOut", true), K(2.0, IDLE, nil, true) })
	A("Equip", { prio = "Movement" }, { K(0, key({ 1.1, -0.2, -0.3 }, { 0, -0.9, -0.4 }, { 0, 6, 0 }, { 0, 0, 0 }), nil, true), K(0.25, IDLE, nil, true) }, { { 0.02, "Equip" } })
	local aim = A("Aim", { prio = "Action" }, { K(0, IDLE, "Out", true), K(0.1, AIM, nil, true) })
	local fire = A("Fire", { prio = "Action" }, { K(0, AIM, "Lin", true), K(0.035, KICK, "Out", true), K(0.22, AIM, "InOut", true), K(0.36, IDLE, nil, true) }, { { 0, "Fire" } })
	local reload = A("Reload", { prio = "Action" }, {
		K(0, IDLE, "InOut", true), K(0.18, PULLA, "In", true), K(0.4, PULLB, "Out", true), K(0.6, IDLE, nil, true),
	}, { { 0.16, "ReloadStart" }, { 0.4, "Cock" }, { 0.58, "Ready" } })
	for _, d in { aim, fire } do table.insert(out, moveTwin(d)) end
	table.insert(report, string.format("HandCrossbow worst error %.2f", worst))
	return out
end

------------------------------------------------------------------------------------------------------
-- BUILD: everything, in the order it is written into WeaponKit.Animations (later replaces earlier)
------------------------------------------------------------------------------------------------------
local LIGHT_HOLD, HEAVY_HOLD = 0.07, 0.12
local function holdFor(name)
	if name:match("^Heavy") or name:match("^Finisher") or name:match("^Draw") then return HEAVY_HOLD end
	return LIGHT_HOLD
end

function P.Build()
	P.ApplyStances()
	local report = {}
	local all = {}
	local function add(list)
		for _, d in list do table.insert(all, d) end
	end
	-- 1. the original melee sets (Sword, Axe, Spear, Mace, Dagger) + shields, thrown, actions: AnimDefs then pass 3
	add(require(src.AnimDefs))
	local p3 = require(src.AnimPass3)
	add(p3.defs)
	-- pass 3's "<name>Move" twins of the melee attacks (the upper-body AnimDefs versions)
	local D = require(src.AnimDefs)
	for _, key in p3.moveVariants do
		local t, n = key:match("([^/]+)/(.+)")
		for _, d in D do
			if d.type == t and d.name == n then
				local c = { type = d.type, name = d.name .. "Move", loop = d.loop, prio = d.prio, keys = {}, marks = d.marks }
				for _, k in d.keys do table.insert(c.keys, { t = k.t, e = k.e, p = k.p, reset = k.reset }) end
				table.insert(all, c)
			end
		end
	end
	-- 2. sword types and the MLS Library types (their attacks go through LegLayer.Attack with the new stances)
	local SA = require(src.SwordAnims)
	local sdefs = SA.Build()
	add(sdefs)
	local LA = require(src.LibraryAnims)
	local ldefs = LA.Build()
	add(ldefs)
	-- 3. new movement, bow, crossbows
	movement(all, report)
	add(bowKeys(report))
	add(crossbowKeys(report, "Crossbow", 0.85))
	add(crossbowKeys(report, "Repeater", 0.9))
	add(handCrossbowKeys(report))
	-- keep only the last definition of each type/name
	local last, kept = {}, {}
	for i, d in all do last[d.type .. "/" .. d.name] = i end
	for i, d in all do
		if last[d.type .. "/" .. d.name] == i then table.insert(kept, d) end
	end
	-- 4. snap and hold on every melee attack (full-body and Move twins)
	local snapped = 0
	for _, d in kept do
		local before = #d.keys
		local resolved = d
		-- defs with partial keys must be resolved before inserting a held copy
		if not d.loop and d.marks then
			local keys = B.Resolve(d)
			local newKeys = {}
			for _, k in keys do table.insert(newKeys, { t = k.t, e = k.e, p = k.poses, reset = true }) end
			resolved.keys = newKeys
			P.Snap(resolved, holdFor(d.name))
			if #resolved.keys > before then snapped += 1 end
		end
	end
	table.insert(report, "snapped " .. snapped .. " attacks, total " .. #kept .. " animations")
	return kept, report
end

return P
