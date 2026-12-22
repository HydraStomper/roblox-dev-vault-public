--!strict
-- FighterService (SERVER): one record per fighter (a player's character or a bot). Owns health, loadout,
-- movement state and knockouts. Other services ask it to damage or change a fighter; nothing else touches health.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Signal = require(Shared.Signal)
local Remotes = require(Shared.Remotes)
local Swords = require(Shared.Swords)
local AvatarService = require(script.Parent.AvatarService)

export type Fighter = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	player: Player?,
	name: string,
	primary: string,
	secondary: string,
	weapon: string, -- the weapon in hand right now
	slot: number, -- which slot that weapon is in: 1 primary, 2 secondary, 3 found in a crate
	floor: string, -- the weapon found in the match (slot 3), "" for none
	potions: number,
	bandages: number,
	pack: number, -- backpack found in the match: 0 none, 1 Backpack I, 2 Backpack II (more bag slots)
	shield: string, -- the shield type worn ("Shield", "Buckler", "TowerShield"), "" for none
	hasShield: boolean,
	alive: boolean,
	inMatch: boolean,
	blocking: boolean,
	sprinting: boolean,
	crouching: boolean,
	lockedUntil: number, -- os.clock() time the current attack ends
	lastHitBy: Fighter?,
	lastHitAt: number,
	naturalDeath: boolean,
}

local FighterService = {}

FighterService.CombatEnabled = false -- MatchService turns this on while a match is being played
FighterService.Added = Signal.new() -- (fighter)
FighterService.Removed = Signal.new() -- (fighter)
FighterService.Died = Signal.new() -- (fighter, killer: Fighter?)
FighterService.Reacted = Signal.new() -- (fighter, animationName), for fighters the server animates (bots)

local fighters: { [Model]: Fighter } = {}
local fxRemote: RemoteEvent

local function applyLoadout(f: Fighter)
	-- any shield type in the secondary slot is worn on the forearm (Offhand = its type)
	f.shield = if Config.Shields[f.secondary] then f.secondary else ""
	f.hasShield = f.shield ~= ""
	f.weapon = f.primary
	f.slot = 1
	f.model:SetAttribute("Weapon", f.weapon)
	f.model:SetAttribute("Slot", 1)
	f.model:SetAttribute("Offhand", f.shield)
end

-- How many potions / bandages the bag holds now (more with a backpack).
function FighterService.BagSize(f: Fighter): (number, number)
	local extra = Config.PackSlots[f.pack] or 0
	return Config.MaxPotions + extra, Config.MaxBandages + extra
end

-- Which sword skin this fighter shows for each sword type: model attributes Skin_<Type> (looks only).
-- Players: their equipped skin (player attribute SwordSkin_<Type>, set by EconomyService), else the type's default.
-- Bots: a random skin, mostly common ones (Config.BotSkinWeights, owner 2026-11-21) so rare skins stay special.
local skinRng = Random.new()
local function botSkin(list: { Swords.Skin }): string
	local total = 0
	for _, s in list do total += Config.BotSkinWeights[s.rarity] or 1 end
	local roll = skinRng:NextNumber(0, total)
	for _, s in list do
		roll -= Config.BotSkinWeights[s.rarity] or 1
		if roll <= 0 then return s.name end
	end
	return list[#list].name
end
local function publishSkins(f: Fighter)
	for _, t in Swords.Types do
		local skin = t.default
		if f.player then
			local chosen = f.player:GetAttribute("SwordSkin_" .. t.key)
			if type(chosen) == "string" and Swords.Skin(chosen) then skin = chosen end
		else
			local list = Swords.SkinsOf(t.key)
			if #list > 0 then skin = botSkin(list) end
		end
		f.model:SetAttribute("Skin_" .. t.key, skin)
	end
end

local function publishInventory(f: Fighter)
	f.model:SetAttribute("Slot3", f.floor)
	f.model:SetAttribute("Potions", f.potions)
	f.model:SetAttribute("Bandages", f.bandages)
	-- the backpack on the back (WearController draws it) and the bag's size (HUD)
	local maxP, maxB = FighterService.BagSize(f)
	f.model:SetAttribute("Pack", f.pack)
	f.model:SetAttribute("MaxPotions", maxP)
	f.model:SetAttribute("MaxBandages", maxB)
end

-- The weapon in each slot: 1 primary, 2 secondary (not a shield: a shield is worn), 3 the one found in a crate.
local function slotWeapon(f: Fighter, slot: number): string?
	if slot == 1 then return f.primary end
	if slot == 2 then return if f.hasShield then nil else f.secondary end
	if slot == 3 then return if f.floor ~= "" then f.floor else nil end
	return nil
end

local function hold(f: Fighter, slot: number)
	local weapon = slotWeapon(f, slot)
	if not weapon then return end
	f.slot = slot
	f.weapon = weapon
	f.model:SetAttribute("Weapon", weapon)
	f.model:SetAttribute("Slot", slot)
end

function FighterService.Get(model: Instance?): Fighter?
	return if model then fighters[model :: any] else nil
end

function FighterService.FromPlayer(player: Player): Fighter?
	local character = player.Character
	return if character then fighters[character] else nil
end

function FighterService.All(): { [Model]: Fighter }
	return fighters
end

function FighterService.RefreshSpeed(f: Fighter)
	if not f.alive then return end
	local adminSpeed = if f.player then (f.player:GetAttribute("AdminSpeed") :: number?) or 0 else 0
	-- behind a shield you walk at that shield's speed (a buckler is quick, a tower shield slow)
	local shield = if f.hasShield and not Config.TwoHandedMelee[f.weapon] then Config.Shields[f.shield] else nil
	f.humanoid.WalkSpeed = if adminSpeed > 0 then adminSpeed else Config.SpeedFor(f.sprinting, f.crouching, f.blocking, if shield then shield.speed else nil)
end

function FighterService.SetMove(f: Fighter, sprinting: boolean, crouching: boolean)
	if not f.alive then return end
	f.sprinting = sprinting
	f.crouching = crouching
	f.model:SetAttribute("Sprinting", sprinting)
	f.model:SetAttribute("Crouching", crouching)
	-- a crouching fighter's name tag is hidden, so sneaking works
	f.humanoid.DisplayDistanceType = if crouching then Enum.HumanoidDisplayDistanceType.None else Enum.HumanoidDisplayDistanceType.Viewer
	FighterService.RefreshSpeed(f)
end

function FighterService.SetBlocking(f: Fighter, on: boolean)
	if not f.alive then return end
	-- a bow or crossbow takes both hands: the shield is put away while one is held
	-- a greatsword or scythe also takes both hands, and blocks with the blade itself
	local ranged = Config.Ranged[f.weapon]
	local twoHandedMelee = Config.TwoHandedMelee[f.weapon] == true
	on = on and (twoHandedMelee or (f.hasShield and not (ranged and ranged.twoHanded)))
	if f.blocking == on then return end
	f.blocking = on
	f.model:SetAttribute("Blocking", on)
	FighterService.RefreshSpeed(f)
end

-- Lobby only: pick the two weapons. Returns false when the choice is not allowed (wrong hand, the same weapon
-- twice, not unlocked yet at the player's level, or over the loadout points).
function FighterService.SetLoadout(f: Fighter, primary: string, secondary: string): boolean
	if f.inMatch or not f.alive then return false end
	local xp = if f.player then ((f.player:GetAttribute("XP") :: number?) or 0) else 0
	if not Config.LoadoutAllowed(primary, secondary, xp) then return false end
	f.primary = primary
	f.secondary = secondary
	if f.player then
		f.player:SetAttribute("Primary", primary)
		f.player:SetAttribute("Secondary", secondary)
	end
	applyLoadout(f)
	return true
end

-- Change the weapon in hand: to `slot` (1-3), or to the next weapon when no slot is given.
-- A shield is worn, not swapped to.
function FighterService.Switch(f: Fighter, slot: number?)
	if not f.alive or f.blocking or os.clock() < f.lockedUntil then return end
	local target = slot
	if not target then
		for step = 1, 2 do
			local s = (f.slot - 1 + step) % 3 + 1
			if slotWeapon(f, s) then
				target = s
				break
			end
		end
	end
	if not target or target == f.slot or not slotWeapon(f, target) then return end
	if f.blocking then FighterService.SetBlocking(f, false) end
	hold(f, target)
	f.lockedUntil = os.clock() + 0.35
end

-- Start of a match (and back in the lobby): only the two loadout weapons, an empty bag, no backpack.
function FighterService.ResetInventory(f: Fighter)
	f.floor, f.potions, f.bandages, f.pack = "", 0, 0, 0
	publishInventory(f)
	applyLoadout(f)
end

-- Put on a backpack found in the match (1 or 2). False when the one worn is as good or better.
function FighterService.GiveBackpack(f: Fighter, tier: number): boolean
	if tier <= f.pack then return false end
	f.pack = math.clamp(tier, 1, #Config.PackSlots)
	publishInventory(f)
	return true
end

-- Put a weapon found in the match in slot 3 and in the hand. Returns the weapon that was in slot 3 ("" for none).
function FighterService.GiveFloorWeapon(f: Fighter, weaponType: string): string
	local old = f.floor
	f.floor = weaponType
	publishInventory(f)
	hold(f, 3)
	return old
end

-- Wear a shield found in the match (the armory in the middle) on the forearm until the match ends; the next
-- match goes back to the loadout's (ResetInventory). Returns the shield worn before ("" for none).
function FighterService.GiveFloorShield(f: Fighter, shieldType: string): string
	local old = f.shield
	f.shield = shieldType
	f.hasShield = true
	f.model:SetAttribute("Offhand", shieldType)
	publishInventory(f)
	return old
end

-- Add one potion or bandage. False when the bag already holds the most it can.
function FighterService.AddItem(f: Fighter, kind: string): boolean
	local maxP, maxB = FighterService.BagSize(f)
	if kind == "Potion" then
		if f.potions >= maxP then return false end
		f.potions += 1
	elseif kind == "Bandage" then
		if f.bandages >= maxB then return false end
		f.bandages += 1
	else
		return false
	end
	publishInventory(f)
	return true
end

-- Drink a potion or wrap a bandage: heals, plays the animation, and is busy for a moment.
function FighterService.UseItem(f: Fighter, kind: string): boolean
	if not f.alive or f.blocking or os.clock() < f.lockedUntil then return false end
	if f.humanoid.Health >= f.humanoid.MaxHealth then return false end
	if kind == "Potion" and f.potions > 0 then
		f.potions -= 1
		FighterService.Heal(f, Config.PotionHeal)
	elseif kind == "Bandage" and f.bandages > 0 then
		f.bandages -= 1
		FighterService.Heal(f, Config.BandageHeal)
	else
		return false
	end
	f.lockedUntil = os.clock() + Config.UseItemLock
	publishInventory(f)
	local animation = if kind == "Potion" then "DrinkPotion" else "Bandage"
	FighterService.Reacted:Fire(f, animation)
	fxRemote:FireAllClients("React", f.model, animation)
	fxRemote:FireAllClients("Heal", f.model, kind)
	return true
end

function FighterService.SetInMatch(f: Fighter, inMatch: boolean)
	f.inMatch = inMatch
	f.model:SetAttribute("InMatch", inMatch)
	if f.player then f.player:SetAttribute("InMatch", inMatch) end
end

local function recentAttacker(f: Fighter): Fighter?
	if f.lastHitBy and os.clock() - f.lastHitAt < 10 then return f.lastHitBy end
	return nil
end

-- Knock a fighter out: a short fall, then a burst of stars, then back to the lobby (or gone, for a bot).
function FighterService.Eliminate(f: Fighter, killer: Fighter?)
	if not f.alive then return end
	f.alive = false
	f.blocking = false
	f.model:SetAttribute("Down", true)
	f.model:SetAttribute("Blocking", false)
	if f.humanoid.Health > 1 then f.humanoid.Health = 1 end
	f.humanoid.WalkSpeed = 0
	f.humanoid.JumpHeight = 0
	FighterService.Reacted:Fire(f, "Death")
	fxRemote:FireAllClients("React", f.model, "Death")
	FighterService.Died:Fire(f, killer)
	task.delay(Config.KnockoutTime, function()
		if f.root.Parent then fxRemote:FireAllClients("Death", f.root.Position) end
		local player = f.player
		if player then
			-- every respawn is the blocky R15 body with the player's look (AvatarService; Roblox's own respawn is off)
			if player.Parent then AvatarService.Spawn(player) end
		else
			f.model:Destroy()
		end
	end)
end

-- The only way health goes down. Returns true when the damage counted.
function FighterService.Damage(target: Fighter, amount: number, attacker: Fighter?): boolean
	if not FighterService.CombatEnabled or not target.alive or not target.inMatch then return false end
	if target.player and target.player:GetAttribute("AdminGod") == true then return false end -- admin god mode
	if attacker then
		target.lastHitBy = attacker
		target.lastHitAt = os.clock()
		-- a bot hits softer than a player: its skill's share (BotService sets BotDamage), melee and ranged alike
		if not attacker.player then amount *= (attacker.model:GetAttribute("BotDamage") :: number?) or Config.BotDamageScale end
	end
	local health = target.humanoid.Health - amount
	if health <= 0 then
		FighterService.Eliminate(target, attacker or recentAttacker(target))
	else
		target.humanoid.Health = health
	end
	-- the hitter sees what they did: damage number, flash, hit-stop (FxController "Dealt")
	if attacker and attacker.player and amount > 0 then
		fxRemote:FireClient(attacker.player, "Dealt", target.model, amount, health <= 0)
	end
	return true
end

function FighterService.Heal(f: Fighter, amount: number)
	if f.alive then f.humanoid.Health = math.min(f.humanoid.MaxHealth, f.humanoid.Health + amount) end
end

function FighterService.Remove(model: Model)
	local f = fighters[model]
	if not f then return end
	fighters[model] = nil
	if f.alive then
		-- left or was removed while still standing: counts as out
		f.alive = false
		FighterService.Died:Fire(f, recentAttacker(f))
	end
	FighterService.Removed:Fire(f)
end

function FighterService.Add(model: Model, player: Player?, primary: string, secondary: string): Fighter?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then return nil end
	humanoid.MaxHealth = Config.Health
	humanoid.Health = Config.Health
	humanoid.WalkSpeed = Config.WalkSpeed
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = Config.JumpHeight
	humanoid.BreakJointsOnDeath = false
	humanoid.NameOcclusion = Enum.NameOcclusion.OccludeAll
	local f: Fighter = {
		model = model, humanoid = humanoid, root = root, player = player,
		name = if player then player.DisplayName else humanoid.DisplayName,
		primary = primary, secondary = secondary, weapon = primary, slot = 1, floor = "", potions = 0, bandages = 0, pack = 0, shield = "", hasShield = false,
		alive = true, inMatch = false, blocking = false, sprinting = false, crouching = false,
		lockedUntil = 0, lastHitBy = nil, lastHitAt = 0, naturalDeath = false,
	}
	fighters[model] = f
	model:SetAttribute("FighterName", f.name)
	model:SetAttribute("InMatch", false)
	model:SetAttribute("Down", false)
	publishInventory(f)
	publishSkins(f)
	applyLoadout(f)
	CollectionService:AddTag(model, "Fighter")
	humanoid.Died:Once(function()
		f.naturalDeath = true
		FighterService.Eliminate(f, recentAttacker(f))
	end)
	model.Destroying:Once(function() FighterService.Remove(model) end)
	FighterService.Added:Fire(f)
	return f
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not root or player.Character ~= character then return end
	local primary = (player:GetAttribute("Primary") :: string?) or Config.DefaultPrimary
	local secondary = (player:GetAttribute("Secondary") :: string?) or Config.DefaultSecondary
	-- a saved loadout that is no longer allowed (rules changed) falls back to the default
	if not Config.LoadoutAllowed(primary, secondary, (player:GetAttribute("XP") :: number?) or 0) then
		primary, secondary = Config.DefaultPrimary, Config.DefaultSecondary
	end
	FighterService.Add(character, player, primary, secondary)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character) onCharacter(player, character) end)
	player.CharacterRemoving:Connect(function(character)
		FighterService.Remove(character)
		-- Roblox only un-parents an old character; destroy it so nothing leaks
		task.delay(1, function() character:Destroy() end)
	end)
	if player.Character then task.spawn(onCharacter, player, player.Character) end
end

function FighterService.Init()
	fxRemote = Remotes.Get("Fx")
end

function FighterService.Start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do onPlayer(player) end
end

return FighterService
