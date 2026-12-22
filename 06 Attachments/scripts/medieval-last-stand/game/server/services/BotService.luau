--!strict
-- BotService (SERVER): smart bots that play the game when there aren't enough players (owner spec 2026-11-21,
-- project note "Smart bots"). They fill a match up to Config.BotFill fighters, on live servers too.
--   Looks: a random friend's avatar and name of a real player in the match (Looks), random armor, mostly common skins.
--   Each bot has a skill (Easy / Decent / Good, easier when the players are new) and a personality
--   (Careful / Brave / Reckless) that decide how it fights, when it runs and heals, and where it goes.
--   Opening: some visit the middle for gear first, others go straight to the woods; then they roam the woods
--   (crouching near enemies if careful), loot crates, the armory and supply drops, swap to better weapons,
--   move out of closing zones in time, and head for the middle at the end.
--   Fights: the nearest enemy that looks beatable (players and bots alike); melee combos, heavy swings, blocking
--   and dodging; bows, crossbows and throws with real arcs (less accurate than a good player); two bots may gang up
--   on a strong player for a while; a cheer after a knockout.
--   Walking: Nav (paths around everything, terrain costs, stuck recovery).
-- The server animates bots; every number lives in Config (Bot...).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local MapInfo = require(Shared.MapInfo)
local Kit = ReplicatedStorage:WaitForChild("WeaponKit")
local WeaponAnimator = require(Kit.WeaponAnimator)
local WeaponConfig = require(Kit.WeaponConfig)
local FighterService = require(script.Parent.FighterService)
local CombatService = require(script.Parent.CombatService)
local RangedService = require(script.Parent.RangedService)
local LootService = require(script.Parent.LootService)
local SupplyDropService = require(script.Parent.SupplyDropService)
local Nav = require(script.Nav)
local Looks = require(script.Looks)

type Fighter = FighterService.Fighter
type Anim = WeaponAnimator.WeaponAnimator
type Bot = {
	f: Fighter,
	index: number,
	skillName: string,
	skill: Config.BotSkill,
	personaName: string,
	persona: Config.BotPersonality,
	nav: Nav.Nav,
	-- animations
	weaponAnim: Anim?, animWeapon: string,
	shieldAnim: Anim?, animShield: string,
	actionAnim: Anim, moveAnim: Anim, socialAnim: Anim,
	moveName: string,
	-- what it is doing (shown in the admin's bot list)
	mode: string,
	plan: string, -- "Middle" (gear up in the middle first) or "Woods"
	planUntil: number,
	roam: Vector3?,
	roamUntil: number,
	lingerUntil: number,
	target: Fighter?,
	ally: Fighter?,
	allyUntil: number,
	loot: LootService.BotLoot?,
	avoid: { [Instance]: number }, -- loot it could not reach: left alone until then
	channelUntil: number, -- opening a supply drop: stands still until then
	busyUntil: number, -- an emote or using an item: stands still until then
	fleeTo: Vector3?,
	fleeUntil: number,
	face: Vector3?,
	-- melee
	combo: number,
	nextAttack: number,
	seenAttack: number,
	reactAt: number,
	reactUntil: number,
	blockUntil: number,
	strafeTo: Vector3?,
	strafeUntil: number,
	-- ranged
	drawing: boolean,
	nextShot: number,
	-- bookkeeping
	health: number,
	hurtAt: number,
	nextThink: number,
	nextStep: number,
	cheerAt: number,
	sprint: boolean,
	crouch: boolean,
}

local BotService = {}

local THINK = 0.25
local STEP = 0.1
local LOOT_REACH = 6
local LOS = Vector3.new(0, 1.5, 0)
local SHIELDS = { "Shield", "Shield", "Buckler", "TowerShield" }
local ONE_HAND_MELEE = { "Dagger", "Sword", "Katana", "Rapier", "Cleaver", "Axe", "Spear", "Mace" }
local ONE_HAND_RANGED = { "HandCrossbow", "Thrown", "ThrowingAxes", "Javelin" }

local bots: { [Fighter]: Bot } = {}
local claims: { [Instance]: { bot: Bot, at: number } } = {} -- loot a bot is walking to (others leave it)
local kills: { [Fighter]: number } = {}
local folder: Folder
local matchFolder: Instance
local matchPlayers: { Player } = {}
local rng = Random.new()
BotService.SkillOverride = nil :: string? -- the admin's BOT SKILL ("Easy" / "Decent" / "Good"; nil = the mix)

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function pick<T>(list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

local function weighted(weights: { [string]: number }): string
	local total = 0
	for _, w in weights do total += w end
	local roll = rng:NextNumber(0, total)
	local last = ""
	for name, w in weights do
		last = name
		roll -= w
		if roll <= 0 then return name end
	end
	return last
end

local function elapsed(): number
	return (matchFolder:GetAttribute("Elapsed") :: number?) or 0
end

------------------------------------------------------------------------------------------------
-- Zones and places
------------------------------------------------------------------------------------------------
local function unsafe(position: Vector3): boolean
	if matchFolder:GetAttribute("Sudden") == true then return true end
	local zone, distance = MapInfo.ZoneAt(position)
	if zone == "Center" then
		return distance > ((matchFolder:GetAttribute("SafeRadius") :: number?) or 999)
	end
	return matchFolder:GetAttribute("Zone_" .. zone) ~= "Open"
end

local function openQuadrants(): { string }
	local list = {}
	for _, q in MapInfo.Quadrants do
		if matchFolder:GetAttribute("Zone_" .. q) == "Open" then table.insert(list, q) end
	end
	return list
end

local function centrePoint(spread: number): Vector3
	local origin = MapInfo.Origin()
	local a = rng:NextNumber(0, math.pi * 2)
	local r = rng:NextNumber(0, spread)
	return Nav.Ground(origin + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
end

-- A spot in an open quadrant `r` studs from the middle (nil when no quadrant is open).
local function quadrantPoint(r: NumberRange): Vector3?
	local open = openQuadrants()
	if #open == 0 then return nil end
	local origin = MapInfo.Origin()
	for _ = 1, 6 do
		local s = MapInfo.Signs[pick(open)]
		local base = math.atan2(s.Y, s.X)
		local a = base + math.rad(rng:NextNumber(-38, 38))
		local d = rng:NextNumber(r.Min, r.Max)
		local p = Nav.Ground(origin + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d))
		if Nav.MaterialAt(p) ~= Enum.Material.Water and not unsafe(p) then return p end
	end
	return nil
end

-- Where to roam now: the woods early on, closer in as zones close, the middle at the end.
local function roamPoint(): Vector3
	local safeRadius = (matchFolder:GetAttribute("SafeRadius") :: number?) or MapInfo.CenterRadius()
	if safeRadius < MapInfo.CenterRadius() or matchFolder:GetAttribute("Sudden") == true then
		return centrePoint(safeRadius * 0.6)
	end
	local open = #openQuadrants()
	local band = if open >= 3 and elapsed() < Config.ZoneStages[3] then Config.BotWoods else NumberRange.new(70, 240)
	return quadrantPoint(band) or centrePoint(MapInfo.CenterRadius() * 0.7)
end

-- The nearest safe place from `position`.
local function safePoint(position: Vector3): Vector3
	local origin = MapInfo.Origin()
	local safeRadius = (matchFolder:GetAttribute("SafeRadius") :: number?) or MapInfo.CenterRadius()
	if matchFolder:GetAttribute("Sudden") == true or safeRadius < MapInfo.CenterRadius() then
		return centrePoint(safeRadius * 0.5)
	end
	local best: Vector3? = nil
	for _, q in openQuadrants() do
		local s = MapInfo.Signs[q]
		local dir = Vector3.new(s.X, 0, s.Y).Unit
		local p = Nav.Ground(origin + dir * 150)
		if not best or (p - position).Magnitude < (best - position).Magnitude then best = p end
	end
	local centre = centrePoint(MapInfo.CenterRadius() * 0.5)
	if not best or (centre - position).Magnitude < (best - position).Magnitude then return centre end
	return best
end

------------------------------------------------------------------------------------------------
-- Animations
------------------------------------------------------------------------------------------------
local function blocker(bot: Bot): Anim?
	if Config.TwoHandedMelee[bot.f.weapon] then return bot.weaponAnim end
	return bot.shieldAnim
end

-- Keep the weapon / shield animations in step with what the bot holds (it can switch and pick things up).
local function syncAnims(bot: Bot)
	local f = bot.f
	if bot.animWeapon ~= f.weapon then
		if bot.weaponAnim then bot.weaponAnim:Destroy() end
		local ok, anim = pcall(WeaponAnimator.new, f.model, f.weapon)
		bot.weaponAnim = if ok then anim else nil
		bot.animWeapon = f.weapon
		if bot.weaponAnim then
			bot.weaponAnim:Play("Idle")
			bot.weaponAnim:Play("Equip")
		end
	end
	local shieldKind = if f.hasShield and not Config.TwoHandedMelee[f.weapon] then f.shield else ""
	if bot.animShield ~= shieldKind then
		if bot.shieldAnim then bot.shieldAnim:Destroy() end
		bot.shieldAnim = nil
		if shieldKind ~= "" then
			local ok, anim = pcall(WeaponAnimator.new, f.model, shieldKind)
			if ok then
				bot.shieldAnim = anim
				anim:Play("Idle")
			end
		end
		bot.animShield = shieldKind
	end
end

local function setMoveAnim(bot: Bot, name: string, speed: number?)
	if bot.moveName ~= name then
		if bot.moveName ~= "" then bot.moveAnim:Stop(bot.moveName, 0.15) end
		bot.moveName = name
		bot.moveAnim:Play(name, 0.15)
	end
	if speed then
		local track = bot.moveAnim.Tracks[name]
		if track then track:AdjustSpeed(speed) end
	end
end

local function setMove(bot: Bot, sprint: boolean, crouch: boolean)
	if bot.sprint == sprint and bot.crouch == crouch then return end
	bot.sprint, bot.crouch = sprint, crouch
	FighterService.SetMove(bot.f, sprint, crouch)
end

local function stopBlock(bot: Bot)
	if not bot.f.blocking then return end
	FighterService.SetBlocking(bot.f, false)
	local b = blocker(bot)
	if b then
		b:Stop("BlockHold", 0.15)
		b:Stop("BlockRaise", 0.1)
	end
end

local function startBlock(bot: Bot, untilTime: number)
	local f = bot.f
	local b = blocker(bot)
	if not b or Config.Ranged[f.weapon] then return end
	FighterService.SetBlocking(f, true)
	if not f.blocking then return end
	b:Play("BlockRaise")
	task.delay(0.12, function()
		if f.blocking then b:Play("BlockHold") end
	end)
	bot.blockUntil = untilTime
end

------------------------------------------------------------------------------------------------
-- Seeing and judging
------------------------------------------------------------------------------------------------
local function healthShare(f: Fighter): number
	return f.humanoid.Health / math.max(1, f.humanoid.MaxHealth)
end

local function canSee(a: Fighter, b: Fighter): boolean
	return Nav.Visible(a.root.Position + LOS, b.root.Position + LOS)
end

-- The nearest enemy it can see (for running away, sneaking and healing), and how far.
local function nearestEnemy(bot: Bot, range: number): (Fighter?, number)
	local f = bot.f
	local best: Fighter? = nil
	local bestD = range
	for _, other in FighterService.All() do
		if other ~= f and other.alive and other.inMatch and other ~= bot.ally then
			local d = (other.root.Position - f.root.Position).Magnitude
			if d < bestD and not (other.crouching and d > bot.skill.sneakSight) and (d < 10 or canSee(f, other)) then
				best, bestD = other, d
			end
		end
	end
	return best, bestD
end

-- Who to fight: close and beatable, whoever it is; whoever just hit it first.
local function chooseTarget(bot: Bot, now: number): Fighter?
	local f = bot.f
	local mine = healthShare(f)
	local attacker = if f.lastHitBy and now - f.lastHitAt < 4 and f.lastHitBy.alive and f.lastHitBy.inMatch then f.lastHitBy else nil
	local t = elapsed()
	if t < Config.BotCalm then return attacker end -- the opening seconds are for gearing up
	-- then for a while they only fight someone they run into (people gear up and spread out first)
	local sight = if t < Config.BotCalm + Config.BotSettle then math.min(bot.skill.sight, 16) else bot.skill.sight
	local best: Fighter? = attacker
	local bestScore = if attacker then -1e9 else math.huge
	local current = bot.target
	for _, other in FighterService.All() do
		if other ~= f and other.alive and other.inMatch and other ~= bot.ally and other ~= attacker then
			local d = (other.root.Position - f.root.Position).Magnitude
			if d <= sight and not (other.crouching and d > bot.skill.sneakSight) and (d < 10 or canSee(f, other)) then
				local theirs = healthShare(other)
				-- a careful bot leaves a stronger enemy alone unless it is right there
				local avoid = bot.personaName == "Careful" and theirs > mine + 0.15 and d > 14
				if not avoid then
					local score = d - (mine - theirs) * 40 * bot.skill.judge
					if other == current then score -= 12 end -- stay on the one it is fighting
					if score < bestScore then best, bestScore = other, score end
				end
			end
		end
	end
	return best
end

-- Two bots fighting the same strong player may gang up on them for a while.
local function maybeTeamUp(bot: Bot, target: Fighter, now: number)
	if bot.ally or not target.player then return end
	local strong = (kills[target] or 0) >= 2 or healthShare(target) > 0.7
	if not strong then return end
	for _, other in bots do
		if other ~= bot and other.target == target and other.ally == nil and other.f.alive
			and (other.f.root.Position - bot.f.root.Position).Magnitude < 60 then
			if rng:NextNumber() < Config.BotTeamUp then
				local untilTime = now + rng:NextNumber(Config.BotTeamUpTime.Min, Config.BotTeamUpTime.Max)
				bot.ally, other.ally = other.f, bot.f
				bot.allyUntil, other.allyUntil = untilTime, untilTime
			end
			return
		end
	end
end

------------------------------------------------------------------------------------------------
-- Weapons
------------------------------------------------------------------------------------------------
local function value(weaponType: string): number
	return Config.BotWeaponValue[weaponType] or 0
end

-- The weapon in each slot (1 primary, 2 secondary unless it is a shield, 3 found).
local function slotWeapon(f: Fighter, slot: number): string?
	if slot == 1 then return f.primary end
	if slot == 2 then return if Config.Shields[f.secondary] then nil else f.secondary end
	if slot == 3 then return if f.floor ~= "" then f.floor else nil end
	return nil
end

-- The best melee slot and the best ranged slot.
local function bestSlots(f: Fighter): (number?, number?)
	local melee, ranged = nil, nil
	local mv, rv = -1, -1
	for slot = 1, 3 do
		local w = slotWeapon(f, slot)
		if w then
			if Config.Ranged[w] then
				if value(w) > rv then ranged, rv = slot, value(w) end
			elseif Config.Weapons[w] then
				if value(w) > mv then melee, mv = slot, value(w) end
			end
		end
	end
	return melee, ranged
end

local function hold(bot: Bot, slot: number?, now: number)
	local f = bot.f
	if not slot or slot == f.slot or bot.drawing or now < f.lockedUntil then return end
	stopBlock(bot)
	FighterService.Switch(f, slot)
	syncAnims(bot)
end

-- Is this loot worth walking to?
local function wants(bot: Bot, item: LootService.BotLoot): boolean
	local f = bot.f
	if item.kind == "Crate" then return true end
	if item.kind == "Weapon" and item.weaponType then
		-- better than the best one of its kind it already has (a bow is weighed against bows, a sword against blades)
		local v = value(item.weaponType)
		local isRanged = Config.Ranged[item.weaponType] ~= nil
		local best = 0
		for slot = 1, 3 do
			local w = slotWeapon(f, slot)
			if w and (Config.Ranged[w] ~= nil) == isRanged then best = math.max(best, value(w)) end
		end
		if f.floor ~= "" and value(f.floor) >= v then return false end
		return v > best or (best == 0 and v >= 3)
	end
	if item.kind == "Potion" or item.kind == "Bandage" then
		local maxP, maxB = FighterService.BagSize(f)
		return if item.kind == "Potion" then f.potions < maxP else f.bandages < maxB
	end
	if item.kind == "Backpack" then return item.tier > f.pack end
	if item.kind == "Shield" then
		local two = Config.TwoHandedMelee[f.primary] or (Config.Ranged[f.primary] and Config.Ranged[f.primary].twoHanded)
		return not f.hasShield and not two
	end
	return false
end

local function chooseLoot(bot: Bot, radius: number, now: number): LootService.BotLoot?
	local f = bot.f
	local best: LootService.BotLoot? = nil
	local bestD = radius
	for _, item in LootService.BotTargets() do
		local claim = claims[item.inst]
		local free = (not claim or claim.bot == bot or now - claim.at > 8 or not claim.bot.f.alive) and now >= (bot.avoid[item.inst] or 0)
		local early = elapsed() < Config.BotCalm + Config.BotSettle
		local inMiddle = flat(item.position - MapInfo.Origin()).Magnitude < MapInfo.CenterRadius() + 15
		if free and not unsafe(item.position) and not (early and bot.plan == "Woods" and inMiddle) then
			local d = (item.position - f.root.Position).Magnitude
			if d < bestD and wants(bot, item) then best, bestD = item, d end
		end
	end
	if best then claims[best.inst] = { bot = bot, at = now } end
	return best
end

------------------------------------------------------------------------------------------------
-- Fighting
------------------------------------------------------------------------------------------------
-- Which way to throw or shoot so the shot lands on `target` (a real arc, leading a runner by the bot's skill,
-- with the bot's aim error).
local function aimAt(bot: Bot, target: Fighter, speed: number, gravity: number): Vector3
	local f = bot.f
	local from = f.root.Position + Vector3.new(0, 1.4, 0) + f.root.CFrame.LookVector * 1.6
	local goal = target.root.Position + Vector3.new(0, 0.5, 0)
	local velocity = target.root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local predicted = goal
	for _ = 1, 2 do
		local t = (predicted - from).Magnitude / speed
		predicted = goal + velocity * t * bot.skill.lead
	end
	local delta = predicted - from
	local across = flat(delta)
	local d = across.Magnitude
	local dir: Vector3
	if d < 0.5 or gravity <= 0 then
		dir = delta.Unit
	else
		local v2 = speed * speed
		local disc = v2 * v2 - gravity * (gravity * d * d + 2 * delta.Y * v2)
		local angle = if disc < 0 then math.rad(45) else math.atan((v2 - math.sqrt(disc)) / (gravity * d))
		dir = across.Unit * math.cos(angle) + Vector3.yAxis * math.sin(angle)
	end
	local s = math.rad(bot.skill.spread)
	return (CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(rng:NextNumber(-s, s), rng:NextNumber(-s, s), 0)).LookVector
end

local function shoot(bot: Bot, target: Fighter, now: number)
	local f = bot.f
	local r = Config.Ranged[f.weapon]
	local anim = bot.weaponAnim
	if not r or not anim or bot.drawing then return end
	bot.drawing = true
	local weaponType = f.weapon
	local function fire(charge: number, delay: number)
		task.delay(delay, function()
			bot.drawing = false
			if not f.alive or f.weapon ~= weaponType or not target.alive then return end
			local speed = r.speed * (if r.drawTime then (0.55 + 0.45 * charge) else 1)
			RangedService.Shoot(f, aimAt(bot, target, speed, r.gravity), charge)
		end)
	end
	if r.style == "draw" then
		-- easy bots let go early now and then; better ones draw fully
		local drawTime = r.drawTime or 0.8
		local share = if bot.skillName == "Easy" then rng:NextNumber(0.55, 1) else rng:NextNumber(0.85, 1)
		anim:Play("Draw", nil, 0.8 / drawTime)
		task.delay(drawTime * share, function()
			if not f.alive or f.weapon ~= weaponType then
				bot.drawing = false
				return
			end
			anim:Stop("Draw", 0.05)
			anim:Play("Release")
			fire(share, 0)
		end)
	elseif r.style == "bolt" then
		anim:Play("Fire")
		fire(1, 0)
		task.delay(0.3, function()
			if f.weapon == weaponType and bot.weaponAnim == anim then
				local track = anim:Play("Reload")
				if track and track.Length > 0 then track:AdjustSpeed(math.clamp(track.Length / math.max(0.3, r.reload - 0.35), 0.4, 2.5)) end
			end
		end)
	elseif r.style == "clip" then
		anim:Play("Fire")
		fire(1, 0)
		if (RangedService.ClipLeft(f, weaponType) or 2) <= 1 then
			task.delay(0.2, function()
				if f.weapon == weaponType and bot.weaponAnim == anim then anim:Play("Reload") end
			end)
		end
	elseif weaponType == "Thrown" then
		anim:Play("QuickThrow")
		fire(1, 0.12)
	else
		anim:Play("Throw")
		fire(1, if weaponType == "Javelin" then 0.3 else 0.18)
	end
	local reload = if r.clip and (RangedService.ClipLeft(f, weaponType) or 2) <= 1 then (r.clipReload or r.reload) else r.reload
	bot.nextShot = now + reload + (if r.drawTime then r.drawTime else 0) + rng:NextNumber(bot.skill.pause.Min, bot.skill.pause.Max) * 0.6
end

-- Answer the target's swing: block (with a shield or a two-handed weapon) or step aside, after the bot's reaction.
local function defend(bot: Bot, target: Fighter, d: number, now: number)
	local f = bot.f
	local theirs = Config.Weapons[target.weapon]
	local swinging = target.lockedUntil > now and theirs ~= nil and d <= theirs.range + 2
		and target.root.CFrame.LookVector:Dot(flat(f.root.Position - target.root.Position).Unit) > 0.4
	if swinging and target.lockedUntil ~= bot.seenAttack then
		bot.seenAttack = target.lockedUntil
		bot.reactAt = now + bot.skill.reaction * rng:NextNumber(0.8, 1.25)
		bot.reactUntil = target.lockedUntil
	end
	if bot.reactAt > 0 and now >= bot.reactAt then
		bot.reactAt = 0
		if now < bot.reactUntil then
			local canBlock = blocker(bot) ~= nil and not Config.Ranged[f.weapon]
			local roll = rng:NextNumber()
			if canBlock and roll < bot.skill.block then
				startBlock(bot, bot.reactUntil + 0.15)
			elseif roll < bot.skill.block + bot.skill.dodge then
				local away = flat(f.root.Position - target.root.Position)
				local side = f.root.CFrame.RightVector * (if rng:NextNumber() < 0.5 then 7 else -7)
				bot.nav:Sidestep(f.root.Position + side + (if away.Magnitude > 0.1 then away.Unit * 3 else Vector3.zero), 0.45)
				setMove(bot, true, false)
			end
		end
	end
	-- raise the guard ahead of time now and then, while waiting to swing (a player holds block the same way)
	if not f.blocking and bot.reactAt == 0 and theirs and d <= theirs.range + 1.5 and now < bot.nextAttack - 0.25
		and blocker(bot) ~= nil and not Config.Ranged[f.weapon] and rng:NextNumber() < bot.skill.block * 0.35 then
		startBlock(bot, now + rng:NextNumber(0.35, 0.8))
	end
	if f.blocking and now >= bot.blockUntil then stopBlock(bot) end
end

local function melee(bot: Bot, target: Fighter, d: number, now: number)
	local f = bot.f
	local w = Config.Weapons[f.weapon]
	if not w then return end
	local reach = w.range - 1.2
	defend(bot, target, d, now)
	if d > reach then
		bot.face = nil
		setMove(bot, d > 14 or healthShare(target) < 0.3, false)
		bot.nav:To(target.root.Position, math.max(1.5, reach - 0.8))
		return
	end
	bot.face = target.root.Position
	setMove(bot, false, false)
	-- better bots circle a little between swings
	if bot.skill.strafe and now >= bot.strafeUntil and now >= f.lockedUntil and not f.blocking then
		local around = flat(f.root.Position - target.root.Position)
		if around.Magnitude > 0.1 then
			local a = math.rad(if rng:NextNumber() < 0.5 then 35 else -35)
			local dir = CFrame.Angles(0, a, 0):VectorToWorldSpace(around.Unit)
			bot.strafeTo = target.root.Position + dir * math.max(2, reach - 1)
		end
		bot.strafeUntil = now + rng:NextNumber(1.2, 2.4)
	end
	if bot.strafeTo and now < bot.strafeUntil - 0.7 then
		bot.nav:To(bot.strafeTo, 1)
	else
		bot.nav:Stop()
	end
	if f.blocking or now < bot.nextAttack or now < f.lockedUntil - 0.05 then return end
	local types = WeaponConfig.Types[f.weapon]
	local lights = if types then types.lights else {}
	local name = (if types then types.heavy else nil) or "Heavy"
	local chained = false
	if #lights > 0 and rng:NextNumber() >= bot.skill.heavy then
		if bot.combo >= #lights or now - bot.nextAttack > 1.2 then bot.combo = 0 end
		bot.combo += 1
		name = lights[bot.combo]
		chained = bot.combo < #lights and rng:NextNumber() < bot.skill.chain
	else
		bot.combo = 0
	end
	if not w.attacks[name] then return end
	if CombatService.Attack(f, name) then
		local anim = bot.weaponAnim
		if anim then anim:Play(name, nil, Config.TempoOf(f.weapon)) end
		local lock = w.attacks[name].lock
		bot.nextAttack = now + lock + (if chained then rng:NextNumber(0.03, 0.12) else rng:NextNumber(bot.skill.pause.Min, bot.skill.pause.Max))
		if not chained then bot.combo = 0 end
	end
end

local function ranged(bot: Bot, target: Fighter, d: number, now: number)
	local f = bot.f
	local r = Config.Ranged[f.weapon]
	if not r then return end
	local near, far = bot.skill.range.Min, math.min(bot.skill.range.Max, r.range * 0.8)
	local seen = canSee(f, target)
	stopBlock(bot)
	if d > far or not seen then
		bot.face = nil
		setMove(bot, d > far + 25, false)
		bot.nav:To(target.root.Position, near)
		return
	end
	bot.face = target.root.Position
	setMove(bot, false, false)
	if d < near * 0.6 then
		-- too close: back off while shooting
		local away = flat(f.root.Position - target.root.Position)
		if away.Magnitude > 0.1 then bot.nav:To(Nav.Ground(f.root.Position + away.Unit * 12), 2) end
	else
		-- better bots side-step between shots; the others stand and shoot
		if bot.skill.strafe and now >= bot.strafeUntil then
			local side = f.root.CFrame.RightVector * (if rng:NextNumber() < 0.5 then 8 else -8)
			bot.strafeTo = Nav.Ground(f.root.Position + side)
			bot.strafeUntil = now + rng:NextNumber(1.5, 3)
		end
		if bot.strafeTo and now < bot.strafeUntil - 0.8 then
			bot.nav:To(bot.strafeTo :: Vector3, 2)
		else
			bot.nav:Stop()
		end
	end
	if not bot.drawing and now >= bot.nextShot and now >= f.lockedUntil then shoot(bot, target, now) end
end

local function fight(bot: Bot, target: Fighter, now: number)
	local f = bot.f
	local d = (target.root.Position - f.root.Position).Magnitude
	local meleeSlot, rangedSlot = bestSlots(f)
	local want = if d > 16 and rangedSlot then rangedSlot elseif meleeSlot then meleeSlot else rangedSlot
	hold(bot, want, now)
	bot.mode = "Fight " .. target.name
	if Config.Ranged[f.weapon] then ranged(bot, target, d, now) else melee(bot, target, d, now) end
end

------------------------------------------------------------------------------------------------
-- Thinking
------------------------------------------------------------------------------------------------
local function heal(bot: Bot, now: number): boolean
	local f = bot.f
	local missing = f.humanoid.MaxHealth - f.humanoid.Health
	if missing <= 0 or now < f.lockedUntil then return false end
	local kind = if f.potions > 0 and (missing >= 30 or f.bandages == 0) then "Potion" elseif f.bandages > 0 then "Bandage" else nil
	if not kind then return false end
	stopBlock(bot)
	bot.nav:Stop()
	if FighterService.UseItem(f, kind) then
		bot.busyUntil = now + Config.UseItemLock
		bot.mode = "Heal"
		return true
	end
	return false
end

local function think(bot: Bot, now: number)
	local f = bot.f
	if not f.alive or not f.root.Parent then return end
	if folder:GetAttribute("Frozen") == true then
		bot.nav:Stop()
		return
	end
	if not (f.inMatch and FighterService.CombatEnabled) then
		bot.nav:Stop()
		bot.mode = "Wait"
		return
	end
	-- hurt?
	local health = f.humanoid.Health
	if health < bot.health - 0.5 then bot.hurtAt = now end
	bot.health = health
	if bot.ally and (now >= bot.allyUntil or not bot.ally.alive) then bot.ally = nil end
	syncAnims(bot)
	if now < bot.busyUntil then return end

	-- opening a supply drop: stand by it for the hold time
	if bot.channelUntil > 0 then
		if now - bot.hurtAt < 0.5 then
			bot.channelUntil = 0
		elseif now >= bot.channelUntil then
			bot.channelUntil = 0
			if SupplyDropService.BotOpen(f) then bot.actionAnim:Play("Pickup") end
		else
			return
		end
	end

	local share = healthShare(f)
	local threat, threatD = nearestEnemy(bot, 45)

	-- 1. out of a closing zone, in time
	if unsafe(f.root.Position) then
		bot.mode = "Leave zone"
		bot.face = nil
		stopBlock(bot)
		setMove(bot, true, false)
		bot.nav:To(safePoint(f.root.Position), 6)
		if threat and threatD < 8 then fight(bot, threat, now) end
		return
	end

	-- 2. low: run to the woods and heal (a brave bot keeps fighting an enemy who is lower than itself)
	local target = chooseTarget(bot, now)
	local flee = share < bot.persona.flee
	if flee and bot.personaName == "Brave" and target and healthShare(target) < share then flee = false end
	if flee and threat and (threatD < 35 or now - bot.hurtAt < 3) then
		if not bot.fleeTo or now >= bot.fleeUntil or bot.nav.failed then
			local away = flat(f.root.Position - threat.root.Position)
			local dir = if away.Magnitude > 0.1 then away.Unit else flat(f.root.CFrame.LookVector).Unit
			local spot = Nav.Ground(f.root.Position + dir * rng:NextNumber(60, 90))
			if unsafe(spot) or Nav.MaterialAt(spot) == Enum.Material.Water then spot = roamPoint() end
			bot.fleeTo = spot
			bot.fleeUntil = now + 4
			bot.nav:Reset()
		end
		bot.mode = "Run away"
		bot.target = nil
		bot.face = nil
		stopBlock(bot)
		setMove(bot, true, false)
		bot.nav:To(bot.fleeTo :: Vector3, 4)
		-- cornered: fight back
		if threatD < 6 then fight(bot, threat, now) end
		return
	end
	bot.fleeTo = nil

	-- 3. heal when nobody is close
	if share < bot.persona.heal and (not threat or threatD > 30) and now - bot.hurtAt > 2.5 and heal(bot, now) then return end

	-- 4. fight
	if target then
		if target ~= bot.target then maybeTeamUp(bot, target, now) end
		bot.target = target
		bot.loot = nil
		fight(bot, target, now)
		return
	end
	bot.target = nil
	bot.face = nil
	stopBlock(bot)

	-- a cheer after a knockout, when nobody is close
	if bot.cheerAt > 0 and now >= bot.cheerAt then
		bot.cheerAt = 0
		if not threat then
			bot.nav:Stop()
			bot.socialAnim:Play("Cheer")
			bot.busyUntil = now + 1.3
			bot.mode = "Cheer"
			return
		end
	end

	-- 5. loot: a supply drop (bold bots), else crates and things on the ground nearby
	-- (a careful bot only goes when nobody is close to it)
	local drop = SupplyDropService.BotTarget()
	if drop and share > 0.45 and (drop - f.root.Position).Magnitude < 170 and (bot.personaName ~= "Careful" or not threat) then
		bot.mode = "Supply drop"
		setMove(bot, (drop - f.root.Position).Magnitude > 20, false)
		bot.nav:To(drop, 5)
		if (flat(drop - f.root.Position)).Magnitude < 8 then
			bot.nav:Stop()
			bot.channelUntil = now + Config.SupplyDropHold + 0.1
		end
		return
	end
	local item = bot.loot
	if item and (not item.inst.Parent or (item.kind == "Crate" and item.inst:GetAttribute("Opened"))) then item = nil end
	if not item or bot.nav.failed then
		if bot.nav.failed then
			bot.nav:Reset()
			if item then
				bot.avoid[item.inst] = now + 40 -- could not get there: leave it for a while
				claims[item.inst] = nil
			end
		end
		item = chooseLoot(bot, if bot.plan == "Middle" then 45 else bot.persona.loot, now)
		bot.loot = item
	end
	if item then
		local d = flat(item.position - f.root.Position).Magnitude
		bot.mode = "Loot " .. item.kind
		setMove(bot, d > 25, false)
		if d < LOOT_REACH + 3 or bot.nav:Arrived() then
			bot.nav:Stop()
			if LootService.BotUse(f, item.inst) then
				bot.actionAnim:Play("Pickup")
				bot.busyUntil = now + 0.45
				syncAnims(bot)
			end
			claims[item.inst] = nil
			bot.loot = nil
		else
			-- stand beside it (on the ground in front of a crate, not on top of it)
			local toBot = flat(f.root.Position - item.position)
			local beside = item.position + (if toBot.Magnitude > 0.1 then toBot.Unit * 3.5 else Vector3.zero)
			bot.nav:To(Nav.Ground(beside), LOOT_REACH - 1.5)
		end
		return
	end

	-- 6. roam: the middle first for some, then the woods (crouching near enemies if careful)
	local geared = f.floor ~= "" or f.potions + f.bandages > 0 or f.pack > 0
	if bot.plan == "Middle" and (now >= bot.planUntil or (geared and rng:NextNumber() < 0.35) or elapsed() > Config.BotCalm + 25) then
		bot.plan = "Woods"
		bot.roam = nil
	end
	if not bot.roam or bot.nav.failed or now >= bot.roamUntil or unsafe(bot.roam :: Vector3) then
		bot.nav:Reset()
		bot.roam = if bot.plan == "Middle" then centrePoint(MapInfo.CenterRadius() * 0.7) else roamPoint()
		bot.roamUntil = now + rng:NextNumber(25, 40)
		bot.lingerUntil = 0
	end
	local roam = bot.roam :: Vector3
	local sneak = bot.persona.sneak and threat ~= nil and threatD < 45 and bot.plan == "Woods"
	if bot.nav:Arrived() or flat(roam - f.root.Position).Magnitude < 6 then
		-- look around for a few seconds, then pick the next spot
		if bot.lingerUntil == 0 then bot.lingerUntil = now + rng:NextNumber(2, 7) end
		bot.mode = "Look around"
		setMove(bot, false, sneak)
		if now >= bot.lingerUntil then bot.roamUntil = 0 end
		return
	end
	bot.mode = if bot.plan == "Middle" then "To the middle" else (if sneak then "Sneak" else "Roam the woods")
	setMove(bot, not sneak and bot.plan == "Middle", sneak)
	bot.nav:To(roam, 4)
end

-- Every frame: turn smoothly toward what it fights; ten times a second: walk the path and pick the leg animation.
local function frame(bot: Bot, now: number, dt: number)
	local f = bot.f
	if not f.alive or not f.root.Parent then return end
	local face = bot.face
	if face and FighterService.CombatEnabled then
		f.humanoid.AutoRotate = false
		local pos = f.root.Position
		local want = flat(face - pos)
		if want.Magnitude > 0.2 then
			local look = flat(f.root.CFrame.LookVector)
			local turned = look:Lerp(want.Unit, math.clamp(dt * 10, 0, 1))
			if turned.Magnitude > 0.05 then f.root.CFrame = CFrame.lookAt(pos, pos + turned) end
		end
	else
		f.humanoid.AutoRotate = true
	end
	if now < bot.nextStep then return end
	bot.nextStep = now + STEP
	if now >= bot.busyUntil and bot.channelUntil == 0 and FighterService.CombatEnabled and folder:GetAttribute("Frozen") ~= true then
		bot.nav:Step(now)
	end
	local state = f.humanoid:GetState()
	local speed = (f.root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	if state == Enum.HumanoidStateType.Freefall then
		setMoveAnim(bot, "Fall")
	elseif speed < 0.8 then
		setMoveAnim(bot, if f.crouching then "CrouchIdle" else "Idle")
	elseif f.crouching then
		setMoveAnim(bot, "CrouchWalk", math.clamp(speed / Config.CrouchSpeed, 0.5, 1.5))
	elseif speed > Config.WalkSpeed + 3 then
		setMoveAnim(bot, "Run", math.clamp(speed / Config.SprintSpeed, 0.6, 1.5))
	else
		setMoveAnim(bot, "Walk", math.clamp(speed / Config.WalkSpeed, 0.5, 1.5))
	end
end

------------------------------------------------------------------------------------------------
-- Making bots
------------------------------------------------------------------------------------------------
local function rollSkill(): string
	if BotService.SkillOverride then return BotService.SkillOverride end
	-- new players meet an easier mix
	local newcomers = #matchPlayers > 0
	for _, p in matchPlayers do
		if Config.LevelFor((p:GetAttribute("XP") :: number?) or 0) > Config.BotNewLevel then newcomers = false end
	end
	return weighted(if newcomers then Config.BotSkillMixNew else Config.BotSkillMix)
end

local function rollPersona(): string
	local weights = {}
	for name, p in Config.BotPersonalities do weights[name] = p.weight end
	return weighted(weights)
end

-- Any weapon in the game, in a loadout that makes sense (a shield with a one-handed weapon, a sidearm with a bow).
local function rollLoadout(): (string, string)
	-- mostly melee fighters (about 3 in 10 start with a bow, crossbow or throws)
	local primary = pick(Config.Primaries)
	for _ = 1, 4 do
		if not Config.Ranged[primary] or rng:NextNumber() < Config.BotRangedShare then break end
		primary = pick(Config.Primaries)
	end
	local r = Config.Ranged[primary]
	local secondary: string
	if r and r.twoHanded then
		secondary = pick(ONE_HAND_MELEE)
	elseif r then
		secondary = if rng:NextNumber() < 0.5 then pick(SHIELDS) else pick(ONE_HAND_MELEE)
	elseif Config.TwoHandedMelee[primary] then
		secondary = if rng:NextNumber() < 0.5 then pick(ONE_HAND_RANGED) else "Dagger"
	else
		secondary = if rng:NextNumber() < 0.65 then pick(SHIELDS) else pick(ONE_HAND_RANGED)
	end
	if secondary == primary then secondary = if primary == "Dagger" then "Sword" else "Dagger" end
	return primary, secondary
end

-- Tell the bots who the real players of the coming match are (skill mix) and make bodies ahead (call in the lobby).
function BotService.Prepare(players: { Player })
	matchPlayers = players
	local count = math.max(0, Config.BotFill - #players)
	if count > 0 then Looks.Prepare(count, players) end
end

-- Add one bot standing at `cframe`. `index` numbers it; `skillName` forces a skill (admin), else the mix.
function BotService.Spawn(cframe: CFrame, index: number, skillName: string?): Fighter?
	local look = Looks.Take() or Looks.Quick()
	if not look then
		warn("[BotService] no body for a bot (ServerStorage.BotRig is missing)")
		return nil
	end
	local rig = look.model
	rig.Name = "Bot" .. index
	local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayName = look.name
	rig:PivotTo(cframe)
	rig.Parent = folder
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	root:SetNetworkOwner(nil)

	local skillName2 = if skillName and Config.BotSkills[skillName] then skillName else rollSkill()
	local skill = Config.BotSkills[skillName2]
	local personaName = rollPersona()
	rig:SetAttribute("BotSkill", skillName2)
	rig:SetAttribute("BotPersona", personaName)
	rig:SetAttribute("BotDamage", skill.damage)
	rig:SetAttribute("BotFriend", look.friend)
	-- a random armor set (looks only), drawn by every client's WearController
	rig:SetAttribute("Armor", pick(Cosmetics.Armor).name)

	local primary, secondary = rollLoadout()
	local f = FighterService.Add(rig, nil, primary, secondary)
	if not f then
		rig:Destroy()
		return nil
	end
	local persona = Config.BotPersonalities[personaName]
	local now = os.clock()
	local bot: Bot = {
		f = f, index = index, skillName = skillName2, skill = skill, personaName = personaName, persona = persona,
		nav = Nav.new(rig, humanoid, root),
		weaponAnim = nil, animWeapon = "", shieldAnim = nil, animShield = "",
		actionAnim = WeaponAnimator.new(rig, "Action"), moveAnim = WeaponAnimator.new(rig, "Movement"), socialAnim = WeaponAnimator.new(rig, "Social"),
		moveName = "",
		mode = "Wait", plan = if rng:NextNumber() < persona.middle then "Middle" else "Woods", planUntil = now + rng:NextNumber(18, 32),
		roam = nil, roamUntil = 0, lingerUntil = 0, target = nil, ally = nil, allyUntil = 0, loot = nil, avoid = {},
		channelUntil = 0, busyUntil = 0, fleeTo = nil, fleeUntil = 0, face = nil,
		combo = 0, nextAttack = 0, seenAttack = 0, reactAt = 0, reactUntil = 0, blockUntil = 0, strafeTo = nil, strafeUntil = 0,
		drawing = false, nextShot = 0,
		health = humanoid.Health, hurtAt = 0, nextThink = now + rng:NextNumber(0, THINK), nextStep = now, cheerAt = 0,
		sprint = false, crouch = false,
	}
	syncAnims(bot)
	setMoveAnim(bot, "Idle")
	bots[f] = bot
	-- a wave from the spawn pad now and then
	if rng:NextNumber() < Config.BotWave then
		task.delay(rng:NextNumber(0.5, 2.5), function()
			if f.alive and not FighterService.CombatEnabled then bot.socialAnim:Play("Wave") end
		end)
	end
	return f
end

-- Remove every bot (end of a match).
function BotService.Clear()
	for f in bots do
		if f.model.Parent then f.model:Destroy() end
	end
	table.clear(bots)
	table.clear(claims)
	table.clear(kills)
	Looks.NewMatch()
end

-- One line per bot (the admin's BOT LIST).
function BotService.Describe(): string
	local lines = {}
	for _, bot in bots do
		local f = bot.f
		table.insert(lines, string.format("%s: %s %s, %d hp, %s%s, %s", f.name, bot.skillName, bot.personaName, math.floor(f.humanoid.Health),
			f.weapon, if bot.ally then " (teamed with " .. bot.ally.name .. ")" else "", bot.mode))
	end
	table.sort(lines)
	if #lines == 0 then return "No bots in this match" .. " (" .. Looks.ReadyCount() .. " bodies ready)" end
	return table.concat(lines, "\n")
end

function BotService.SetFriendLooks(on: boolean)
	Looks.UseFriends = on
end

function BotService.Init()
	matchFolder = ReplicatedStorage:WaitForChild("Match")
	local f = Instance.new("Folder")
	f.Name = "Bots"
	f.Parent = workspace
	folder = f
	Nav.SetWorld({ MapInfo.Map(), workspace.Terrain })
end

function BotService.Start()
	FighterService.Reacted:Connect(function(f: Fighter, animationName: string)
		local bot = bots[f]
		if not bot then return end
		if animationName == "BlockHit" then
			local b = blocker(bot)
			if b then b:Play("BlockHit") end
		elseif animationName == "Victory" then
			bot.nav:Stop()
			bot.socialAnim:Play("Victory")
		else
			if animationName == "Death" then
				bot.nav:Stop()
				bot.face = nil
				setMoveAnim(bot, "Idle")
			end
			bot.actionAnim:Play(animationName)
		end
	end)
	FighterService.Died:Connect(function(f: Fighter, killer: Fighter?)
		if killer and killer ~= f then
			kills[killer] = (kills[killer] or 0) + 1
			local bot = bots[killer]
			if bot and rng:NextNumber() < Config.BotCheer then bot.cheerAt = os.clock() + 0.6 end
		end
		for _, bot in bots do
			if bot.target == f then bot.target = nil end
			if bot.ally == f then bot.ally = nil end
		end
	end)
	FighterService.Removed:Connect(function(f: Fighter)
		bots[f] = nil
	end)
	Players.PlayerRemoving:Connect(function(p)
		local i = table.find(matchPlayers, p)
		if i then table.remove(matchPlayers, i) end
	end)
	local last = os.clock()
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local dt = now - last
		last = now
		for _, bot in bots do
			local ok, err = pcall(frame, bot, now, dt)
			if not ok then warn("[BotService] frame:", err) end
			if now >= bot.nextThink then
				bot.nextThink = now + THINK
				local ok2, err2 = pcall(think, bot, now)
				if not ok2 then warn("[BotService] think:", err2) end
				-- what it is doing, for tests and the admin (changes only)
				local nav = bot.nav
				local goal = nav.goal
				local info = string.format("%s | goal %s | wp %d/%d | fail %d%s", bot.mode,
					if goal then string.format("%.0f", flat(goal - bot.f.root.Position).Magnitude) else "-",
					nav.index, #nav.waypoints, nav.failures, if nav.queued then " queued" else "")
				if bot.f.model:GetAttribute("BotMode") ~= info then bot.f.model:SetAttribute("BotMode", info) end
			end
		end
	end)
end

return BotService
