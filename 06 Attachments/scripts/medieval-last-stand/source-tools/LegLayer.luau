--!nonstrict
-- LegLayer (EDIT-TIME TOOL, not used by the running game). Pass 3 of the animations (2026-11-19).
-- The owner: "the top is good but the bottom is really bad, the legs need to work with the body".
-- This works the legs out from the upper body with real geometry (the PreviewRig's joints):
--   * L.SolveLegs(lt, feet) - 2-bone IK: hip and knee angles that put each ankle exactly on its target, plus the
--     ankle angle that keeps the foot flat (or rolled for heel strike / toe off). Targets are in root space.
--   * L.Attack(def, opts) - turns an upper-body attack into a full-body one: the hips take part of the waist
--     twist and lean, the body drops into a fighting stance on the wind-up, and the front (left) foot steps into
--     the hit. First and last keys stay neutral so it blends with idle.
--   * L.Cycle(...) - walk / run / crouch cycles built from foot paths (stance slides back, swing lifts and
--     reaches), pelvis bob, sway and twist, arms swinging against the legs. 16 keys per cycle, so it is smooth.
local B = require(script.Parent.AnimBuilder)

local L = {}

local rig = script.Parent.PreviewRig
local J = {}
for _, d in rig:GetDescendants() do
	if d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
		J[d.Name] = { a0 = d.Attachment0.CFrame, a1 = d.Attachment1.CFrame }
	elseif d:IsA("Motor6D") then
		J[d.Name] = { a0 = d.C0, a1 = d.C1 }
	end
end

local function joint(parent, name, pose)
	local j = J[name]
	return parent * j.a0 * pose * j.a1:Inverse()
end

local function rad(v) return CFrame.fromOrientation(math.rad(v[1] or 0), math.rad(v[2] or 0), math.rad(v[3] or 0)) end

-- Ankle joint position (root space) for a leg pose.
local function ankleOf(ltf, side, hip, knee)
	local ul = joint(ltf, side .. "Hip", rad(hip))
	local ll = joint(ul, side .. "Knee", rad(knee))
	return (ll * J[side .. "Ankle"].a0), ll
end

local REST = {}
for _, side in { "Left", "Right" } do
	local a = ankleOf(joint(CFrame.identity, "Root", CFrame.identity), side, { 0, 0, 0 }, { 0, 0, 0 })
	REST[side] = a.Position
end
L.Rest = REST
L.Ground = REST.Left.Y -- ankle height when standing

-- Solve one leg. hy = hip yaw (degrees, chosen by the caller so the knee points over the foot).
local function solveLeg(ltf, side, target: Vector3, hy: number, seed)
	local p = { seed and seed[1] or 15, hy, seed and seed[3] or 0, seed and seed[4] or -25 }
	local function cost(q)
		if q[4] > 0 then return 1e9 end
		local a = ankleOf(ltf, side, { q[1], q[2], q[3] }, { q[4], 0, 0 })
		return (a.Position - target).Magnitude
	end
	local best = cost(p)
	local step = 12
	for _ = 1, 60 do
		local improved = false
		for _, idx in { 1, 3, 4 } do
			for _, dir in { 1, -1 } do
				local q = table.clone(p)
				q[idx] += dir * step
				local c = cost(q)
				if c < best then
					best, p, improved = c, q, true
				end
			end
		end
		if not improved then
			step /= 2
			if step < 0.05 then break end
		end
	end
	return p, best
end

-- feet = { Left = { pos = Vector3, yaw = deg, pitch = deg }, Right = {...} }; lt = LT pose table {x,y,z,px,py,pz}
-- Returns pose tables for LH LK LA RH RK RA, and the worst ankle error.
function L.SolveLegs(lt, feet, seeds)
	local ltf = joint(CFrame.identity, "Root", B.cf(lt))
	local ltYaw = lt[2] or 0
	local out, worst = {}, 0
	for side, f in feet do
		local code = side:sub(1, 1)
		local hy = (f.yaw or 0) - ltYaw
		local q, err = solveLeg(ltf, side, f.pos, hy, seeds and seeds[side])
		worst = math.max(worst, err)
		local _, ll = ankleOf(ltf, side, { q[1], q[2], q[3] }, { q[4], 0, 0 })
		-- ankle: whatever turns the foot to the wanted yaw and pitch (flat = 0)
		local want = CFrame.fromOrientation(0, math.rad(f.yaw or 0), 0) * CFrame.fromOrientation(math.rad(f.pitch or 0), 0, 0)
		local a = J[side .. "Ankle"]
		local pose = (ll * a.a0).Rotation:Inverse() * want * a.a1.Rotation
		local ax, ay, az = pose:ToOrientation()
		out[code .. "H"] = { q[1], q[2], q[3] }
		out[code .. "K"] = { q[4], 0, 0 }
		out[code .. "A"] = { math.deg(ax), math.deg(ay), math.deg(az) }
		if seeds then seeds[side] = q end
	end
	return out, worst
end

local UPPER = { "UT", "HD", "RS", "RE", "RW", "LS", "LE", "LW" }

-- TWO HANDS (2026-11-19, swords pass): put the left hand on the hilt below the right hand.
-- poses: an upper-body key (UT, RS, RE, RW and optional LT); offset: studs along the blade from the right hand's
-- grip to the left hand's grip (negative = toward the pommel). Fills LS, LE, LW; returns the error in studs.
local RGRIP = rig.RightHand.RightGripAttachment.CFrame
local LGRIP = rig.LeftHand.LeftGripAttachment.CFrame
local function upperTorso(poses)
	local ltf = joint(CFrame.identity, "Root", B.cf(poses.LT or { 0, 0, 0 }))
	return joint(ltf, "Waist", rad(poses.UT or { 0, 0, 0 }))
end
function L.RightGrip(poses): CFrame
	local ut = upperTorso(poses)
	local ua = joint(ut, "RightShoulder", rad(poses.RS or { 0, 0, 0 }))
	local la = joint(ua, "RightElbow", rad(poses.RE or { 0, 0, 0 }))
	local hand = joint(la, "RightWrist", rad(poses.RW or { 0, 0, 0 }))
	return hand * RGRIP
end
function L.TwoHand(poses, offset: number, seed)
	local grip = L.RightGrip(poses)
	local target = (grip * CFrame.new(0, offset, 0)).Position
	local ut = upperTorso(poses)
	local function leftAt(q)
		local ua = joint(ut, "LeftShoulder", rad({ q[1], q[2], q[3] }))
		local la = joint(ua, "LeftElbow", rad({ q[4], 0, 0 }))
		local hand = joint(la, "LeftWrist", rad({ 0, 0, 0 }))
		return (hand * LGRIP).Position
	end
	local p = seed and table.clone(seed) or { 60, -30, -10, 60 }
	local function cost(q)
		if q[4] < 0 or q[4] > 150 then return 1e9 end
		return (leftAt(q) - target).Magnitude
	end
	local best = cost(p)
	-- a few starts so the arm does not get stuck behind the back
	for _, start in { { 90, -40, 0, 40 }, { 40, -60, -20, 90 }, { 120, -20, 10, 20 }, { 10, -70, -30, 110 } } do
		local c = cost(start)
		if c < best then best, p = c, table.clone(start) end
	end
	local step = 16
	for _ = 1, 90 do
		local improved = false
		for idx = 1, 4 do
			for _, dir in { 1, -1 } do
				local q = table.clone(p)
				q[idx] += dir * step
				local c = cost(q)
				if c < best then best, p, improved = c, q, true end
			end
		end
		if not improved then
			step /= 2
			if step < 0.1 then break end
		end
	end
	poses.LS = { p[1], p[2], p[3] }
	poses.LE = { p[4] }
	poses.LW = { 0 }
	return best, p
end

-- SWORD POSE (two-handed weapons): say where the sword is and let both arms hold it.
-- sw = { pos = {x,y,z}, dir = {x,y,z}, edge = {x,y,z}? } in UPPER TORSO space (x right, y up, -z forward):
-- pos = the right hand's grip, dir = where the blade points, edge = which way the cutting edge faces.
-- Fills RS, RE, RW (right arm reaches the grip and turns the blade) and then the left arm (TwoHand).
function L.SwordPose(poses, sw, offset: number?, seed)
	local ut = upperTorso(poses)
	-- space "root": pos/dir/edge in the fighter's own space (x right, y up, -z forward, origin at the root part)
	local frame = if sw.space == "root" then CFrame.identity else ut
	local target = frame * Vector3.new(sw.pos[1], sw.pos[2], sw.pos[3])
	local dir = frame:VectorToWorldSpace(Vector3.new(sw.dir[1], sw.dir[2], sw.dir[3]).Unit)
	local e = sw.edge or { 0, 0, -1 }
	local edge = frame:VectorToWorldSpace(Vector3.new(e[1], e[2], e[3]))
	edge = edge - dir * edge:Dot(dir)
	edge = if edge.Magnitude > 0.05 then edge.Unit else nil
	local function gripOf(q)
		local ua = joint(ut, "RightShoulder", rad({ q[1], q[2], q[3] }))
		local la = joint(ua, "RightElbow", rad({ q[4], q[5], 0 }))
		local hand = joint(la, "RightWrist", rad({ q[6], 0, q[7] }))
		return hand * RGRIP
	end
	local function cost(q)
		if q[4] < 0 or q[4] > 150 then return 1e9 end
		local g = gripOf(q)
		local c = (g.Position - target).Magnitude + 0.8 * (1 - g.UpVector:Dot(dir))
		-- sw.edgeWeight: how much the edge direction counts against reaching the grip (0.35 = the sword sets)
		if edge then c += (sw.edgeWeight or 0.35) * (1 - g.LookVector:Dot(edge)) end
		return c
	end
	local best, p = math.huge, nil
	local starts = { { 60, 0, 10, 40, 0, -20, 0 }, { 90, 40, 0, 40, 90, 0, 0 }, { 90, -40, 0, 20, 90, -60, 0 }, { 150, 0, 10, 60, 0, 0, 0 }, { 20, 30, 10, 60, 0, -60, 0 }, { 40, -20, 20, 70, 0, -10, 0 } }
	if seed then table.insert(starts, 1, seed) end
	for _, s in starts do
		local c = cost(s)
		if c < best then best, p = c, table.clone(s) end
	end
	local step = 20
	for _ = 1, 160 do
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
			if step < 0.1 then break end
		end
	end
	poses.RS = { p[1], p[2], p[3] }
	poses.RE = { p[4], p[5], 0 }
	poses.RW = { p[6], 0, p[7] }
	local handErr = if offset then L.TwoHand(poses, offset) else 0 -- one-handed: the left arm keeps its own pose
	local posErr = (gripOf(p).Position - target).Magnitude
	return posErr, handErr, p
end

-- Stance numbers (root space, studs). Left foot forward, right foot back and turned out: a right-handed fighter.
L.Stance = {
	neutral = nil, -- first / last key: plain standing, same as the movement idle
	guard = { drop = 0.18, pz = 0.05, front = -0.55, back = 0.5, frontYaw = 12, backYaw = 38 },
	windup = { drop = 0.28, pz = 0.18, front = -0.6, back = 0.6, frontYaw = 12, backYaw = 40 },
	strike = { drop = 0.38, pz = -0.32, front = -1.25, back = 0.62, frontYaw = 8, backYaw = 42, backPitch = -18 },
	heavy = { drop = 0.55, pz = -0.42, front = -1.5, back = 0.75, frontYaw = 6, backYaw = 45, backPitch = -24 },
}

local function stanceKey(poses, s, twistShare, leanShare, seeds)
	local ut = poses.UT or { 0, 0, 0 }
	local twist, lean = ut[2] or 0, ut[1] or 0
	local ltYaw = twist * twistShare
	local ltPitch = math.clamp(lean * leanShare, L.LeanMin or -14, 8)
	local lt = { ltPitch, ltYaw, 0, 0, -s.drop, s.pz }
	local out = {}
	for _, j in UPPER do
		if poses[j] then out[j] = table.clone(poses[j]) end
	end
	out.UT = { lean - ltPitch, twist - ltYaw, ut[3] or 0 }
	out.LT = lt
	local feet = {
		Left = { pos = Vector3.new(REST.Left.X - 0.05, L.Ground, s.front), yaw = s.frontYaw },
		Right = { pos = Vector3.new(REST.Right.X + 0.12, L.Ground + (if s.backPitch then 0.12 else 0), s.back), yaw = -s.backYaw, pitch = s.backPitch or 0 },
	}
	local legs, err = L.SolveLegs(lt, feet, seeds)
	for k, v in legs do out[k] = v end
	return out, err
end

local function neutralKey(poses)
	local out = {}
	for _, j in UPPER do
		if poses[j] then out[j] = table.clone(poses[j]) end
	end
	out.LT = { 0, 0, 0, 0, 0, 0 }
	for _, j in { "RH", "RK", "RA", "LH", "LK", "LA" } do out[j] = { 0, 0, 0 } end
	return out
end

-- Upper-body attack -> full-body attack. opts.heavy = deeper lunge.
-- Keys before the Hit marker are the wind-up, the key at/after Hit is the strike, the keys after it hold the
-- lunge while the arm recovers, the last key returns to standing.
function L.Attack(def, opts)
	opts = opts or {}
	local keys = B.Resolve(def)
	local hit = math.huge
	for _, m in def.marks or {} do
		if m[2] == "Hit" then hit = m[1] end
	end
	local newKeys = {}
	local seeds = {}
	local worst = 0
	local strikeStance = if opts.heavy then L.Stance.heavy else L.Stance.strike
	for i, k in keys do
		local p
		if i == 1 or i == #keys then
			p = neutralKey(k.poses)
		else
			local s
			if k.t < hit - 0.03 then
				s = L.Stance.windup
			elseif i == #keys - 1 and #keys >= 4 then
				-- settling back: halfway between the lunge and guard
				s = {}
				for key, v in strikeStance do s[key] = (v + (L.Stance.guard[key] or 0)) / 2 end
			else
				s = strikeStance
			end
			local err
			p, err = stanceKey(k.poses, s, opts.twist or L.TwistShare or 0.45, opts.lean or L.LeanShare or 0.35, seeds)
			worst = math.max(worst, err)
		end
		table.insert(newKeys, { t = k.t, e = k.e, p = p, reset = true })
	end
	return { type = def.type, name = def.name, loop = def.loop, prio = def.prio, keys = newKeys, marks = def.marks }, worst
end

-- One locomotion cycle from foot paths.
--   len (s), stride (half step length, studs), lift (swing height), bob (pelvis up/down), lean (deg forward),
--   twist (pelvis yaw deg), sway (pelvis roll deg), drop (pelvis lower), arm swing (deg), elbow (deg), stanceFrac.
function L.Cycle(type, name, c)
	local N = c.keys or 16
	local keys = {}
	local seeds = {}
	local worst = 0
	local function footAt(phase)
		-- phase 0 = heel strike in front; stance until c.stanceFrac, then swing back to the front
		local sf = c.stanceFrac or 0.6
		if phase < sf then
			local a = phase / sf
			local z = -c.stride + 2 * c.stride * a
			local pitch = 0
			if a < 0.12 then pitch = (1 - a / 0.12) * (c.heel or 14) end -- toes up at heel strike
			if a > 0.75 then pitch = -((a - 0.75) / 0.25) * (c.toeOff or 25) end -- heel lifts: toe off
			local y = 0
			if a > 0.75 then y = ((a - 0.75) / 0.25) * 0.12 end
			return z, y, pitch
		else
			local a = (phase - sf) / (1 - sf)
			local z = c.stride - 2 * c.stride * (a * a * (3 - 2 * a))
			local y = math.sin(a * math.pi) * c.lift + (1 - a) * 0.12 * (1 - a)
			local pitch = -(c.toeOff or 25) * (1 - a) ^ 2 + (c.heel or 14) * a ^ 3
			return z, y, pitch
		end
	end
	for i = 0, N do
		local ph = (i % N) / N
		local lph = (ph + 0.5) % 1
		local rz, ry, rp = footAt(ph)
		local lz, ly, lp = footAt(lph)
		-- pelvis: lowest just after each heel strike, highest at passing (twice per cycle)
		local bob = -math.cos(ph * math.pi * 4 - 0.6) * c.bob
		local ltYaw = math.cos(ph * math.pi * 2) * c.twist -- right leg forward -> hips turned left
		local ltRoll = math.sin(ph * math.pi * 2 + math.pi / 2) * c.sway
		local lt = { -c.lean * 0.4, ltYaw, ltRoll, 0, bob - c.drop, 0 }
		local feet = {
			Right = { pos = Vector3.new(REST.Right.X + (c.width or 0), L.Ground + ry, rz), yaw = -(c.footOut or 4), pitch = rp },
			Left = { pos = Vector3.new(REST.Left.X - (c.width or 0), L.Ground + ly, lz), yaw = (c.footOut or 4), pitch = lp },
		}
		local legs, err = L.SolveLegs(lt, feet, seeds)
		worst = math.max(worst, err)
		local swing = math.cos(ph * math.pi * 2) * c.arm
		local p = {
			LT = lt,
			UT = { -c.lean * 0.6, -ltYaw * 1.6, -ltRoll * 0.6 },
			HD = { c.lean * 0.5, ltYaw * 0.5, 0 },
			RS = { -swing, 0, 5 }, RE = { c.elbow + math.max(0, swing) * 0.4 },
			LS = { swing, 0, -5 }, LE = { c.elbow + math.max(0, -swing) * 0.4 },
		}
		for k, v in legs do p[k] = v end
		table.insert(keys, { t = c.len * i / N, e = "Lin", p = p, reset = true })
	end
	local q = c.len / 2
	return { type = type, name = name, loop = true, prio = "Core", keys = keys, marks = { { 0, "Step" }, { q, "Step2" } } }, worst
end

return L
