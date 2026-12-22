--!strict
-- RangedService (SERVER): bows, crossbows and throwing knives. The client plays the draw / fire animation and
-- sends where it aims; the server checks the weapon and its reload, then flies the projectile itself
-- (gravity, sphere casts each step) and decides every hit. Clients only draw the flight (Fx "Shot" / "ShotHit").
--   Bow: hold to draw; a longer draw (charge 0..1) flies faster and hits harder.
--   Crossbow: one strong shot, then a reload.  Knives: quick, light throws.
-- A shield blocks a shot that comes from the front. Numbers live in Config.Ranged (placeholders until balance).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local RemoteGuard = require(ServerScriptService.Lib.RemoteGuard)
local FighterService = require(script.Parent.FighterService)

type Fighter = FighterService.Fighter
type Shot = {
	id: number, owner: Fighter, weapon: string, position: Vector3, velocity: Vector3, gravity: number,
	damage: number, travelled: number, range: number,
}

local RangedService = {}

local RADIUS = 0.7 -- how fat a projectile is when it checks for hits (kind to kids' aim)
local fx: RemoteEvent
local shots: { [number]: Shot } = {}
local nextId = 0
local ready: { [Fighter]: number } = {} -- os.clock() when the fighter may shoot again
local lastShot: { [Fighter]: number } = {}
local clips: { [Fighter]: { [string]: number } } = {} -- bolts left before the long reload (Repeater)

local function fighterOf(instance: Instance?): Fighter?
	local model = if instance then instance:FindFirstAncestorOfClass("Model") else nil
	while model do
		local f = FighterService.Get(model)
		if f then return f end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

local function finish(shot: Shot, position: Vector3?, normal: Vector3?, hitFighter: boolean)
	shots[shot.id] = nil
	fx:FireAllClients("ShotHit", shot.id, position, normal, shot.weapon, hitFighter)
end

local function strike(shot: Shot, target: Fighter, at: Vector3)
	local direction = shot.velocity.Unit
	-- each shield type covers its own arc and stops its own share (Config.Shields)
	local shield = Config.Shields[target.shield]
	local fromFront = target.root.CFrame.LookVector:Dot(-direction) > (if shield then shield.arc else Config.BlockArc)
	local damage = shot.damage
	if target.blocking and target.hasShield and fromFront then
		damage *= 1 - (if shield then shield.block else Config.BlockReduction)
		fx:FireAllClients("Block", at, -direction)
		FighterService.Reacted:Fire(target, "BlockHit")
		fx:FireAllClients("React", target.model, "BlockHit")
	else
		FighterService.Reacted:Fire(target, "HitReact")
		fx:FireAllClients("React", target.model, "HitReact")
	end
	FighterService.Damage(target, damage, shot.owner)
end

local function step(dt: number)
	for _, shot in shots do
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.RespectCanCollide = true -- grass, leaves and other decoration do not stop arrows
		local skip: { Instance } = { shot.owner.model }
		local drops = workspace:FindFirstChild("LootDrops")
		if drops then table.insert(skip, drops) end
		params.FilterDescendantsInstances = skip
		local velocity = shot.velocity - Vector3.new(0, shot.gravity * dt, 0)
		local move = (shot.velocity + velocity) * 0.5 * dt
		local result = workspace:Spherecast(shot.position, RADIUS, move, params)
		if result then
			local target = fighterOf(result.Instance)
			if target and target.alive and target.inMatch and target ~= shot.owner then
				strike(shot, target, result.Position)
				finish(shot, result.Position, result.Normal, true)
			else
				finish(shot, result.Position, result.Normal, false)
			end
			continue
		end
		shot.position += move
		shot.velocity = velocity
		shot.travelled += move.Magnitude
		if shot.travelled > shot.range or shot.position.Y < -200 then finish(shot, nil, nil, false) end
	end
end

-- Fire the fighter's ranged weapon toward `direction`. `charge` (0..1) only matters for the bow.
function RangedService.Shoot(f: Fighter, direction: Vector3, charge: number): boolean
	local r = Config.Ranged[f.weapon]
	local now = os.clock()
	if not r or not f.alive or not f.inMatch or not FighterService.CombatEnabled then return false end
	if f.blocking or now < (ready[f] or 0) or now < f.lockedUntil - 0.08 then return false end
	-- a full draw needs time: the bow cannot be fully charged right after the last shot
	if r.drawTime then
		local since = now - (lastShot[f] or 0)
		charge = math.clamp(math.min(charge, since / r.drawTime), 0.15, 1)
	else
		charge = 1
	end
	ready[f] = now + r.reload
	lastShot[f] = now
	-- a clip (the Repeater): a few quick bolts, then a long reload
	if r.clip then
		local key = f.weapon
		local left = (clips[f] and clips[f][key]) or r.clip
		left -= 1
		if left <= 0 then
			left = r.clip
			ready[f] = now + (r.clipReload or r.reload)
		end
		clips[f] = clips[f] or {}
		clips[f][key] = left
		f.model:SetAttribute("Clip", left)
	end
	-- a full longbow draw looks like a fire arrow (looks only: the damage is the full-draw damage)
	local projectile = r.projectile
	if f.weapon == "Longbow" and charge >= 0.98 then projectile = "FireArrow" end
	local look = direction.Unit
	local origin = f.root.Position + Vector3.new(0, 1.4, 0) + f.root.CFrame.LookVector * 1.6
	local speed = r.speed * (0.55 + 0.45 * charge)
	local damage = if r.minDamage then r.minDamage + (r.damage - r.minDamage) * charge else r.damage
	nextId += 1
	local shot: Shot = {
		id = nextId, owner = f, weapon = f.weapon, position = origin, velocity = look * speed, gravity = r.gravity,
		damage = damage, travelled = 0, range = r.range,
	}
	shots[shot.id] = shot
	fx:FireAllClients("Shot", shot.id, f.weapon, origin, shot.velocity, r.gravity, f.model, projectile)
	return true
end

-- The clip left in a weapon (the Repeater), for the HUD and bots.
function RangedService.ClipLeft(f: Fighter, weaponType: string): number?
	local r = Config.Ranged[weaponType]
	if not r or not r.clip then return nil end
	return (clips[f] and clips[f][weaponType]) or r.clip
end

function RangedService.Init()
	fx = Remotes.Get("Fx")
end

function RangedService.Start()
	RunService.Heartbeat:Connect(step)
	FighterService.Removed:Connect(function(f: Fighter)
		ready[f] = nil
		lastShot[f] = nil
		clips[f] = nil
	end)
	RemoteGuard.Bind(Remotes.Get("Shoot"), {
		perSecond = 6, burst = 3,
		validate = function(_player, direction, charge)
			return RemoteGuard.IsVector3(direction) and direction.Magnitude > 0.5 and direction.Magnitude < 1.5
				and RemoteGuard.IsNumber(charge, 0, 1)
		end,
		handler = function(player, direction, charge)
			local f = FighterService.FromPlayer(player)
			if f then RangedService.Shoot(f, direction, charge) end
		end,
	})
end

return RangedService
