--!strict
-- RigController (CLIENT): puts weapons in every fighter's hands and runs the weapon kit on them.
--   Your own character: full Wield objects (you play the animations), the kit's movement set and reactions.
--   Everyone else (players and bots): the weapon model in the hand, plus swing trails driven by the
--   animations that arrive from the server.
-- The server only says which weapon a fighter holds (attributes "Weapon" and "Offhand" on the character).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = ReplicatedStorage:WaitForChild("WeaponKit")
local Wield = require(Kit:WaitForChild("Wield"))
local WeaponMount = require(Kit:WaitForChild("WeaponMount"))
local WeaponAnimator = require(Kit:WaitForChild("WeaponAnimator"))
local WeaponVFX = require(Kit:WaitForChild("WeaponVFX"))
local WeaponConfig = require(Kit:WaitForChild("WeaponConfig"))
local VFXCore = require(Kit:WaitForChild("VFXCore"))
local MovementAnimator = require(Kit:WaitForChild("MovementAnimator"))
local Placeholders = Kit:WaitForChild("Placeholders")
-- final weapon art (the owner's ice Sword, Axe and Dagger, 2026-11-18); other types still use the placeholders
local Models = Kit:WaitForChild("Models")
local Animations = Kit:WaitForChild("Animations")
-- sword skins (2026-11-19): a sword type shows the fighter's chosen skin (model attribute Skin_<Type>)
local SwordModels = Kit:WaitForChild("Swords")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Swords = require(Shared:WaitForChild("Swords"))
local Config = require(Shared:WaitForChild("Config"))

local RigController = {}

local player = Players.LocalPlayer

type Rig = {
	model: Model,
	isLocal: boolean,
	weaponType: string,
	weapon: Wield.Wield?, -- own character only
	shield: Wield.Wield?,
	mount: WeaponMount.Mounted?, -- other fighters
	shieldMount: WeaponMount.Mounted?,
	trail: WeaponVFX.TrailHandle?,
	movement: MovementAnimator.MovementAnimator?,
	action: WeaponAnimator.WeaponAnimator?,
	social: WeaponAnimator.WeaponAnimator?,
	connections: { RBXScriptConnection },
}

local rigs: { [Model]: Rig } = {}
local pending: { [Model]: boolean } = {}
local animationNames: { [string]: { set: string, name: string } } = {}

local function idOf(animationId: string): string
	return string.match(animationId, "%d+") or animationId
end

local function clearWeapons(rig: Rig)
	if rig.weapon then rig.weapon:Destroy(true); rig.weapon = nil end
	if rig.shield then rig.shield:Destroy(true); rig.shield = nil end
	if rig.trail then rig.trail:Destroy(); rig.trail = nil end
	if rig.mount then rig.mount:Destroy(true); rig.mount = nil end
	if rig.shieldMount then rig.shieldMount:Destroy(true); rig.shieldMount = nil end
end

-- Rarity looks (never stats): Rare and up tint the swing trail with the rarity colour; Legendary and Mythic
-- add a soft sparkle on the blade (one small emitter, kept simple).
local function rarityLook(weapon: Instance, rarity: string?)
	if not rarity then return end
	local rank = Swords.RarityIndex(rarity)
	local color = Swords.RarityColor[rarity]
	if rank >= 3 and color then
		for _, t in weapon:GetDescendants() do
			if t:IsA("Trail") then
				t.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.2, color), ColorSequenceKeypoint.new(1, color) })
			end
		end
	end
	if rank >= 5 and color then
		local tip = weapon:FindFirstChild("TrailTip", true)
		local base = weapon:FindFirstChild("TrailBase", true)
		if tip and base and tip:IsA("Attachment") then
			local e = Instance.new("ParticleEmitter")
			e.Name = "RaritySparkle"
			e.Color = ColorSequence.new(color)
			e.LightEmission = 0.8
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime = NumberRange.new(0.4, 0.7)
			e.Rate = if rank >= 6 then 7 else 4
			e.Speed = NumberRange.new(0.2, 0.6)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Parent = tip
		end
	end
end

local function build(rig: Rig)
	clearWeapons(rig)
	local model = rig.model
	local weaponType = model:GetAttribute("Weapon")
	if type(weaponType) ~= "string" or not WeaponConfig.Types[weaponType] then return end
	-- every type shows the fighter's skin for it (model attribute Skin_<Type>), else the type's default skin
	local function skinOf(typeKey: string): (Instance?, string?)
		local skin = Swords.SkinOrDefault(typeKey, model:GetAttribute("Skin_" .. typeKey))
		local found = if skin then SwordModels:FindFirstChild(skin.name) else nil
		return found or Models:FindFirstChild(typeKey) or Placeholders:FindFirstChild(typeKey), if skin then skin.rarity else nil
	end
	local source, skinRarity = skinOf(weaponType)
	-- the shield worn: Offhand = its type (Shield, Buckler, TowerShield)
	local offhand = model:GetAttribute("Offhand")
	local shieldType = if type(offhand) == "string" and Config.Shields[offhand] then offhand else nil
	local shieldSource: Instance? = nil
	if shieldType then shieldSource = (skinOf(shieldType)) or Placeholders:FindFirstChild("Shield") end
	if not source then return end
	-- a bow, crossbow (not the hand crossbow) or two-handed melee weapon takes both hands: the shield is put away
	local typeInfo = Swords.Type(weaponType)
	local twoHanded = (typeInfo ~= nil and typeInfo.twoHanded) or Config.TwoHandedMelee[weaponType] == true
	local wantsShield = shieldType ~= nil and shieldSource ~= nil and not twoHanded
	rig.weaponType = weaponType
	if rig.isLocal then
		local weapon = Wield.new(model, source:Clone(), weaponType)
		rig.weapon = weapon
		rarityLook(weapon.Mount.Model, skinRarity)
		weapon:Equip()
		if wantsShield and shieldSource and shieldType then
			local shield = Wield.new(model, shieldSource:Clone(), shieldType)
			rig.shield = shield
			shield:Play("Idle")
		end
	else
		local mount = WeaponMount.Attach(model, source:Clone(), weaponType)
		rig.mount = mount
		local style = WeaponConfig.Types[weaponType].trail
		if style then rig.trail = WeaponVFX.SwingTrail(mount.Base, mount.Tip, style) end
		rarityLook(mount.Model, skinRarity)
		if wantsShield and shieldSource and shieldType then
			rig.shieldMount = WeaponMount.Attach(model, shieldSource:Clone(), shieldType)
		end
	end
end

local function rebuild(rig: Rig)
	local ok, err = pcall(build, rig)
	if not ok then warn("[RigController] could not mount a weapon:", err) end
end

-- Another fighter's attack animation arrived: drive that fighter's trail and slash shape from its markers.
local function hookTrack(rig: Rig, track: AnimationTrack)
	local animation = track.Animation
	local info = if animation then animationNames[idOf(animation.AnimationId)] else nil
	if not info or info.set ~= rig.weaponType then return end
	local config = WeaponConfig.Types[info.set]
	local arc = config.arcs[info.name]
	local root = rig.model:FindFirstChild("HumanoidRootPart")
	local connections: { RBXScriptConnection } = {}
	table.insert(connections, track:GetMarkerReachedSignal("TrailOn"):Connect(function()
		if rig.trail then rig.trail:SetActive(true) end
		if arc and root and root:IsA("BasePart") then WeaponVFX.SlashArc(root.CFrame, arc, info.set) end
	end))
	table.insert(connections, track:GetMarkerReachedSignal("TrailOff"):Connect(function()
		if rig.trail then rig.trail:SetActive(false) end
	end))
	table.insert(connections, track:GetMarkerReachedSignal("Hit"):Connect(function()
		if arc and arc.slam and root and root:IsA("BasePart") then
			local ground = VFXCore.Ground((root.CFrame * CFrame.new(0, 0, -4)).Position, { rig.model })
			WeaponVFX.GroundSlam(ground.Position, info.set, arc.slam)
		end
	end))
	track.Stopped:Once(function()
		for _, c in connections do c:Disconnect() end
		if rig.trail then rig.trail:SetActive(false) end
	end)
end

local function teardown(model: Model)
	pending[model] = nil
	local rig = rigs[model]
	if not rig then return end
	rigs[model] = nil
	for _, c in rig.connections do c:Disconnect() end
	pcall(clearWeapons, rig)
	if rig.movement then rig.movement:Destroy() end
	if rig.action then rig.action:Destroy() end
	if rig.social then rig.social:Destroy() end
end

local function setup(model: Model)
	if rigs[model] or pending[model] then return end
	pending[model] = true
	local humanoid = model:WaitForChild("Humanoid", 15)
	local rightHand = model:WaitForChild("RightHand", 15)
	local leftHand = model:WaitForChild("LeftHand", 15)
	local root = model:WaitForChild("HumanoidRootPart", 15)
	local animator = if humanoid then humanoid:WaitForChild("Animator", 15) else nil
	if not pending[model] then return end
	pending[model] = nil
	if not (humanoid and rightHand and leftHand and root and animator) or not model:IsDescendantOf(workspace) then return end

	local isLocal = model == player.Character
	local rig: Rig = {
		model = model, isLocal = isLocal, weaponType = "",
		weapon = nil, shield = nil, mount = nil, shieldMount = nil, trail = nil,
		movement = nil, action = nil, social = nil, connections = {},
	}
	rigs[model] = rig
	if isLocal then
		rig.movement = MovementAnimator.new(model)
		rig.action = WeaponAnimator.new(model, "Action")
		rig.social = WeaponAnimator.new(model, "Social")
	else
		table.insert(rig.connections, (animator :: Animator).AnimationPlayed:Connect(function(track: AnimationTrack)
			hookTrack(rig, track)
		end))
	end
	table.insert(rig.connections, model:GetAttributeChangedSignal("Weapon"):Connect(function() rebuild(rig) end))
	table.insert(rig.connections, model:GetAttributeChangedSignal("Offhand"):Connect(function() rebuild(rig) end))
	-- a new skin for the weapon in hand (or the shield worn) shows at once
	table.insert(rig.connections, model.AttributeChanged:Connect(function(attribute: string)
		local offhand = model:GetAttribute("Offhand")
		if attribute == "Skin_" .. rig.weaponType or (type(offhand) == "string" and offhand ~= "" and attribute == "Skin_" .. offhand) then rebuild(rig) end
	end))
	rebuild(rig)
end

local function localRig(): Rig?
	local character = player.Character
	return if character then rigs[character] else nil
end

-- Your own weapon (a kit Wield object), or nil while there is none.
function RigController.Weapon(): Wield.Wield?
	local rig = localRig()
	return if rig then rig.weapon else nil
end

function RigController.Shield(): Wield.Wield?
	local rig = localRig()
	return if rig then rig.shield else nil
end

-- What blocks right now: the shield, or a two-handed sword itself (its own BlockRaise / BlockHold / BlockHit).
function RigController.Blocker(): Wield.Wield?
	local rig = localRig()
	if not rig then return nil end
	if rig.weapon and Config.TwoHandedMelee[rig.weaponType] then return rig.weapon end
	return rig.shield
end

-- Play a reaction on your own character: "HitReact", "Stagger", "Death", "BlockHit", "Victory".
function RigController.React(name: string)
	local rig = localRig()
	if not rig then return end
	if name == "BlockHit" then
		local blocker = RigController.Blocker()
		if blocker then blocker:Play("BlockHit") end
	elseif name == "Victory" then
		if rig.social then rig.social:Play("Victory") end
	elseif rig.action then
		rig.action:Play(name)
	end
end

function RigController.Init()
	for _, folder in Animations:GetChildren() do
		for _, animation in folder:GetChildren() do
			if animation:IsA("Animation") and animation.AnimationId ~= "" then
				-- "Light1Move" (the upper-body version played while moving) is still Light1 for trails and arcs
				local name = animation.Name
				if #name > 4 and name:sub(-4) == "Move" then name = name:sub(1, -5) end
				animationNames[idOf(animation.AnimationId)] = { set = folder.Name, name = name }
			end
		end
	end
end

function RigController.Start()
	CollectionService:GetInstanceAddedSignal("Fighter"):Connect(function(model)
		if model:IsA("Model") then task.spawn(setup, model) end
	end)
	CollectionService:GetInstanceRemovedSignal("Fighter"):Connect(function(model)
		if model:IsA("Model") then teardown(model) end
	end)
	for _, model in CollectionService:GetTagged("Fighter") do
		if model:IsA("Model") then task.spawn(setup, model) end
	end
end

return RigController
