--!strict
-- Config: every tunable number in one place.
-- Balance pass 2026-11-19 (worked out, not yet play-tested with real players): melee light combos all deal about
-- 32 damage per second (spear 28, for its reach), so a fighter falls in about 3 s of clean hits; ranged trades
-- damage for distance (bow and knives about 22/s, crossbow about 21/s). The GDD's targets are kept where it
-- gives them (zone stages at 2, 4, 6, 8 minutes, hard cap at 10). Rewards: about 30 coins and 140 XP per match
-- in a full 24-player server (Bow at level 10 after about 19 matches).
local RunService = game:GetService("RunService")
local STUDIO = RunService:IsStudio()

local Config = {}

-- The owner's accounts: only these get the admin commands (AdminService checks the id on every action).
-- Replace 0 with your Roblox user id; add more ids for other admins. Anyone in Studio is an admin too (testing).
Config.Admins = { 0 }

-- Match
Config.MaxPlayers = 24
-- One ready player is enough: bots fill the match (owner 2026-11-21). Live servers fill to BotFill too.
Config.MinPlayers = 1 -- ready players needed before a match starts
Config.BotFill = 8 -- bots fill a match up to this many fighters (0 = no bots); 8 or more real players = no bots

-- SMART BOTS (owner spec 2026-11-21, project note "Smart bots"). They gear up in the middle or the woods, roam the
-- woods, pick fights they can win, run and heal when low, loot crates / the armory / supply drops, shoot with real
-- arcs, block and dodge, crouch-sneak, team up for a while and cheer. Each bot gets a skill and a personality.
Config.BotCalm = 12 -- seconds at the start of a match when bots gear up and only fight back
Config.BotSettle = 45 -- seconds after BotCalm when bots only fight someone they run into (they spread into the woods)
Config.BotDamageScale = 0.7 -- a bot's share of a player's damage when it has no skill (its skill sets its own)
-- reaction: seconds before a bot answers an attack (it also raises its guard ahead of time, block * 0.35 a think); spread: aim error (degrees); lead: how far ahead of a runner it
-- aims (0..1); block / dodge: chance to answer an attack that way; pause: wait after a combo string; chain: chance
-- to keep a combo going; heavy: chance of a heavy swing; damage: share of a player's damage; sight: studs it
-- notices someone; sneakSight: studs it notices a crouching enemy; judge: how well it picks fights it can win;
-- range: the distance it likes to shoot from
export type BotSkill = { reaction: number, spread: number, lead: number, block: number, dodge: number, pause: NumberRange,
	chain: number, heavy: number, damage: number, sight: number, sneakSight: number, judge: number, strafe: boolean, range: NumberRange }
Config.BotSkills = {
	Easy = { reaction = 0.45, spread = 7, lead = 0, block = 0.15, dodge = 0.05, pause = NumberRange.new(0.7, 1.4), chain = 0.45,
		heavy = 0.1, damage = 0.6, sight = 40, sneakSight = 14, judge = 0.35, strafe = false, range = NumberRange.new(22, 40) },
	Decent = { reaction = 0.25, spread = 4, lead = 0.55, block = 0.32, dodge = 0.15, pause = NumberRange.new(0.35, 0.8), chain = 0.7,
		heavy = 0.15, damage = 0.8, sight = 55, sneakSight = 20, judge = 0.7, strafe = true, range = NumberRange.new(28, 50) },
	Good = { reaction = 0.12, spread = 2, lead = 0.9, block = 0.5, dodge = 0.3, pause = NumberRange.new(0.15, 0.45), chain = 0.85,
		heavy = 0.2, damage = 0.95, sight = 70, sneakSight = 26, judge = 0.9, strafe = true, range = NumberRange.new(35, 60) },
} :: { [string]: BotSkill }
Config.BotSkillMix = { Easy = 0.4, Decent = 0.4, Good = 0.2 } :: { [string]: number }
-- when every real player in the match is level BotNewLevel or lower, the mix leans easy so a new player can win
Config.BotSkillMixNew = { Easy = 0.65, Decent = 0.3, Good = 0.05 } :: { [string]: number }
Config.BotNewLevel = 5
-- flee: health share that sends it running (a Brave bot keeps fighting an enemy who is lower than itself);
-- heal: health share under which it heals when nobody is close; middle: chance it visits the middle first;
-- sneak: crouches near enemies in the woods; loot: studs it walks for loot. Reckless bots panic too late.
export type BotPersonality = { weight: number, flee: number, heal: number, middle: number, sneak: boolean, loot: number }
Config.BotPersonalities = {
	Careful = { weight = 0.4, flee = 0.45, heal = 0.75, middle = 0.4, sneak = true, loot = 70 },
	Brave = { weight = 0.4, flee = 0.22, heal = 0.6, middle = 0.75, sneak = false, loot = 60 },
	Reckless = { weight = 0.2, flee = 0.08, heal = 0.4, middle = 0.9, sneak = false, loot = 45 },
} :: { [string]: BotPersonality }
Config.BotWoods = NumberRange.new(285, 440) -- studs from the middle where the woods are (Map V1)
Config.BotTeamUp = 0.35 -- chance two bots that fight the same strong player gang up on them for a while
Config.BotTeamUpTime = NumberRange.new(18, 35)
Config.BotCheer = 0.6 -- chance a bot cheers after a knockout when nobody is close
Config.BotWave = 0.25 -- chance a bot waves on the spawn pad during the countdown
Config.BotRangedShare = 0.45 -- when a bot's first pick is a ranged weapon, the chance it keeps it (about 3 in 10 bots start ranged)
Config.BotSkinWeights = { Common = 50, Uncommon = 25, Rare = 14, Epic = 7, Legendary = 3, Mythic = 1 } :: { [string]: number }
-- how much a bot wants a weapon (it swaps a found weapon for a better one)
Config.BotWeaponValue = { Dagger = 1, Thrown = 2, Sword = 3, Katana = 3, Rapier = 3, Axe = 3, Spear = 3, Mace = 3, Staff = 3,
	ThrowingAxes = 3, Javelin = 3, HandCrossbow = 3, Cleaver = 4, Greatsword = 4, Scythe = 4, Halberd = 4, Pike = 4, Hammer = 4,
	Bow = 4, Crossbow = 4, Repeater = 5, Longbow = 5, HeavyCrossbow = 6 } :: { [string]: number }
-- made-up looks when nobody in the match has friends to borrow: free Roblox catalog items (found 2026-11-21)
Config.BotHair = { 451221329, 1103003368, 2956239660, 451220849, 63690008, 3814474927, 3814476174, 7193442167, 376524487,
	9244021842, 6993754725, 9244111257, 9244095135, 376526888 }
Config.BotShirts = { 607785314, 398633584, 3670737444, 398635081, 398634295, 144076358, 382538059, 4047884939, 4047884046, 4047886060 }
Config.BotPants = { 398633812, 398634487, 398635338, 144076760, 382537950, 382538503, 382537569, 382537806 }
Config.BotSkinTones = { Color3.fromRGB(255, 220, 177), Color3.fromRGB(234, 192, 145), Color3.fromRGB(204, 142, 105),
	Color3.fromRGB(160, 105, 70), Color3.fromRGB(105, 64, 40), Color3.fromRGB(255, 204, 153) }
Config.BotNames = { "PixelKnight22", "MossyBlade", "SirLagsAlot", "QuietArrow7", "TurboSquire", "CrispyKnight", "LunaLance",
	"OakenShieldz", "NoodleKnight", "FrostByte_99", "EmberFox", "BraveBean", "StormyPike", "LuckyLlama31", "ToastyAxe",
	"MapleMaul", "SneakyPeasant", "RubyRanger", "DuskyDuke", "CloverCrusher", "JellyJoust", "PebbleBrawler", "WobbleWarrior" }
Config.Intermission = if STUDIO then 8 else 20 -- seconds in the lobby before the teleport
Config.Countdown = 5
Config.ResultsTime = 8
Config.RespawnTime = 3
Config.KnockoutTime = 1.0 -- seconds between a knockout and the star burst

-- Zones (seconds since the match started)
Config.ZoneStages = { 120, 240, 360, 480 } -- one quadrant closes at each stage
Config.ZoneWarning = 20 -- warning before a quadrant closes
Config.HardCap = 600 -- the plaza shrinks to FinalRadius
Config.SuddenDeath = 660 -- damage everywhere, ramping up
Config.FinalRadius = 22
Config.ZoneDamage = 6 -- per second inside a closed zone
Config.SuddenDeathRamp = 2 -- extra damage per second, added every second of sudden death

-- Fighter
Config.Health = 100
Config.WalkSpeed = 16
Config.SprintSpeed = 24
Config.CrouchSpeed = 8
Config.BlockSpeed = 9
Config.JumpHeight = 7.2
Config.BlockReduction = 0.8 -- part of the damage a shield stops
Config.BlockArc = 0.25 -- how far in front the shield covers (dot product, 1 = straight ahead)

-- Loadout: two weapons that cost at most MaxLoadoutPoints together. Ranged weapons unlock with levels (the numbers
-- on the Loadout cards); everything else is open from the start. Bots only use the melee list.
-- Sword types (2026-11-19, Shared/Swords): Sword, Katana, Rapier, Cleaver, Greatsword, Scythe. Greatsword and Scythe
-- take both hands: primary only, the shield is put away while one is held, and they block with the blade
-- (GuardReduction instead of the shield's BlockReduction).
-- MLS Library pass (2026-11-19): Halberd, Pike, Hammer, Staff (two hands, block with the shaft), Longbow,
-- Hand Crossbow (one hand: keeps the shield), Repeater, Throwing Axes, Javelin, and two more shields (Buckler,
-- Tower Shield, see Config.Shields). The Heavy Crossbow is not in the Loadout: supply drops only.
Config.Primaries = { "Sword", "Katana", "Rapier", "Cleaver", "Greatsword", "Scythe", "Axe", "Spear", "Mace", "Dagger",
	"Halberd", "Pike", "Hammer", "Staff", "Bow", "Longbow", "Crossbow", "HandCrossbow", "Repeater", "Thrown", "ThrowingAxes", "Javelin" }
Config.Secondaries = { "Shield", "Buckler", "TowerShield", "Dagger", "Sword", "Katana", "Rapier", "Cleaver", "Axe", "Spear", "Mace",
	"HandCrossbow", "Thrown", "ThrowingAxes", "Javelin" }
Config.BotPrimaries = { "Sword", "Katana", "Rapier", "Cleaver", "Greatsword", "Scythe", "Axe", "Spear", "Mace", "Dagger", "Halberd", "Pike", "Hammer", "Staff" }
Config.TwoHandedMelee = { Greatsword = true, Scythe = true, Halberd = true, Pike = true, Hammer = true, Staff = true } :: { [string]: boolean }
Config.GuardReduction = 0.6 -- part of the damage a two-handed blade (or shaft) block stops (a shield stops more)
Config.DefaultPrimary = "Sword"
Config.DefaultSecondary = "Shield"
Config.WeaponPoints = { Sword = 1, Katana = 1, Rapier = 1, Cleaver = 2, Greatsword = 2, Scythe = 2, Axe = 1, Spear = 2, Mace = 2, Dagger = 1,
	Halberd = 2, Pike = 2, Hammer = 2, Staff = 1,
	Shield = 1, Buckler = 1, TowerShield = 2,
	Bow = 2, Longbow = 3, Crossbow = 3, HandCrossbow = 2, Repeater = 3, Thrown = 1, ThrowingAxes = 1, Javelin = 2 } :: { [string]: number }
Config.MaxLoadoutPoints = 4
Config.WeaponUnlock = { Katana = 2, Buckler = 3, Staff = 3, Rapier = 4, Thrown = 5, Cleaver = 6, HandCrossbow = 7, Greatsword = 8, ThrowingAxes = 9,
	Bow = 10, TowerShield = 11, Scythe = 12, Javelin = 13, Halberd = 14, Crossbow = 15, Hammer = 16, Longbow = 18, Pike = 19, Repeater = 22 } :: { [string]: number } -- level needed

-- Shields (the secondary slot): block = part of the damage stopped, arc = how far in front it covers (dot product:
-- 0.25 = the normal shield, lower = wider), speed = walk speed while blocking, bash = shield bash damage.
--   Buckler: quick (walks fast while blocking, harder bash) but stops less and covers less.
--   Tower Shield: stops almost everything from a wide front, but you walk slowly behind it.
export type ShieldStats = { block: number, arc: number, speed: number, bash: number }
Config.Shields = {
	Shield = { block = 0.8, arc = 0.25, speed = 9, bash = 8 },
	Buckler = { block = 0.6, arc = 0.45, speed = 12, bash = 11 },
	TowerShield = { block = 0.95, arc = -0.05, speed = 6, bash = 8 },
} :: { [string]: ShieldStats }

-- Levels: level n needs 100 + 50 * (n - 1) XP to reach n + 1. Returns level, XP into it, XP the level needs.
function Config.LevelFor(xp: number): (number, number, number)
	local level, need = 1, 100
	while xp >= need do
		xp -= need
		level += 1
		need = 100 + 50 * (level - 1)
	end
	return level, xp, need
end

-- Can a player of this XP take this loadout? Returns false and a short reason when not.
function Config.LoadoutAllowed(primary: string, secondary: string, xp: number): (boolean, string?)
	if not table.find(Config.Primaries, primary) or not table.find(Config.Secondaries, secondary) then return false, "slot" end
	if primary == secondary then return false, "same" end
	local level = Config.LevelFor(xp)
	for _, w in { primary, secondary } do
		if level < (Config.WeaponUnlock[w] or 1) then return false, "locked" end
	end
	if (Config.WeaponPoints[primary] or 1) + (Config.WeaponPoints[secondary] or 1) > Config.MaxLoadoutPoints then
		return false, "points"
	end
	return true, nil
end

-- Attacks. `hits` are the animation's Hit marker times, `lock` is how long before the next attack.
export type Attack = { lock: number, damage: number, hits: { number }, heavy: boolean? }
export type Weapon = { range: number, width: number, attacks: { [string]: Attack } }

local function atk(lock: number, damage: number, hits: { number }, heavy: boolean?): Attack
	return { lock = lock, damage = damage, hits = hits, heavy = heavy }
end

Config.Weapons = {
	Sword = { range = 7, width = 6, attacks = {
		Light1 = atk(0.44, 14, { 0.16 }), Light2 = atk(0.44, 14, { 0.16 }), Light3 = atk(0.50, 16, { 0.18 }),
		Finisher = atk(0.78, 12, { 0.26, 0.46 }, true), Heavy = atk(0.95, 30, { 0.43 }, true),
	} },
	Axe = { range = 7, width = 6, attacks = {
		Light1 = atk(0.52, 17, { 0.21 }), Light2 = atk(0.52, 17, { 0.21 }), Light3 = atk(0.56, 18, { 0.23 }),
		Finisher = atk(0.98, 32, { 0.54 }, true), Heavy = atk(1.0, 34, { 0.45 }, true),
	} },
	Spear = { range = 10, width = 4.5, attacks = {
		Light1 = atk(0.46, 13, { 0.17 }), Light2 = atk(0.50, 14, { 0.20 }), Light3 = atk(0.48, 13, { 0.18 }),
		Finisher = atk(0.85, 12, { 0.29, 0.50 }, true), Heavy = atk(0.95, 28, { 0.43 }, true),
	} },
	Mace = { range = 7.5, width = 6, attacks = {
		Light1 = atk(0.62, 20, { 0.26 }), Light2 = atk(0.62, 20, { 0.26 }), Light3 = atk(0.62, 20, { 0.26 }),
		Finisher = atk(1.08, 18, { 0.30, 0.61 }, true), Heavy = atk(1.1, 38, { 0.52 }, true),
	} },
	Dagger = { range = 5.5, width = 5, attacks = {
		Light1 = atk(0.28, 9, { 0.10 }), Light2 = atk(0.28, 9, { 0.10 }), Light3 = atk(0.32, 10, { 0.12 }),
		Finisher = atk(0.60, 7, { 0.09, 0.19, 0.31 }, true), Heavy = atk(0.70, 20, { 0.31 }, true),
	} },
	Shield = { range = 5, width = 6, attacks = { Bash = atk(0.6, 8, { 0.18 }, true) } },
	-- SWORD TYPES (hit times = the animations' Hit markers, source-tools/SwordAnims). Light combos land about
	-- 30-35 damage/s like the other melee weapons; each type trades speed, reach and size of the hit area.
	Katana = { range = 7.5, width = 6, attacks = { -- fast, four cuts then a whirl
		Light1 = atk(0.36, 12, { 0.12 }), Light2 = atk(0.36, 12, { 0.12 }), Light3 = atk(0.38, 12, { 0.13 }), Light4 = atk(0.38, 13, { 0.13 }),
		Finisher = atk(0.85, 10, { 0.22, 0.38, 0.48 }, true), Heavy = atk(0.85, 30, { 0.36 }, true),
	} },
	Rapier = { range = 9, width = 3.5, attacks = { -- fastest, narrow and long
		Light1 = atk(0.30, 9, { 0.10 }), Light2 = atk(0.30, 9, { 0.10 }), Light3 = atk(0.34, 10, { 0.11 }), Light4 = atk(0.34, 10, { 0.11 }),
		Finisher = atk(0.90, 8, { 0.09, 0.18, 0.27, 0.45 }, true), Heavy = atk(0.88, 28, { 0.37 }, true),
	} },
	Cleaver = { range = 7, width = 6.5, attacks = { -- slow chops that hit hard
		Light1 = atk(0.56, 19, { 0.22 }), Light2 = atk(0.56, 19, { 0.22 }), Light3 = atk(0.60, 20, { 0.24 }),
		Finisher = atk(0.98, 34, { 0.50 }, true), Heavy = atk(1.05, 40, { 0.54 }, true),
	} },
	Greatsword = { range = 9.5, width = 9, attacks = { -- two hands: huge, slow, wide
		Light1 = atk(0.75, 26, { 0.31 }), Light2 = atk(0.75, 26, { 0.31 }), Light3 = atk(0.85, 30, { 0.39 }),
		Finisher = atk(1.35, 22, { 0.42, 0.78 }, true), Heavy = atk(1.0, 42, { 0.42 }, true),
	} },
	Scythe = { range = 10.5, width = 10, attacks = { -- two hands: the longest reach, wide reaps
		Light1 = atk(0.64, 19, { 0.27 }), Light2 = atk(0.64, 19, { 0.27 }), Light3 = atk(0.66, 20, { 0.29 }),
		Finisher = atk(1.10, 18, { 0.34, 0.62 }, true), Heavy = atk(1.05, 38, { 0.52 }, true),
	} },
	-- MLS LIBRARY PASS (hit times = the Hit markers in source-tools/LibraryAnims). Light combos stay near 30-34 damage/s;
	-- each trades reach, width and speed.
	Halberd = { range = 11, width = 7, attacks = { -- two hands: chop, hook back, thrust; long reach
		Light1 = atk(0.66, 21, { 0.28 }), Light2 = atk(0.66, 21, { 0.28 }), Light3 = atk(0.70, 22, { 0.26 }),
		Finisher = atk(1.15, 18, { 0.36, 0.70 }, true), Heavy = atk(1.05, 40, { 0.48 }, true),
	} },
	Pike = { range = 13, width = 3.6, attacks = { -- two hands: the longest, narrow pokes (keep them away)
		Light1 = atk(0.56, 16, { 0.22 }), Light2 = atk(0.56, 16, { 0.22 }), Light3 = atk(0.60, 17, { 0.25 }),
		Finisher = atk(1.00, 12, { 0.24, 0.42, 0.62 }, true), Heavy = atk(1.00, 36, { 0.46 }, true),
	} },
	Hammer = { range = 8.5, width = 8.5, attacks = { -- two hands: slow, huge, the biggest single hits
		Light1 = atk(0.88, 30, { 0.38 }), Light2 = atk(0.88, 30, { 0.38 }), Light3 = atk(0.95, 32, { 0.44 }),
		Finisher = atk(1.40, 46, { 0.74 }, true), Heavy = atk(1.25, 50, { 0.62 }, true),
	} },
	Staff = { range = 8.5, width = 8, attacks = { -- two hands: four fast spinning hits with both ends
		Light1 = atk(0.40, 12, { 0.15 }), Light2 = atk(0.40, 12, { 0.15 }), Light3 = atk(0.42, 12, { 0.16 }), Light4 = atk(0.42, 13, { 0.16 }),
		Finisher = atk(0.95, 9, { 0.22, 0.42, 0.62 }, true), Heavy = atk(0.90, 26, { 0.40 }, true),
	} },
} :: { [string]: Weapon }

-- COMBO PACE (2026-11-21, owner: "for all the weapon combos ... it isn't instant, the time between the turning and
-- overall combo needs to be realistic, not too fast or too slow"). Measured: every swing could start 0.07-0.12 s
-- before the last one's animation ended (the recovery was always cut off), and daggers / rapiers / katanas chained
-- 3+ swings a second. Now:
--   Tempo: the fast weapons' moves play a little slower (animation speed), so a light combo lands about every
--     0.45 s (dagger, rapier) to 0.6 s (sword, spear), and the slow two-handers stay as they were.
--   Recover: each move's own recovery plays out before the next can start.
-- Hit times and lock times below are turned into real seconds here (so the server, the client and the bots all use
-- the same numbers), and damage grows by the same factor, so damage per second stays where the balance pass put it.
Config.Tempo = {
	Dagger = 0.75, Rapier = 0.75, Katana = 0.8, Staff = 0.85, Sword = 0.85, Spear = 0.9, Axe = 0.92, Cleaver = 0.95, Pike = 0.95,
} :: { [string]: number }
Config.Recover = 0.07
function Config.TempoOf(weaponType: string): number
	return Config.Tempo[weaponType] or 1
end
for weaponName, w in Config.Weapons do
	local tempo = Config.TempoOf(weaponName)
	for _, a in w.attacks do
		local before = a.lock
		a.lock = a.lock / tempo + Config.Recover
		for i, t in a.hits do a.hits[i] = t / tempo end
		a.damage = math.floor(a.damage * a.lock / before + 0.5)
	end
end

-- One rule for walk speed, used by the server (truth) and the client (instant feel).
-- `blockSpeed`: the shield's walk speed while blocking (Config.Shields), the normal block speed when not given.
function Config.SpeedFor(sprinting: boolean, crouching: boolean, blocking: boolean, blockSpeed: number?): number
	if blocking then return blockSpeed or Config.BlockSpeed end
	if crouching then return Config.CrouchSpeed end
	if sprinting then return Config.SprintSpeed end
	return Config.WalkSpeed
end

-- Loot (in the match only, from the crates around the horn; nothing carries over to the next match)
Config.LootWeapons = { "Sword", "Katana", "Rapier", "Cleaver", "Axe", "Spear", "Mace", "Dagger", "Halberd", "Pike", "Hammer", "Staff",
	"Bow", "Longbow", "Crossbow", "HandCrossbow", "Repeater", "Thrown", "ThrowingAxes", "Javelin" }
-- names players see when a weapon type's name is not the word on screen
Config.WeaponNames = { Thrown = "Knives", HandCrossbow = "Hand Crossbow", HeavyCrossbow = "Heavy Crossbow", ThrowingAxes = "Throwing Axes",
	TowerShield = "Tower Shield" } :: { [string]: string }

-- Ranged weapons (found in crates for now; the loadout cards unlock with levels later). The server flies every
-- projectile: speed and gravity in studs/s and studs/s², range in studs, reload in seconds between shots.
-- Bow: hold to draw for drawTime; damage and speed grow from minDamage to damage with the draw.
-- clip / clipReload: shots before a long reload (the Repeater). projectile: the model that flies (WeaponKit.Projectiles).
-- style: how the client shoots it: "draw" (hold and let go), "bolt" (click, reload), "clip" (click each bolt), "throw".
export type Ranged = { speed: number, gravity: number, damage: number, minDamage: number?, drawTime: number?, reload: number, range: number,
	twoHanded: boolean, clip: number?, clipReload: number?, projectile: string, style: string }
Config.Ranged = {
	Bow = { speed = 170, gravity = 40, damage = 26, minDamage = 8, drawTime = 0.8, reload = 0.35, range = 260, twoHanded = true, projectile = "Arrow", style = "draw" },
	-- MLS Library pass: a slower draw that hits harder and flies further; a full draw shoots a fire arrow (looks only)
	Longbow = { speed = 210, gravity = 30, damage = 36, minDamage = 10, drawTime = 1.25, reload = 0.5, range = 340, twoHanded = true, projectile = "Arrow", style = "draw" },
	Crossbow = { speed = 230, gravity = 15, damage = 30, reload = 1.4, range = 300, twoHanded = true, projectile = "Arrow", style = "bolt" }, -- was 22: too weak for 3 points and level 15
	HandCrossbow = { speed = 190, gravity = 20, damage = 15, reload = 0.9, range = 200, twoHanded = false, projectile = "Arrow", style = "bolt" },
	Repeater = { speed = 200, gravity = 18, damage = 11, reload = 0.24, range = 220, twoHanded = true, clip = 5, clipReload = 2.0, projectile = "Arrow", style = "clip" },
	HeavyCrossbow = { speed = 260, gravity = 10, damage = 55, reload = 2.6, range = 340, twoHanded = true, projectile = "FireArrow", style = "bolt" },
	Thrown = { speed = 110, gravity = 55, damage = 12, reload = 0.55, range = 140, twoHanded = false, projectile = "Knife", style = "throw" },
	ThrowingAxes = { speed = 95, gravity = 60, damage = 22, reload = 0.95, range = 120, twoHanded = false, projectile = "ThrowingAxe", style = "throw" },
	Javelin = { speed = 135, gravity = 38, damage = 34, reload = 1.5, range = 200, twoHanded = false, projectile = "Javelin", style = "throw" },
} :: { [string]: Ranged }
-- one roll per crate; a backpack is Backpack I three times in four, else Backpack II
Config.LootChances = { Weapon = 0.42, Potion = 0.27, Bandage = 0.23, Backpack = 0.08 }
Config.PotionHeal = 40
Config.BandageHeal = 25
-- The bag (GDD): a few slots to start; backpacks found in the match add slots (Backpack I +1 of each, Backpack II +3
-- of each, the most). A better backpack replaces a worse one; nothing carries over to the next match.
Config.MaxPotions = 2
Config.MaxBandages = 3
Config.PackSlots = { 1, 3 } -- extra slots of each kind for Backpack I and Backpack II
Config.UseItemLock = 0.9 -- seconds busy while drinking or wrapping

-- Supply drops: a big crate falls on the SupplyDrop pad by the horn every SupplyDropEvery seconds of a match
-- (the middle of the map when that corner is closed), none after the final zone. It drifts down for
-- SupplyDropFall seconds, opens with a SupplyDropHold-second hold and drops one strong weapon, a potion and a bandage.
Config.SupplyDropEvery = 90
Config.SupplyDropFall = 8
Config.SupplyDropHeight = 120
Config.SupplyDropHold = 1.2
Config.SupplyDropScale = 1.6
Config.SupplyWeapons = { "HeavyCrossbow", "HeavyCrossbow", "Longbow", "Repeater", "Hammer", "Halberd", "Greatsword", "Scythe" }

-- Movement anti-cheat (MovementService): every MoveCheckEvery seconds each player's sideways speed is checked against
-- SprintSpeed x MoveTolerance. MoveStrikes fast checks in a row = moved back to the last good spot. MoveKickAfter
-- corrections within a minute = kicked (and logged). Legit teleports (pads, lobby, respawn) get a short grace.
Config.MoveCheckEvery = 0.5
Config.MoveTolerance = 1.6
Config.MoveStrikes = 3
Config.MoveKickAfter = 10
Config.MoveGrace = 3
Config.MoveHardSpeed = 80 -- studs/s sideways (over 3x sprint): a teleport or speed hack, put back at once

-- Lobby: how often the Most Wins / Highest Level boards re-read the top 10 (seconds; OrderedDataStore budget).
Config.BoardRefresh = 120

-- Match rewards: everyone gets something, better places get more.
function Config.RewardFor(place: number, total: number, survived: number, won: boolean): (number, number)
	local beaten = math.max(0, total - place)
	local xp = 20 + 8 * beaten + math.floor(survived / 15) + (if won then 60 else 0)
	local coins = 5 + 2 * beaten + (if won then 30 else 0)
	return xp, coins
end

return Config
