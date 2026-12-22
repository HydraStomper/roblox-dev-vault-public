--!strict
-- WeaponMount: puts ANY weapon model into the hand of ANY humanoid rig (R15, or R6 arms as a fallback).
-- Grip convention: origin = where the hand holds it, +Y points to the tip, -Z is the leading edge / front.
-- How the grip is found, first match wins:
--   1. an Attachment named "Grip" anywhere in the weapon (best: add one to every final model)
--   2. a root part named "Handle" (its CFrame is the grip)
--   3. automatic: longest side of the bounding box is the weapon, the heavy end is the tip
-- Optional Attachments "TrailBase" and "TrailTip" say where the swing trail runs; without them they are worked out.
local WeaponConfig = require(script.Parent.WeaponConfig)

local WeaponMount = {}

export type Mounted = {
	Model: Instance,
	Root: BasePart,
	Hand: BasePart,
	Base: Attachment,
	Tip: Attachment,
	Weld: Weld,
	Destroy: (self: Mounted, destroyModel: boolean?) -> (),
}

local function collectParts(weapon: Instance): { BasePart }
	local list: { BasePart } = {}
	if weapon:IsA("BasePart") then table.insert(list, weapon) end
	for _, d in weapon:GetDescendants() do
		if d:IsA("BasePart") then table.insert(list, d) end
	end
	return list
end

local function findRoot(weapon: Instance, list: { BasePart }): BasePart
	if weapon:IsA("Model") and weapon.PrimaryPart then return weapon.PrimaryPart end
	local handle = weapon:FindFirstChild("Handle", true)
	if handle and handle:IsA("BasePart") then return handle end
	return list[1]
end

-- Bounding box of the parts in the space of `frame`: returns min and max corners.
local function extents(list: { BasePart }, frame: CFrame): (Vector3, Vector3)
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, p in list do
		local rel = frame:ToObjectSpace(p.CFrame)
		local h = p.Size / 2
		for sx = -1, 1, 2 do
			for sy = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local c = rel * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)
					lo = lo:Min(c)
					hi = hi:Max(c)
				end
			end
		end
	end
	return lo, hi
end

local function autoGrip(list: { BasePart }): CFrame
	-- Use the biggest part's axes as the frame, then measure everything in it.
	local biggest = list[1]
	for _, p in list do
		if p.Size.Magnitude > biggest.Size.Magnitude then biggest = p end
	end
	local frame = biggest.CFrame
	local lo, hi = extents(list, frame)
	local size = hi - lo
	local center = (lo + hi) / 2
	local axes = { { size.X, Vector3.xAxis }, { size.Y, Vector3.yAxis }, { size.Z, Vector3.zAxis } }
	table.sort(axes, function(a, b) return (a[1] :: number) > (b[1] :: number) end)
	local long: Vector3, thin: Vector3 = axes[1][2] :: Vector3, axes[3][2] :: Vector3
	local length = axes[1][1] :: number
	-- The heavy end (blade, axe head, mace head) is the tip.
	local weighted, total = Vector3.zero, 0
	for _, p in list do
		local v = p.Size.X * p.Size.Y * p.Size.Z
		weighted += frame:PointToObjectSpace(p.Position) * v
		total += v
	end
	local centroid = if total > 0 then weighted / total else center
	if (centroid - center):Dot(long) < 0 then long = -long end
	local gripLocal = center - long * (length / 2) + long * (length * 0.12)
	local origin = frame:PointToWorldSpace(gripLocal)
	return CFrame.fromMatrix(origin, frame:VectorToWorldSpace(thin), frame:VectorToWorldSpace(long))
end

local function gripWorldFrame(weapon: Instance, root: BasePart, list: { BasePart }): CFrame
	local g = weapon:FindFirstChild("Grip", true)
	if g and g:IsA("Attachment") then return g.WorldCFrame end
	if root.Name == "Handle" then return root.CFrame end
	return autoGrip(list)
end

local function findHand(rig: Model, side: string): (BasePart, CFrame)
	local hand = rig:FindFirstChild(side .. "Hand")
	if hand and hand:IsA("BasePart") then
		local att = hand:FindFirstChild(side .. "GripAttachment")
		if att and att:IsA("Attachment") then return hand, att.CFrame end
		return hand, CFrame.new(0, -0.16, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
	end
	local arm = rig:FindFirstChild(side .. " Arm") -- R6
	if arm and arm:IsA("BasePart") then
		local att = arm:FindFirstChild(side .. "GripAttachment")
		if att and att:IsA("Attachment") then return arm, att.CFrame end
		return arm, CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
	end
	error("[WeaponKit] rig " .. rig.Name .. " has no " .. side .. " hand", 3)
end

local function trailAttachment(weapon: Instance, root: BasePart, name: string, world: CFrame, created: { Instance }): Attachment
	local existing = weapon:FindFirstChild(name, true)
	if existing and existing:IsA("Attachment") then return existing end
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = root.CFrame:ToObjectSpace(world)
	a.Parent = root
	table.insert(created, a)
	return a
end

-- Weld `weapon` (Model or single part) into the rig's hand. The weapon is changed in place
-- (unanchored, no collisions, massless), so pass a clone of your stored model.
function WeaponMount.Attach(rig: Model, weapon: Instance, weaponType: string): Mounted
	local config = WeaponConfig.Get(weaponType)
	local list = collectParts(weapon)
	assert(#list > 0, "[WeaponKit] weapon has no parts")
	local root = findRoot(weapon, list)
	local hand, handGrip = findHand(rig, config.hand)
	-- strapped weapons (the shield): weld to that body part at a fixed spot instead of the hand's grip
	local bone = if config.bone then rig:FindFirstChild(config.bone) else nil
	if bone and bone:IsA("BasePart") then
		hand, handGrip = bone, config.boneOffset or CFrame.identity
	end
	local grip = gripWorldFrame(weapon, root, list)
	-- (2026-11-21) strapped shields are fitted by their own box, whatever the skin's shape: the back of the shield
	-- rests strapOut studs out from the forearm's middle (clear of the widest vambrace), centred along the forearm.
	-- Before, the grip point decided it and every shield cut about 0.4 studs into the arm and through the armor.
	if bone and bone:IsA("BasePart") and config.strapOut then
		local blo, bhi = extents(list, grip * handGrip:Inverse())
		local shift = Vector3.new(-config.strapOut - bhi.X, -(blo.Y + bhi.Y) / 2 + (config.strapUp or 0), 0)
		handGrip = CFrame.new(shift) * handGrip
	end
	local created: { Instance } = {}

	local _, hi = extents(list, grip)
	local tipY = math.max(hi.Y, 0.5)
	local base = trailAttachment(weapon, root, "TrailBase", grip * CFrame.new(0, tipY * config.trailFrom, 0), created)
	local tip = trailAttachment(weapon, root, "TrailTip", grip * CFrame.new(0, tipY, 0), created)

	for _, p in list do
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		if p ~= root and not p:FindFirstChild("WeaponKitWeld") then
			local w = Instance.new("WeldConstraint")
			w.Name = "WeaponKitWeld"
			w.Part0 = root
			w.Part1 = p
			w.Parent = p
			table.insert(created, w)
		end
	end

	local weld = Instance.new("Weld")
	weld.Name = "WeaponKitGrip"
	weld.Part0 = hand
	weld.Part1 = root
	weld.C0 = handGrip
	weld.C1 = root.CFrame:ToObjectSpace(grip)
	weld.Parent = root
	if not weapon:IsDescendantOf(rig) then weapon.Parent = rig end

	local mounted = {
		Model = weapon, Root = root, Hand = hand, Base = base, Tip = tip, Weld = weld,
	} :: any
	function mounted.Destroy(_self: Mounted, destroyModel: boolean?)
		weld:Destroy()
		for _, inst in created do inst:Destroy() end
		table.clear(created)
		if destroyModel then weapon:Destroy() end
	end
	return mounted :: Mounted
end

return WeaponMount
