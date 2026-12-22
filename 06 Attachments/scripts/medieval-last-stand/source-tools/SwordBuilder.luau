--!nonstrict
-- SwordBuilder (EDIT-TIME TOOL, 2026-11-19): turns the owner's Workspace.All_Swords into hand-ready skins in
-- ReplicatedStorage.WeaponKit.Swords/<skin name> (names and types from Shared/Swords).
--   * One-piece swords ("01_Dawnbreaker"): the grip was found from the mesh itself (EditableMesh: the narrow run of
--     slices below the first wide slice, the guard), stored on the part as GripFrac / GuardFrac / GripX. Three ring
--     pommels fooled that and are set by hand (OVERRIDE).
--   * Multi-part swords (Fin, Borderland Bastard, Star Heart, Wind Cutter, Iron Fang, Serpent Fang, Scale, Long
--     Sickle, Guardian Scythe; most twice in two colours): grouped by where they stand (CLUSTERS); the grip is the
--     *_Grip part's centre, the guard the *_Guard part's top.
--   * Every model is scaled to its type's length (LENGTH), the grip moved to the origin, and gets attachments
--     Grip (+Y to the tip, -Z = the blade's edge, the WeaponMount convention), TrailBase and TrailTip.
-- Run: require(ServerStorage.WeaponKitSource.SwordBuilder).Build()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Swords = require(ReplicatedStorage.Shared.Swords)

local B = {}

B.LENGTH = { Sword = 4.8, Katana = 5.0, Rapier = 5.0, Cleaver = 4.6, Greatsword = 6.4, Scythe = 6.0 }
B.OVERRIDE = { ["41_Clock_Needle"] = 0.12, ["49_Serpent"] = 0.09, ["45_Saw_Moon"] = 0.16 }
-- skin name -> x of its stand in All_Swords (multi-part swords)
B.CLUSTERS = {
	["Wing Fin"] = -98, ["Flame Fin"] = 19,
	["Borderland Bastard"] = -105, ["Steel Bastard"] = 12,
	["Star Heart"] = -113, ["Ice Heart"] = 5,
	["Wind Cutter"] = -120, ["Gold Cutter"] = -2.5,
	["Rust Fang"] = -127, ["Iron Fang"] = -9,
	["Serpent Fang"] = -134, ["Viper Fang"] = -17,
	["Dragon Scale"] = -141, ["Magma Scale"] = -24,
	["Long Sickle"] = -148.5, ["Guardian Scythe"] = -155.5,
}

local function singleName(partName: string): string
	return (partName:gsub("^%d+_", ""):gsub("_", " "))
end

local function finish(model: Model, typ: string, grip: Vector3, guardY: number, topY: number, bottomY: number)
	-- scale about the grip, then move the grip to the origin
	local k = B.LENGTH[typ] / (topY - bottomY)
	local pivot = model:GetPivot()
	model:ScaleTo(k)
	local gripScaled = pivot.Position + (grip - pivot.Position) * k
	guardY = pivot.Position.Y + (guardY - pivot.Position.Y) * k
	topY = pivot.Position.Y + (topY - pivot.Position.Y) * k
	model:PivotTo(model:GetPivot() - gripScaled)
	guardY -= gripScaled.Y
	topY -= gripScaled.Y
	local primary = model.PrimaryPart
	local function att(name: string, y: number)
		local a = Instance.new("Attachment")
		a.Name = name
		a.CFrame = primary.CFrame:ToObjectSpace(CFrame.fromMatrix(Vector3.new(0, y, 0), Vector3.new(0, 0, -1), Vector3.new(0, 1, 0)))
		a.Parent = primary
	end
	att("Grip", 0)
	att("TrailBase", guardY + (topY - guardY) * 0.3)
	att("TrailTip", topY - 0.12)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			p.CastShadow = false
			p.PivotOffset = CFrame.identity
		end
	end
	model.WorldPivot = primary.CFrame -- some meshes came with a turned pivot
end

function B.Build()
	local src = workspace.All_Swords
	local kit = ReplicatedStorage.WeaponKit
	local old = kit:FindFirstChild("Swords")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Swords"
	local made, missing = 0, {}
	for _, skin in Swords.Skins do
		local model = Instance.new("Model")
		model.Name = skin.name
		local clusterX = B.CLUSTERS[skin.name]
		if clusterX then
			local grip, guardTop, biggest
			local lo, hi = math.huge, -math.huge
			for _, p in src:GetChildren() do
				if p:IsA("BasePart") and not p.Name:match("^%d+_") and math.abs(p.Position.X - clusterX) < 2.6 then
					local c = p:Clone()
					c.Parent = model
					if p.Name:match("_Grip%.?%d*$") then grip = p.Position end
					if p.Name:match("_Guard%.?%d*$") then guardTop = math.max(guardTop or -math.huge, p.Position.Y + p.Size.Y / 2) end
					lo = math.min(lo, p.Position.Y - p.Size.Y / 2)
					hi = math.max(hi, p.Position.Y + p.Size.Y / 2)
					if not biggest or p.Size.Magnitude > biggest.Size.Magnitude then biggest = c end
				end
			end
			-- one stand has no grip part: the handle is then halfway between the pommel and the guard
			if not grip and guardTop and biggest then
				local guardPart
				for _, c in model:GetChildren() do
					if c.Name:match("_Guard") then guardPart = c end
				end
				if guardPart then
					local guardBottom = guardPart.Position.Y - guardPart.Size.Y / 2
					grip = Vector3.new(guardPart.Position.X, (lo + guardBottom) / 2, guardPart.Position.Z)
				end
			end
			if not grip or not biggest then
				table.insert(missing, skin.name)
				model:Destroy()
				continue
			end
			model.PrimaryPart = biggest
			finish(model, skin.type, grip, guardTop or (lo + (hi - lo) * 0.25), hi, lo)
		else
			local part
			for _, p in src:GetChildren() do
				if p.Name:match("^%d+_") and singleName(p.Name) == skin.name then part = p end
			end
			if not part then
				table.insert(missing, skin.name)
				model:Destroy()
				continue
			end
			local c = part:Clone()
			c.Parent = model
			model.PrimaryPart = c
			local h = part.Size.Y
			local bottom = part.Position.Y - h / 2
			local frac = B.OVERRIDE[part.Name] or part:GetAttribute("GripFrac") or 0.13
			local guardFrac = math.max(frac + 0.06, part:GetAttribute("GuardFrac") or frac * 1.8)
			local gx = ((part:GetAttribute("GripX") or 0.5) - 0.5) * part.Size.X
			local grip = Vector3.new(part.Position.X + gx, bottom + frac * h, part.Position.Z)
			finish(model, skin.type, grip, bottom + guardFrac * h, bottom + h, bottom)
		end
		model:SetAttribute("Type", skin.type)
		model:SetAttribute("Rarity", skin.rarity)
		model.Parent = folder
		made += 1
	end
	folder.Parent = kit
	return made, missing
end

return B
