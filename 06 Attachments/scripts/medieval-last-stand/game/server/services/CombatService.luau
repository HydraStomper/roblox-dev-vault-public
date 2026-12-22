--!strict
-- CombatService (SERVER): attacks and blocking. The client plays the swing at once and asks; the server
-- decides what was hit, from where the fighter really stands, at the animation's hit moment.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local MapInfo = require(Shared.MapInfo)
local Swords = require(Shared.Swords)
local Cosmetics = require(Shared.Cosmetics)
local RemoteGuard = require(ServerScriptService.Lib.RemoteGuard)
local FighterService = require(script.Parent.FighterService)

type Fighter = FighterService.Fighter

local CombatService = {}

local fxRemote: RemoteEvent
local mapParams = RaycastParams.new()
local UP = Vector3.new(0, 1, 0)
local FLAT = Vector3.new(1, 0, 1)

-- Mastery makes a player a little stronger with the weapon they grind: +1% damage and attack speed per mastery
-- level, at most +10% (Shared/Swords). Earned by playing only, never bought. Bots get none.
local function boostOf(f: Fighter, weaponName: string): number
	local player = f.player
	if not player then return 1 end
	local xp = player:GetAttribute("Mastery_" .. weaponName)
	if type(xp) ~= "number" then return 1 end
	return Swords.MasteryBoost((Cosmetics.MasteryFor(xp)))
end
CombatService.BoostOf = boostOf

local function react(target: Fighter, animationName: string)
	FighterService.Reacted:Fire(target, animationName)
	fxRemote:FireAllClients("React", target.model, animationName)
end

local function resolve(attacker: Fighter, target: Fighter, weaponName: string, attack: Config.Attack)
	local from, to = attacker.root.Position, target.root.Position
	-- walls stop hits
	if workspace:Raycast(from, to - from, mapParams) then return end
	local toAttacker = (from - to) * FLAT
	local direction = if toAttacker.Magnitude > 0.05 then toAttacker.Unit else -target.root.CFrame.LookVector
	-- blocking is only ever on with a shield or a two-handed blade (FighterService.SetBlocking); each shield type
	-- covers its own arc and stops its own share (Config.Shields)
	local guard = Config.TwoHandedMelee[target.weapon] == true
	local shield = Config.Shields[target.shield]
	local arc = if not guard and shield then shield.arc else Config.BlockArc
	local blocked = target.blocking and target.root.CFrame.LookVector:Dot(direction) > arc
	local damage = attack.damage * boostOf(attacker, weaponName)
	if weaponName == "Shield" then
		local own = Config.Shields[attacker.shield]
		if own then damage = own.bash * boostOf(attacker, attacker.shield) end
	end
	if blocked then
		damage *= 1 - (if guard then Config.GuardReduction elseif shield then shield.block else Config.BlockReduction)
		fxRemote:FireAllClients("Block", to + direction * 1.6 + UP * 0.5, direction)
		react(target, "BlockHit")
	else
		fxRemote:FireAllClients("Hit", to + direction * 0.9 + UP * 0.8, weaponName, direction, attack.heavy == true)
		react(target, if attack.heavy then "Stagger" else "HitReact")
	end
	FighterService.Damage(target, damage, attacker)
end

local function hit(attacker: Fighter, weaponName: string, weapon: Config.Weapon, attack: Config.Attack)
	if not attacker.alive or not attacker.root.Parent then return end
	if not FighterService.CombatEnabled or not attacker.inMatch then return end
	local others: { Instance } = {}
	for model, f in FighterService.All() do
		if f ~= attacker and f.alive and f.inMatch then table.insert(others, model) end
	end
	if #others == 0 then return end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = others
	local box = attacker.root.CFrame * CFrame.new(0, 0, -weapon.range / 2)
	local parts = workspace:GetPartBoundsInBox(box, Vector3.new(weapon.width, 7, weapon.range + 2), params)
	local seen: { [Fighter]: boolean } = {}
	for _, part in parts do
		local model = part:FindFirstAncestorOfClass("Model")
		local target = FighterService.Get(model)
		while model and not target do
			model = model:FindFirstAncestorOfClass("Model")
			target = FighterService.Get(model)
		end
		if target and not seen[target] then
			seen[target] = true
			resolve(attacker, target, weaponName, attack)
		end
	end
end

-- Start an attack by animation name ("Light1", "Heavy", "Finisher", "Bash"...). Returns true when it started.
function CombatService.Attack(f: Fighter, name: string): boolean
	local now = os.clock()
	if not f.alive or f.blocking or now < f.lockedUntil - 0.08 then return false end
	local weaponName = f.weapon
	if name == "Bash" then
		-- every shield type bashes with the Shield's timing; the damage is the shield's own (Config.Shields)
		if not f.hasShield then return false end
		weaponName = "Shield"
	end
	local weapon = Config.Weapons[weaponName]
	local attack = weapon and weapon.attacks[name]
	if not weapon or not attack then return false end
	local speed = boostOf(f, weaponName) -- the client plays the swing this much faster too
	f.lockedUntil = now + attack.lock / speed
	fxRemote:FireAllClients("Swing", f.model, attack.heavy == true) -- the whoosh for everyone nearby
	for _, t in attack.hits do
		-- a little early: the attacker's own screen started the swing before the request arrived
		task.delay(math.max(0, t / speed - 0.04), hit, f, weaponName, weapon, attack)
	end
	return true
end

function CombatService.Init()
	fxRemote = Remotes.Get("Fx")
	mapParams.FilterType = Enum.RaycastFilterType.Include
	mapParams.FilterDescendantsInstances = { MapInfo.Map() }
end

function CombatService.Start()
	RemoteGuard.Bind(Remotes.Get("Attack"), {
		perSecond = 12, burst = 6,
		validate = function(_player, name) return RemoteGuard.IsString(name, 16) end,
		handler = function(player, name)
			local f = FighterService.FromPlayer(player)
			if f then CombatService.Attack(f, name) end
		end,
	})
	RemoteGuard.Bind(Remotes.Get("Block"), {
		validate = function(_player, on) return RemoteGuard.IsBoolean(on) end,
		handler = function(player, on)
			local f = FighterService.FromPlayer(player)
			if f then FighterService.SetBlocking(f, on) end
		end,
	})
	RemoteGuard.Bind(Remotes.Get("Move"), {
		validate = function(_player, sprinting, crouching) return RemoteGuard.IsBoolean(sprinting) and RemoteGuard.IsBoolean(crouching) end,
		handler = function(player, sprinting, crouching)
			local f = FighterService.FromPlayer(player)
			if f then FighterService.SetMove(f, sprinting, crouching) end
		end,
	})
	RemoteGuard.Bind(Remotes.Get("Loadout"), {
		perSecond = 4, burst = 4,
		validate = function(_player, primary, secondary) return RemoteGuard.IsString(primary, 16) and RemoteGuard.IsString(secondary, 16) end,
		handler = function(player, primary, secondary)
			local f = FighterService.FromPlayer(player)
			if f then FighterService.SetLoadout(f, primary, secondary) end
		end,
	})
	RemoteGuard.Bind(Remotes.Get("Switch"), {
		perSecond = 4, burst = 2,
		validate = function(_player, slot) return slot == nil or (RemoteGuard.IsNumber(slot, 1, 3) and slot % 1 == 0) end,
		handler = function(player, slot)
			local f = FighterService.FromPlayer(player)
			if f then FighterService.Switch(f, slot) end
		end,
	})
end

return CombatService
