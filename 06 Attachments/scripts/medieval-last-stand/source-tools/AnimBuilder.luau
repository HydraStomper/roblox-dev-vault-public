--!nonstrict
-- AnimBuilder (EDIT-TIME TOOL, not used by the running game).
-- Turns the pose tables in AnimDefs into KeyframeSequences, builds placeholder weapons and preview sheets.
-- Angles are degrees {x, y, z} in CFrame.fromOrientation order on R15 joints:
--   arm x>0 raises forward, y>0 yaws to the character's left, z>0 rolls out to the right. Torso x<0 leans forward.
local B = {}

local JOINT = { LT = "LowerTorso", UT = "UpperTorso", HD = "Head", RS = "RightUpperArm", RE = "RightLowerArm", RW = "RightHand",
	LS = "LeftUpperArm", LE = "LeftLowerArm", LW = "LeftHand",
	RH = "RightUpperLeg", RK = "RightLowerLeg", RA = "RightFoot", LH = "LeftUpperLeg", LK = "LeftLowerLeg", LA = "LeftFoot" }
-- Legs: hip x>0 swings the leg forward, knee x<0 bends it. LT (root) may also carry a position: { x, y, z, px, py, pz }.
local ORDER = { "LT", "UT", "HD", "RS", "RE", "RW", "LS", "LE", "LW" }
B.JOINT = JOINT

local function cf(v)
	local r = CFrame.fromOrientation(math.rad(v[1] or 0), math.rad(v[2] or 0), math.rad(v[3] or 0))
	if v[4] then return CFrame.new(v[4], v[5] or 0, v[6] or 0) * r end
	return r
end
B.cf = cf

-- Resolve a definition: every key gets a value for every joint the animation uses.
-- A joint a key does not name keeps its previous value; `reset = true` zeroes the unnamed ones.
function B.Resolve(def)
	local used = {}
	for _, k in def.keys do for j in k.p do used[j] = true end end
	local keys, prev = {}, {}
	for _, k in def.keys do
		local poses = {}
		for j in used do
			poses[j] = k.p[j] or (not k.reset and prev[j]) or { 0, 0, 0 }
		end
		prev = poses
		table.insert(keys, { t = k.t, e = k.e or "Out", poses = poses })
	end
	return keys, used
end

local function ease(a, e)
	if e == "Lin" then return a end
	if e == "In" then return a * a * a end
	if e == "InOut" then return if a < 0.5 then 4 * a * a * a else 1 - (-2 * a + 2) ^ 3 / 2 end
	return 1 - (1 - a) ^ 3
end

-- Sample a definition at time t: returns { [partName] = CFrame }.
function B.Sample(def, t)
	local keys = B.Resolve(def)
	local a, b = keys[1], keys[1]
	for i = 1, #keys do
		if keys[i].t <= t then a = keys[i]; b = keys[i + 1] or keys[i] end
	end
	local alpha = if b.t > a.t then ease(math.clamp((t - a.t) / (b.t - a.t), 0, 1), a.e) else 0
	local out = {}
	for j, v in a.poses do out[JOINT[j]] = cf(v):Lerp(cf(b.poses[j]), alpha) end
	return out
end

local EASE = { Out = Enum.PoseEasingDirection.In, In = Enum.PoseEasingDirection.Out, InOut = Enum.PoseEasingDirection.InOut }
-- (Roblox pose easing directions are named backwards: "In" there is what tweens call Out.)

function B.BuildSequence(def)
	local keys, used = B.Resolve(def)
	local kfs = Instance.new("KeyframeSequence")
	kfs.Name = "Source"
	kfs.Loop = def.loop or false
	kfs.Priority = Enum.AnimationPriority[def.prio or "Action"]
	local byTime = {}
	for _, k in keys do
		local kf = Instance.new("Keyframe")
		kf.Time = k.t
		local function pose(name, code, parent)
			local p = Instance.new("Pose")
			p.Name = name
			if code and used[code] then
				p.CFrame = cf(k.poses[code])
				p.Weight = 1
			else
				p.Weight = 0
			end
			if k.e == "Lin" then
				p.EasingStyle = Enum.PoseEasingStyle.Linear
			else
				p.EasingStyle = Enum.PoseEasingStyle.Cubic
				p.EasingDirection = EASE[k.e]
			end
			p.Parent = parent
			return p
		end
		local root = pose("HumanoidRootPart", nil, kf)
		local lt = pose("LowerTorso", "LT", root)
		local ut = pose("UpperTorso", "UT", lt)
		if used.HD then pose("Head", "HD", ut) end
		if used.RS or used.RE or used.RW then
			local a = pose("RightUpperArm", "RS", ut)
			local b = pose("RightLowerArm", "RE", a)
			pose("RightHand", "RW", b)
		end
		if used.LS or used.LE or used.LW then
			local a = pose("LeftUpperArm", "LS", ut)
			local b = pose("LeftLowerArm", "LE", a)
			pose("LeftHand", "LW", b)
		end
		if used.RH or used.RK or used.RA then
			local a = pose("RightUpperLeg", "RH", lt)
			local b = pose("RightLowerLeg", "RK", a)
			pose("RightFoot", "RA", b)
		end
		if used.LH or used.LK or used.LA then
			local a = pose("LeftUpperLeg", "LH", lt)
			local b = pose("LeftLowerLeg", "LK", a)
			pose("LeftFoot", "LA", b)
		end
		kf.Parent = kfs
		byTime[k.t] = kf
	end
	for _, m in def.marks or {} do
		local kf = byTime[m[1]]
		if not kf then
			kf = Instance.new("Keyframe")
			kf.Time = m[1]
			kf.Parent = kfs
			byTime[m[1]] = kf
		end
		local mk = Instance.new("KeyframeMarker")
		mk.Name = m[2]
		mk.Parent = kf
	end
	return kfs
end

-- Build every animation into folder/<Type>/<Name> (Animation with a child KeyframeSequence "Source").
-- Uploaded ids are kept when an animation is rebuilt.
function B.BuildAll(defs, folder)
	local n = 0
	for _, def in defs do
		local tf = folder:FindFirstChild(def.type)
		if not tf then tf = Instance.new("Folder"); tf.Name = def.type; tf.Parent = folder end
		local anim = tf:FindFirstChild(def.name)
		if not anim then anim = Instance.new("Animation"); anim.Name = def.name; anim.Parent = tf end
		local old = anim:FindFirstChild("Source")
		if old then old:Destroy() end
		B.BuildSequence(def).Parent = anim
		anim:SetAttribute("Loop", def.loop or false)
		anim:SetAttribute("Length", def.keys[#def.keys].t)
		n += 1
	end
	return n
end

-- Forward kinematics for an anchored preview rig (edit mode does not solve joints).
function B.PoseRig(rig, poses)
	local joints = {}
	for _, d in rig:GetDescendants() do
		if d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
			joints[d.Attachment1.Parent] = { p0 = d.Attachment0.Parent, c0 = d.Attachment0.CFrame, c1 = d.Attachment1.CFrame }
		elseif d:IsA("Motor6D") and d.Part0 and d.Part1 then
			joints[d.Part1] = { p0 = d.Part0, c0 = d.C0, c1 = d.C1 }
		end
	end
	local done = { [rig.HumanoidRootPart] = true }
	local changed = true
	while changed do
		changed = false
		for p1, j in joints do
			if not done[p1] and done[j.p0] then
				p1.CFrame = j.p0.CFrame * j.c0 * (poses[p1.Name] or CFrame.identity) * j.c1:Inverse()
				done[p1] = true
				changed = true
			end
		end
	end
end

-- Contact sheet: one row per animation, one rig per keyframe, floating grid facing the camera.
-- Returns camera position and look-at for screen_capture.
function B.Sheet(defs, typeName, names, weaponFolder, hands)
	local old = workspace:FindFirstChild("WeaponKitPreview")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "WeaponKitPreview"
	local rigSrc = game:GetService("ServerStorage").WeaponKitSource.PreviewRig
	local origin = Vector3.new(0, 300, -400)
	local row = 0
	local maxCols = 0
	for _, def in defs do
		if def.type == typeName and (not names or table.find(names, def.name)) then
			local times = {}
			for _, k in def.keys do table.insert(times, k.t) end
			maxCols = math.max(maxCols, #times)
			for col, t in times do
				local rig = rigSrc:Clone()
				for _, p in rig:GetDescendants() do
					if p:IsA("BasePart") then p.Anchored = true; p.Color = Color3.fromRGB(235, 200, 160) end
					if p:IsA("BodyColors") or p:IsA("Humanoid") then p:Destroy() end
				end
				rig.UpperTorso.Color = Color3.fromRGB(200, 70, 70); rig.LowerTorso.Color = Color3.fromRGB(70, 90, 160)
				rig.Name = def.name .. "_" .. t
				rig.HumanoidRootPart.CFrame = CFrame.new(origin + Vector3.new(-(col - 1) * 6.5, -row * 7.5, 0)) * CFrame.Angles(0, math.rad(B.Yaw or 28), 0)
				B.PoseRig(rig, B.Sample(def, t))
				for _, tn in hands or { typeName } do
					local w = weaponFolder:FindFirstChild(tn)
					if w then
						w = w:Clone()
						local hand = if w:GetAttribute("Hand") == "Left" then rig.LeftHand else rig.RightHand
						local grip = hand:FindFirstChild(hand.Name:gsub("Hand", "") .. "GripAttachment")
						for _, p in w:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true end end
						w:PivotTo(grip.WorldCFrame)
						w.Parent = rig
					end
				end
				rig.Parent = folder
			end
			row += 1
		end
	end
	local w, h = (maxCols - 1) * 6.5, (row - 1) * 7.5
	local back = Instance.new("Part")
	back.Anchored = true
	back.Size = Vector3.new(w + 16, h + 14, 1)
	back.Position = origin + Vector3.new(-w / 2, -h / 2, 6)
	back.Color = Color3.fromRGB(70, 80, 100)
	back.Material = Enum.Material.SmoothPlastic
	back.Parent = folder
	folder.Parent = workspace
	local center = origin + Vector3.new(-w / 2, -h / 2, 0)
	workspace.CurrentCamera.FieldOfView = 20
	local dist = math.max((h / 2 + 4.5) / 0.176, (w / 2 + 5) / 0.37)
	return center + Vector3.new(0, 0, -dist), center
end

return B

