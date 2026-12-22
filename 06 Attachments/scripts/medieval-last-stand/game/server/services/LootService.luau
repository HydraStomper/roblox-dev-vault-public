--!strict
-- LootService (SERVER): the crates around the horn, the things that fall out of them, and picking them up.
--   Crates: every LootSpawn part (a crate or barrel on the map) opens once per match (hold E / tap, half a
--     second) and drops one thing: a weapon, a healing potion or a bandage.
--   Drops: float over the ground with a pick-up prompt. A weapon goes in slot 3 (the one you had there falls at
--     your feet), potions and bandages go in the bag. A knocked-out fighter drops their slot-3 weapon.
--   Matches: crates close and drops vanish when a match counts down; nothing found carries over.
-- The prompts use Style Custom: the HUD draws them (LootController), the keys and taps still go through Roblox.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local MapInfo = require(Shared.MapInfo)
local Kit = ReplicatedStorage:WaitForChild("WeaponKit")
local Swords = require(Shared.Swords)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local FighterService = require(script.Parent.FighterService)

local LootService = {}

local ICONS = { Potion = "rbxassetid://122181018732563", Bandage = "rbxassetid://115997274745887" }
local NAMES = { Potion = "POTION", Bandage = "BANDAGE" }

local match: Instance
local fx: RemoteEvent
local notify: RemoteEvent
local drops: Folder
local rng = Random.new()
local crates: { [BasePart]: { parts: { BasePart }, prompt: ProximityPrompt } } = {}
-- what a bot does when it takes something (the same code a player's prompt runs), by the crate part or drop / armory model
local botUse: { [Instance]: (f: FighterService.Fighter) -> boolean } = {}
local BOT_REACH = 9 -- studs: a bot must stand this close (a player's prompt reaches 10)

local function playing(): boolean
	return match:GetAttribute("State") == "Playing" and FighterService.CombatEnabled
end

local function fighterOf(player: Player): FighterService.Fighter?
	local f = FighterService.FromPlayer(player)
	if f and f.alive and f.inMatch then return f end
	return nil
end

local function prompt(parent: Instance, action: string, object: string, hold: number): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = hold
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p.Parent = parent
	return p
end

-- The model a weapon drop shows: the type's default skin (WeaponKit.Swords), else the old models / placeholders.
-- A backpack drop shows the backpack itself (WearKit.Gear.BackpackT1 / T2).
local function weaponModel(weaponType: string): Model?
	local t = Swords.Type(weaponType)
	local skinFolder = Kit:FindFirstChild("Swords")
	local skin = if t and skinFolder then skinFolder:FindFirstChild(t.default) else nil
	if skin and skin:IsA("Model") then return skin:Clone() end
	for _, folderName in { "Models", "Placeholders" } do
		local folder = Kit:FindFirstChild(folderName)
		local source = folder and folder:FindFirstChild(weaponType)
		if source then
			local m = source:Clone()
			if m:IsA("Model") then return m end
			local wrap = Instance.new("Model")
			m.Parent = wrap
			return wrap
		end
	end
	return nil
end

local PACK_NAMES = { "BACKPACK I", "BACKPACK II" }

local function packModel(tier: number): Model?
	local wear = ReplicatedStorage:FindFirstChild("WearKit")
	local gear = wear and wear:FindFirstChild("Gear")
	local source = gear and gear:FindFirstChild("BackpackT" .. tier)
	return if source and source:IsA("Model") then source:Clone() else nil
end

-- Put one thing on the ground at `position`: kind "Weapon" (with weaponType), "Potion", "Bandage" or "Backpack"
-- (weaponType = "1" or "2", the backpack's tier).
function LootService.Drop(kind: string, position: Vector3, weaponType: string?)
	local root = Instance.new("Part")
	root.Name = "Drop"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Transparency = 1
	root.Size = Vector3.new(2, 2, 2)
	root.CFrame = CFrame.new(position + Vector3.new(0, 2.2, 0))
	local holder = Instance.new("Model")
	holder.Name = if kind == "Weapon" then (weaponType or "Weapon") else kind
	holder:SetAttribute("Item", kind)
	if weaponType then holder:SetAttribute("WeaponType", weaponType) end
	root.Parent = holder
	holder.PrimaryPart = root

	local tier = if kind == "Backpack" then math.clamp(tonumber(weaponType) or 1, 1, 2) else 0
	if (kind == "Weapon" and weaponType) or kind == "Backpack" then
		local m = if kind == "Backpack" then packModel(tier) else weaponModel(weaponType :: string)
		if m then
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.Anchored = true
					p.CanCollide = false
					p.CanQuery = false
					p.CanTouch = false
				end
			end
			if kind == "Backpack" then
				local _, size = m:GetBoundingBox()
				m:ScaleTo(m:GetScale() * 2.2 / math.max(size.X, size.Y, size.Z))
				m:PivotTo(root.CFrame * CFrame.new(0, -0.9, 0))
			else
				-- crossbows lie flat, everything else leans a little; centred over the ring
				local r = Config.Ranged[weaponType :: string]
				local flat = r ~= nil and (r.style == "bolt" or r.style == "clip")
				m:PivotTo(root.CFrame * (if flat then CFrame.Angles(math.rad(-90), 0, 0) else CFrame.Angles(0, 0, math.rad(20))))
				local cf = m:GetBoundingBox()
				m:PivotTo(m:GetPivot() + (root.Position - cf.Position))
			end
			m.Name = "Look"
			m.Parent = holder
		end
	else
		local board = Instance.new("BillboardGui")
		board.Name = "Look"
		board.Size = UDim2.fromScale(3, 3)
		board.LightInfluence = 0
		board.AlwaysOnTop = false
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.fromScale(1, 1)
		icon.Image = ICONS[kind] or ""
		icon.Parent = board
		board.Parent = root
	end
	-- a soft gold ring on the ground so drops are easy to spot
	local ring = Instance.new("Part")
	ring.Name = "Ring"
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 205, 90)
	ring.Transparency = 0.45
	ring.Size = Vector3.new(0.15, 4, 4)
	ring.CFrame = CFrame.new(position + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = holder

	local shownName = if weaponType then (Config.WeaponNames[weaponType] or weaponType) else ""
	local object = if kind == "Weapon" then shownName:upper() elseif kind == "Backpack" then PACK_NAMES[tier] else NAMES[kind] or kind
	local p = prompt(root, "Pick up", object, 0)
	CollectionService:AddTag(holder, "LootDrop")
	holder.Parent = drops

	-- player: who to tell when the bag is full (nil for a bot)
	local function use(f: FighterService.Fighter, player: Player?): boolean
		if not holder.Parent then return false end
		if kind == "Weapon" and weaponType then
			local old = FighterService.GiveFloorWeapon(f, weaponType)
			holder:Destroy()
			if old ~= "" then LootService.Drop("Weapon", f.root.Position - Vector3.new(0, 3, 0), old) end
		elseif kind == "Backpack" then
			if not FighterService.GiveBackpack(f, tier) then
				if player then notify:FireClient(player, "PackWorse", tier) end -- the one on your back is as good: leave it
				return false
			end
			holder:Destroy()
			if player then notify:FireClient(player, "PackOn", tier) end
		elseif FighterService.AddItem(f, kind) then
			holder:Destroy()
		else
			if player then notify:FireClient(player, "BagFull", kind) end -- bag full: leave it there and say why
			return false
		end
		fx:FireAllClients("Pickup", position, kind)
		return true
	end
	botUse[holder] = function(f) return use(f, nil) end
	holder.Destroying:Once(function() botUse[holder] = nil end)
	p.Triggered:Connect(function(player: Player)
		local f = fighterOf(player)
		if f then use(f, player) end
	end)
end

local function roll(): (string, string?)
	local r = rng:NextNumber()
	local c = Config.LootChances
	if r < c.Weapon then
		return "Weapon", Config.LootWeapons[rng:NextInteger(1, #Config.LootWeapons)]
	elseif r < c.Weapon + c.Potion then
		return "Potion", nil
	elseif r < c.Weapon + c.Potion + c.Bandage then
		return "Bandage", nil
	end
	return "Backpack", if rng:NextNumber() < 0.75 then "1" else "2"
end

local function setCrate(part: BasePart, open: boolean)
	local c = crates[part]
	if not c then return end
	for _, p in c.parts do
		p.Transparency = if open then 1 else ((p:GetAttribute("LootTransparency") :: number?) or 0)
		p.CanCollide = not open and ((p:GetAttribute("LootCollide") :: boolean?) ~= false)
	end
	c.prompt.Enabled = not open
	part:SetAttribute("Opened", open)
end

local function register(part: Instance)
	if not part:IsA("BasePart") or crates[part] or not part:IsDescendantOf(MapInfo.Map()) then return end
	local model = part:FindFirstAncestorOfClass("Model")
	local parts: { BasePart } = {}
	local scope: Instance = if model and model ~= MapInfo.Map() and model.Parent ~= MapInfo.Map() then model else part
	if scope:IsA("BasePart") then table.insert(parts, scope) end
	for _, d in scope:GetDescendants() do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	for _, p in parts do
		p:SetAttribute("LootTransparency", p.Transparency)
		p:SetAttribute("LootCollide", p.CanCollide)
	end
	local p = prompt(part, "Open", "CRATE", 0) -- a tap of E opens it (the owner: holding felt broken)
	crates[part] = { parts = parts, prompt = p }
	local function open(): boolean
		if part:GetAttribute("Opened") or not playing() then return false end
		setCrate(part, true)
		local kind, weaponType = roll()
		fx:FireAllClients("CrateOpen", part.Position)
		LootService.Drop(kind, part.Position - Vector3.new(0, part.Size.Y / 2, 0), weaponType) -- on the ground under the crate
		return true
	end
	botUse[part] = function(_f) return open() end
	p.Triggered:Connect(function(player: Player)
		if fighterOf(player) then open() end
	end)
end

------------------------------------------------------------------------------------------------
-- THE ARMORY (2026-11-20, owner: "make the swords and shields laid out in the middle possible for the player to pick
-- them up, and they have to be random every game"): every weapon and shield on the stands, rack, barrels and table
-- in Map.Centre.LootZone.Dressing is a spot. Each match every spot holds a random weapon (a shield spot a random
-- shield), shown where the original stood, with a pick-up prompt. A weapon goes in slot 3 like a crate's; a shield
-- is worn for the rest of the match. The display pieces themselves wait in ServerStorage.ArmoryOriginals.
------------------------------------------------------------------------------------------------
local PROPS = { WeaponRack = true, SwordStand = true, ShieldStand = true, WeaponBarrel = true, LootTable = true, LootDais = true,
	LootCanopy = true, LootSacks = true, ArrowCrate = true }
local SHIELDS = { "Shield", "Buckler", "TowerShield" }
type Spot = { cf: CFrame, size: number, shield: boolean, current: Model? }
local spots: { Spot } = {}
local armory: Folder? = nil

local function setupArmory()
	local zone = MapInfo.Map():FindFirstChild("LootZone", true)
	local dressing = zone and zone:FindFirstChild("Dressing")
	if not dressing then return end
	local store = Instance.new("Folder")
	store.Name = "ArmoryOriginals"
	store.Parent = game:GetService("ServerStorage")
	for _, m in dressing:GetChildren() do
		if m:IsA("Model") and not PROPS[m.Name] then
			local cf, size = m:GetBoundingBox()
			table.insert(spots, { cf = cf, size = math.max(size.X, size.Y, size.Z), shield = m.Name:find("Shield") ~= nil })
			m.Parent = store
		end
	end
	local f = Instance.new("Folder")
	f.Name = "Armory"
	f.Parent = workspace
	armory = f
end

local function shieldModel(shieldType: string): Model?
	local t = Swords.Type(shieldType)
	local folder = Kit:FindFirstChild("Swords")
	local skin = if t and folder then folder:FindFirstChild(t.default) else nil
	return if skin and skin:IsA("Model") then skin:Clone() else nil
end

local function fillArmory()
	local folder = armory
	if not folder then return end
	folder:ClearAllChildren()
	for _, s in spots do
		local kind = if s.shield then SHIELDS[rng:NextInteger(1, #SHIELDS)] else Config.LootWeapons[rng:NextInteger(1, #Config.LootWeapons)]
		local m = if s.shield then shieldModel(kind) else weaponModel(kind)
		if not m then continue end
		local holder = Instance.new("Model")
		holder.Name = kind
		holder:SetAttribute("Item", if s.shield then "Shield" else "Weapon")
		holder:SetAttribute("WeaponType", kind)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
			end
		end
		-- as big as the piece that stood there, standing the same way (crossbows lie flat on the table)
		local r = Config.Ranged[kind]
		local flat = r ~= nil and (r.style == "bolt" or r.style == "clip")
		m:PivotTo(CFrame.new(s.cf.Position) * (s.cf - s.cf.Position) * (if flat then CFrame.Angles(math.rad(-90), 0, 0) else CFrame.identity))
		local _, size = m:GetBoundingBox()
		local k = math.clamp(s.size / math.max(size.X, size.Y, size.Z), 0.4, 2.5)
		m:ScaleTo(m:GetScale() * k)
		local cf = m:GetBoundingBox()
		m:PivotTo(m:GetPivot() + (s.cf.Position - cf.Position))
		m.Name = "Look"
		m.Parent = holder
		local root = Instance.new("Part")
		root.Name = "Grab"
		root.Anchored = true
		root.CanCollide = false
		root.CanQuery = false
		root.CanTouch = false
		root.Transparency = 1
		root.Size = Vector3.new(2, 2, 2)
		root.CFrame = CFrame.new(s.cf.Position)
		root.Parent = holder
		holder.PrimaryPart = root
		local p = prompt(root, "Pick up", (Config.WeaponNames[kind] or kind):upper(), 0)
		p.MaxActivationDistance = 8
		holder.Parent = folder
		s.current = holder
		local function take(f: FighterService.Fighter): boolean
			if not holder.Parent or not playing() then return false end
			if s.shield then
				FighterService.GiveFloorShield(f, kind)
			else
				local old = FighterService.GiveFloorWeapon(f, kind)
				if old ~= "" then LootService.Drop("Weapon", f.root.Position - Vector3.new(0, 3, 0), old) end
			end
			holder:Destroy()
			fx:FireAllClients("Pickup", s.cf.Position, "Weapon")
			return true
		end
		botUse[holder] = take
		holder.Destroying:Once(function() botUse[holder] = nil end)
		p.Triggered:Connect(function(player: Player)
			local f = fighterOf(player)
			if f then take(f) end
		end)
	end
end

-- BOTS (BotService): everything a bot could take right now, and taking it by the same rules as a player.
--   kind: "Crate" (closed crate), "Weapon", "Potion", "Bandage", "Backpack" (on the ground or the armory),
--   "Shield" (armory). tier: a backpack's tier.
export type BotLoot = { inst: Instance, position: Vector3, kind: string, weaponType: string?, tier: number }
function LootService.BotTargets(): { BotLoot }
	local list: { BotLoot } = {}
	if not playing() then return list end
	for inst in botUse do
		if inst:IsA("BasePart") then
			if not inst:GetAttribute("Opened") then
				table.insert(list, { inst = inst, position = inst.Position, kind = "Crate", weaponType = nil, tier = 0 })
			end
		elseif inst:IsA("Model") and inst.Parent then
			local root = inst.PrimaryPart
			local kind = inst:GetAttribute("Item")
			if root and type(kind) == "string" then
				local wt = inst:GetAttribute("WeaponType")
				local weaponType = if type(wt) == "string" then wt else nil
				local tier = if kind == "Backpack" then (tonumber(weaponType) or 1) else 0
				table.insert(list, { inst = inst, position = root.Position, kind = kind, weaponType = if kind == "Backpack" then nil else weaponType, tier = tier })
			end
		end
	end
	return list
end

-- A bot takes or opens `inst` (from BotTargets). False when it is gone, too far, or not wanted (bag full).
function LootService.BotUse(f: FighterService.Fighter, inst: Instance): boolean
	local use = botUse[inst]
	if not use or not f.alive or not f.inMatch then return false end
	local at = if inst:IsA("BasePart") then inst.Position elseif inst:IsA("Model") and inst.PrimaryPart then inst.PrimaryPart.Position else nil
	if not at or (at - f.root.Position).Magnitude > BOT_REACH + 3 then return false end
	return use(f)
end

-- New match: every crate closed, the ground empty, the armory filled with new random weapons.
function LootService.Reset()
	drops:ClearAllChildren()
	for part in crates do setCrate(part, false) end
	fillArmory()
end

function LootService.Init()
	match = ReplicatedStorage:WaitForChild("Match")
	fx = Remotes.Get("Fx")
	notify = Remotes.Get("Notify")
	local f = Instance.new("Folder")
	f.Name = "LootDrops"
	f.Parent = workspace
	drops = f
end

function LootService.Start()
	for _, part in CollectionService:GetTagged("LootSpawn") do register(part) end
	CollectionService:GetInstanceAddedSignal("LootSpawn"):Connect(register)
	setupArmory()
	fillArmory()

	match:GetAttributeChangedSignal("State"):Connect(function()
		local state = match:GetAttribute("State")
		if state == "Countdown" then
			LootService.Reset()
			for _, fighter in FighterService.All() do
				if fighter.inMatch then FighterService.ResetInventory(fighter) end
			end
		elseif state == "Lobby" then
			LootService.Reset()
			for _, fighter in FighterService.All() do FighterService.ResetInventory(fighter) end
		end
	end)

	-- a knocked-out fighter drops the weapon and the backpack they found
	FighterService.Died:Connect(function(fighter: FighterService.Fighter)
		if fighter.root.Parent and playing() then
			if fighter.floor ~= "" then
				LootService.Drop("Weapon", fighter.root.Position - Vector3.new(0, 3, 0), fighter.floor)
			end
			if fighter.pack > 0 then
				LootService.Drop("Backpack", fighter.root.Position + fighter.root.CFrame.RightVector * 3 - Vector3.new(0, 3, 0), tostring(fighter.pack))
			end
		end
	end)

	RemoteGuard.Bind(Remotes.Get("UseItem"), {
		perSecond = 4, burst = 2,
		validate = function(_player, kind) return kind == "Potion" or kind == "Bandage" end,
		handler = function(player, kind)
			local f = fighterOf(player)
			if f and playing() then FighterService.UseItem(f, kind) end
		end,
	})
end

return LootService
