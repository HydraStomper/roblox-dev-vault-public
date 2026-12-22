--!strict
-- Config: every tuning number in the game, taken from the GDD (Shear the Sheep, 2026-11-04). Logic never holds a number.
local Config = {}

Config.Places = { Lobby = 102439050357515, Run = 109840122322442 }
Config.GroupId = 1009901356
Config.PartyMax = 4
Config.PartyWait = 20 -- a made party waits this long for friends
Config.PartyFull = 3  -- every spot filled, so a party of one starts 3 seconds after Start
Config.SaveVersion = 1
Config.RunSaveVersion = 3 -- 3: runs have their own id, a player can keep several
Config.PastRunsMax = 5 -- unfinished runs a player keeps
Config.AutosaveEvery = 60
Config.PlayerScale = 1.3 -- owner, Update 2: the player felt too small next to the farm
Config.Admins = { [0] = true } -- replace 0 with your Roblox user id. Who gets the admin panel, by user id. The server checks this on every press.
Config.AdminWalk = 60
Config.ReplayMinutes = 10 -- how much of each player's movement the server keeps for the admin replay

-- ---- sheep. Order is the type index used everywhere.
Config.Sheep = {
	{ id = "Lamb", name = "Lamb", scale = 0.6, tufts = 6, hp = 1, speed = 5.0 },
	{ id = "Woolly", name = "Woolly", scale = 1.0, tufts = 12, hp = 2, speed = 4.8 },
	{ id = "Puffball", name = "Puffball", scale = 1.3, tufts = 20, hp = 3, speed = 4.5 },
	{ id = "CottonRam", name = "Cotton Ram", scale = 1.6, tufts = 30, hp = 5, speed = 4.2 },
	{ id = "BigFluff", name = "Big Fluff", scale = 2.0, tufts = 45, hp = 8, speed = 4.0 },
	{ id = "CloudSheep", name = "Cloud Sheep", scale = 2.5, tufts = 60, hp = 12, speed = 3.8 },
	{ id = "HugeWoolly", name = "Huge Woolly", scale = 3.2, tufts = 80, hp = 18, speed = 3.5 },
	{ id = "YetiSheep", name = "Yeti Sheep", scale = 4.0, tufts = 100, hp = 25, speed = 3.3 },
	{ id = "GoldenGiant", name = "Golden Giant", scale = 5.0, tufts = 120, hp = 35, speed = 3.0 },
	{ id = "MegaRam", name = "Mega Ram", scale = 12.0, tufts = 600, hp = 40, speed = 2.0 },
}
Config.SheepByName = {} :: { [string]: number }
for i, s in Config.Sheep do Config.SheepByName[s.id] = i end
Config.MegaId = 801

-- Owner, 2026-11-05: spread the sheep out. Each sheep keeps to its own spot of the pasture, so they never clump.
Config.Wander = {
	grazeMin = 4, grazeMax = 10, walkMin = 4, walkMax = 12, homeRange = 14,
	stopRange = 8, tick = 0.25,
}

-- ---- fields (Pasture in code, Field on screen). mix = type index and head count. gate = coins to open the next field (tools/economy_sim.py).
Config.Pastures = {
	{ id = 1, name = "Meadow Field", folder = "Pasture1_Meadow", wool = "White Wool", coins = 1, mix = { { 1, 15 }, { 2, 15 } }, gems = 5, gate = 60 },
	{ id = 2, name = "Clover Field", folder = "Pasture2_CloverHill", wool = "Soft Wool", coins = 2, mix = { { 2, 8 }, { 3, 22 } }, gems = 10, gate = 250 },
	{ id = 3, name = "River Field", folder = "Pasture3_Riverside", wool = "Curly Wool", coins = 3, mix = { { 3, 9 }, { 4, 26 } }, gems = 15, gate = 800 },
	{ id = 4, name = "Pine Field", folder = "Pasture4_PineRidge", wool = "Thick Wool", coins = 5, mix = { { 4, 9 }, { 5, 26 } }, gems = 20, gate = 2500 },
	{ id = 5, name = "Blossom Field", folder = "Pasture5_BlossomValley", wool = "Cloud Wool", coins = 8, mix = { { 5, 10 }, { 6, 30 } }, gems = 25, gate = 7000 },
	{ id = 6, name = "Autumn Field", folder = "Pasture6_AutumnFields", wool = "Cozy Wool", coins = 12, mix = { { 6, 10 }, { 7, 30 } }, gems = 30, gate = 18000 },
	{ id = 7, name = "Snowy Field", folder = "Pasture7_SnowyPeaks", wool = "Frost Wool", coins = 18, mix = { { 7, 11 }, { 8, 34 } }, gems = 40, gate = 45000 },
	{ id = 8, name = "Golden Field", folder = "Pasture8_GoldenSummit", wool = "Gold Wool", coins = 25, mix = { { 8, 11 }, { 9, 34 } }, gems = 0, gate = 0 },
}
-- Fields open with coins now, so an empty field must never leave a kid stuck without money for the gate: its sheep grow their wool back.
Config.RegrowWait = 8
Config.TotalSheep = 0
for _, def in Config.Pastures do
	local n = 0
	for _, m in def.mix do n += m[2] end
	(def :: any).count = n
	Config.TotalSheep += n
end

-- ---- shearing
Config.Shear = {
	range = 10, rangeTolerance = 4, megaReach = 24, rateTolerance = 1.3, burst = 8,
	aimRadius = 2.2, comboWindow = 1.5, comboMax = 5, baaEvery = 8,
}

-- Each tool can only be bought after the one before it (the Barn wall). Faster early snips: owner, Update 2, "faster start".
Config.Tools = {
	{ id = "RustyScissors", name = "Rusty Scissors", power = 1, snips = 5, radius = 0, cost = 0, continuous = false },
	{ id = "SteelShears", name = "Steel Shears", power = 2, snips = 6, radius = 0, cost = 10, continuous = false },
	{ id = "BigShears", name = "Big Shears", power = 4, snips = 6, radius = 1, cost = 150, continuous = false },
	{ id = "ElectricClipper", name = "Electric Clipper", power = 8, snips = 9, radius = 0, cost = 1500, continuous = true },
	{ id = "TurboClipper", name = "Turbo Clipper", power = 20, snips = 10, radius = 2, cost = 15000, continuous = true },
	{ id = "GoldenClipper", name = "Golden Clipper", power = 50, snips = 12, radius = 3, cost = 70000, continuous = true },
}
Config.ToolIndex = {} :: { [string]: number }
for i, t in Config.Tools do Config.ToolIndex[t.id] = i end

Config.Helpers = {
	FluffBomb = { id = "FluffBomb", name = "Fluff Bomb", cost = 3000, pop = 0.30, blast = 24, cooldown = 12, throwRange = 70 },
}

Config.Carriers = {
	{ id = "Hands", name = "Hands", capacity = 20, cost = 0 },
	{ id = "SmallBasket", name = "Small Basket", capacity = 40, cost = 20 },
	{ id = "BigBasket", name = "Big Basket", capacity = 100, cost = 200 },
	{ id = "WoolSack", name = "Wool Sack", capacity = 200, cost = 1200 },
	{ id = "GiantSack", name = "Giant Sack", capacity = 400, cost = 6000 },
	{ id = "MegaBalePack", name = "Mega Bale Pack", capacity = 800, cost = 25000 },
}
Config.CarrierIndex = {} :: { [string]: number }
for i, c in Config.Carriers do Config.CarrierIndex[c.id] = i end

-- cost = base x 2.1^(level - 1), rounded to friendly numbers. Reach is how far you can shear from. text and icon are for the Barn card.
Config.UpgradeGrowth = 2.1
Config.Upgrades = {
	{ id = "Sharpness", name = "Sharpness", levels = 8, base = 40, each = 0.25, icon = "Strength", text = "Cut 25% harder each level" },
	{ id = "SnipSpeed", name = "Snip Speed", levels = 6, base = 100, each = 0.10, icon = "Bolt", text = "Snip 10% faster each level" },
	{ id = "CutRadius", name = "Cut Radius", levels = 5, base = 500, each = 0.5, icon = "Move", text = "Cut a wider patch each level" },
	{ id = "Reach", name = "Reach", levels = 3, base = 200, extra = { 0, 3, 6, 10 }, icon = "Magnet", text = "Shear from further away" },
	{ id = "WalkSpeed", name = "Walk Speed", levels = 6, base = 30, each = 0.08, icon = "Wind", text = "Walk 8% faster each level" },
	{ id = "BombBlast", name = "Bomb Blast", levels = 4, base = 2000, each = 0.10, icon = "Bomb", text = "Bigger Fluff Bomb each level" },
}
Config.BaseWalk = 24 -- owner, Update 2: raised for a snappy start
function Config.Friendly(n: number): number
	local step = if n < 100 then 5 elseif n < 1000 then 10 elseif n < 10000 then 50 else 500
	return math.floor(n / step + 0.5) * step
end
function Config.UpgradeCost(u: any, level: number): number
	return Config.Friendly(u.base * Config.UpgradeGrowth ^ (level - 1))
end

-- ---- wagons. Owner, Update 3: only the Tractor model stays. The Robux one is the same tractor in other colours, faster and roomier. skin tints its paint map.
Config.Wagons = {
	{ id = "FarmTractor", name = "Tractor", model = "FarmTractor", speed = 36, capacity = 700, price = 2500, cur = "coin", seats = 3 },
	{ id = "CloudTractor", name = "Cloud Tractor", model = "FarmTractor", speed = 54, capacity = 2000, price = 449, cur = "robux", seats = 3, skin = Color3.fromRGB(150, 205, 255) },
}
Config.WagonIndex = {} :: { [string]: number }
for i, w in Config.Wagons do Config.WagonIndex[w.id] = i end

-- ---- mutations. Index 1 is plain wool. colors: tufts take turns. fx: what floats off the sheep (Mutations module). The odds keep the old curve,
-- split across more steps, so about one sheep in three is mutated, as before. A wool costs nothing extra: only its value changes.
local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end
Config.Mutations = {
	{ id = "Normal", name = "Normal", mult = 1, gems = { 0, 0 }, chance = 0, first = 0, colors = { rgb(255, 248, 232) }, effect = "" },
	{ id = "Pink", name = "Pink", mult = 2, gems = { 1, 1 }, chance = 0.10, first = 10, colors = { rgb(255, 160, 200) }, effect = "Soft puffs", fx = { tex = "FxPuff", rate = 2, speed = 2, size = 1.2 } },
	{ id = "Chocolate", name = "Chocolate", mult = 2.5, gems = { 1, 2 }, chance = 0.06, first = 12, colors = { rgb(122, 76, 48) }, effect = "Yummy crumbs", fx = { tex = "FxSquare", rate = 3, speed = -3, size = 0.5, color = rgb(92, 54, 32) } },
	{ id = "Golden", name = "Golden", mult = 3, gems = { 2, 3 }, chance = 0.05, first = 15, colors = { rgb(255, 205, 70) }, effect = "Gold sparkles", fx = { tex = "FxStar", rate = 4, speed = 2, size = 1 } },
	{ id = "Bubblegum", name = "Bubblegum", mult = 3.5, gems = { 2, 3 }, chance = 0.03, first = 18, colors = { rgb(255, 96, 176), rgb(255, 150, 214) }, effect = "Pop bubbles", fx = { tex = "FxRing", rate = 3, speed = 4, size = 1.1 } },
	{ id = "Candy", name = "Candy", mult = 4, gems = { 3, 4 }, chance = 0.025, first = 20, colors = { rgb(255, 170, 215), rgb(150, 225, 255) }, effect = "Sweet sprinkles", fx = { tex = "FxSquare", rate = 4, speed = 3, size = 0.5 } },
	{ id = "Ocean", name = "Ocean", mult = 4.5, gems = { 4, 5 }, chance = 0.02, first = 22, colors = { rgb(40, 150, 225), rgb(24, 196, 214) }, effect = "Water drops", fx = { tex = "FxDot", rate = 8, speed = -5, size = 0.5 } },
	{ id = "Frost", name = "Frost", mult = 5, gems = { 6, 6 }, chance = 0.012, first = 25, colors = { rgb(165, 225, 255) }, effect = "Snowflakes", fx = { tex = "FxFlake", rate = 5, speed = -2, size = 1 } },
	{ id = "Lava", name = "Lava", mult = 6, gems = { 7, 8 }, chance = 0.008, first = 28, colors = { rgb(232, 62, 28), rgb(255, 170, 40) }, effect = "Hot embers", fx = { tex = "FxDot", rate = 10, speed = 6, size = 0.5, color = rgb(255, 140, 30) } },
	{ id = "Neon", name = "Neon", mult = 7, gems = { 8, 9 }, chance = 0.006, first = 30, colors = { rgb(60, 255, 130), rgb(210, 255, 60) }, effect = "Bright glow", fx = { tex = "FxStar", rate = 5, speed = 3, size = 1, light = true } },
	{ id = "Rainbow", name = "Rainbow", mult = 8, gems = { 10, 10 }, chance = 0.004, first = 35, colors = { rgb(255, 120, 120), rgb(255, 205, 90), rgb(120, 225, 140), rgb(120, 170, 255), rgb(205, 130, 255) }, effect = "Rainbow stars", fx = { tex = "FxStar", rate = 8, speed = 3, size = 1.1, rainbow = true } },
	{ id = "CottonCandy", name = "Cotton Candy", mult = 10, gems = { 14, 14 }, chance = 0.003, first = 40, colors = { rgb(255, 190, 232), rgb(172, 222, 255) }, effect = "Fluffy clouds", fx = { tex = "FxPuff", rate = 4, speed = 3, size = 1.8 } },
	{ id = "Galaxy", name = "Galaxy", mult = 15, gems = { 25, 25 }, chance = 0.001, first = 50, colors = { rgb(62, 50, 120), rgb(40, 34, 92) }, effect = "Tiny stars", fx = { tex = "FxStar", rate = 10, speed = 2, size = 0.7, color = rgb(200, 190, 255), light = true } },
}
-- ---- permanent progress
Config.Perks = {
	{ id = "SellValue", name = "Sell Value", first = 25, max = 10, each = 0.10 },
	{ id = "BiggerBasket", name = "Bigger Basket", first = 30, max = 10, each = 10 },
	{ id = "MutationLuck", name = "Mutation Luck", first = 40, max = 5, each = 0.10 },
	{ id = "GemFinder", name = "Gem Finder", first = 50, max = 5, each = 0.15 },
	{ id = "HeadStart", name = "Head Start", first = 60, max = 5, each = 250 },
}
-- The GDD gives only the first price. Owner's call: same 1.9 curve as coin upgrades.
function Config.PerkCost(p: any, level: number): number
	return Config.Friendly(p.first * 1.9 ^ level)
end

-- ---- classes. The roll is Make a Burger's: gems only, never Robux, a spin replaces your class, one storage slot keeps one safe,
-- and after PityAfter spins with nothing good the next is Rare or better. pal is the Kit colour of the rarity's pill.
Config.SpinCost = 100
Config.PityAfter = 10
Config.Rarities = {
	{ id = "Common", name = "COMMON", odds = 0.42, pal = "gray" },
	{ id = "Uncommon", name = "UNCOMMON", odds = 0.29, pal = "green" },
	{ id = "Rare", name = "RARE", odds = 0.18, pal = "cyan" },
	{ id = "Epic", name = "EPIC", odds = 0.10, pal = "magenta" },
	{ id = "Legendary", name = "LEGENDARY", odds = 0.01, pal = "orange" },
}
Config.Classes = {
	{ id = "Farmhand", name = "Farmhand", rarity = 1, power = 0.05, text = "Cut 5% harder" },
	{ id = "Shepherd", name = "Shepherd", rarity = 1, power = 0.10, carry = 10, text = "Cut 10% harder, carry 10 more" },
	{ id = "WoolTrader", name = "Wool Trader", rarity = 2, sell = 0.25, text = "Wool sells for 25% more" },
	{ id = "SpeedyShearer", name = "Speedy Shearer", rarity = 2, snip = 0.20, walk = 0.10, text = "Snip 20% faster, walk 10% faster" },
	{ id = "FluffHunter", name = "Fluff Hunter", rarity = 3, luck = 0.30, power = 0.15, text = "30% luckier wool, cut 15% harder" },
	{ id = "MasterShearer", name = "Master Shearer", rarity = 4, power = 0.50, carry = 20, sell = 0.15, text = "Cut 50% harder, carry 20 more, wool sells for 15% more" },
	{ id = "GoldenFleece", name = "Golden Fleece", rarity = 5, power = 1.00, walk = 0.25, sell = 0.40, luck = 0.30, carry = 40, trail = true, text = "Cut twice as hard, walk 25% faster, wool sells for 40% more, gold trail" },
}
Config.ClassIndex = {} :: { [string]: number }
for i, c in Config.Classes do Config.ClassIndex[c.id] = i end
-- A rarity's odds are shared evenly by its classes.
function Config.ClassOdds(id: string): number
	local c = Config.Classes[Config.ClassIndex[id]]
	local n = 0
	for _, o in Config.Classes do
		if o.rarity == c.rarity then n += 1 end
	end
	return Config.Rarities[c.rarity].odds / n
end
-- ---- the lift. Owner, Update 4: one lift, not four. Slot 3 sets it under you; hold Space (phone: Up) to rise, hold Left Shift (phone: Down) to sink,
-- let go and it stops. It tops out at the biggest sheep's height (the Mega Ram, 65 studs). Huge Woolly in Field 6 is the first sheep whose top is out of
-- reach from the ground, so the price is what a player has on reaching Field 6 (my balance call, the owner left it to me).
Config.ReachUp = 11 -- how far above your feet you can shear without a lift
Config.ReachDown = 18 -- how far below you can shear from a raised lift
Config.LiftSpeed = 14 -- studs a second, up or down
Config.Lifts = {
	{ id = "FarmLift", name = "Lift", height = 66, cost = 4000 },
}
Config.LiftIndex = {} :: { [string]: number }
for i, l in Config.Lifts do Config.LiftIndex[l.id] = i end

-- ---- objectives: short goals, two at a time on the HUD. kind is what counts: sheep, sold (wool), field, tool, basket.
Config.Objectives = {
	{ kind = "sheep", need = 5, text = "Shear 5 sheep", gems = 5 },
	{ kind = "sold", need = 50, text = "Sell 50 wool", gems = 5 },
	{ kind = "basket", need = 2, text = "Buy a bigger basket", gems = 5 },
	{ kind = "field", need = 2, text = "Unlock Field 2", gems = 10 },
	{ kind = "sheep", need = 20, text = "Shear 20 sheep", gems = 10 },
	{ kind = "tool", need = 3, text = "Buy Big Shears", gems = 10 },
	{ kind = "sold", need = 500, text = "Sell 500 wool", gems = 15 },
	{ kind = "field", need = 3, text = "Unlock Field 3", gems = 15 },
	{ kind = "sheep", need = 60, text = "Shear 60 sheep", gems = 15 },
	{ kind = "field", need = 4, text = "Unlock Field 4", gems = 20 },
	{ kind = "sold", need = 3000, text = "Sell 3,000 wool", gems = 20 },
	{ kind = "field", need = 5, text = "Unlock Field 5", gems = 25 },
	{ kind = "field", need = 6, text = "Unlock Field 6", gems = 25 },
	{ kind = "field", need = 7, text = "Unlock Field 7", gems = 30 },
	{ kind = "field", need = 8, text = "Unlock Field 8", gems = 30 },
}
Config.IdleHelp = 60 -- seconds of doing nothing useful before the floor arrow comes back

Config.Daily = { 10, 15, 20, 25, 30, 40, 75 }
Config.GroupGems = 100
Config.VaultGems = 400
Config.TutorialGems = 25
Config.TutorialWool = 20 -- owner, Update 5: the tutorial's "shear 20 wool" steps (fewer if a player's basket holds less)
Config.BigSale = 120 -- a sale worth this many of the field's plain wool gets the big pop-up

-- ---- Robux. Fill the ids from Creator Hub (Monetization) after publishing; 0 means not created yet.
Config.Passes = {
	{ id = "TwoXCoins", name = "2X Coins", price = 199, passId = 0, text = "Every sale pays double" },
	{ id = "SuperReach", name = "Super Reach", price = 129, passId = 0, text = "Shear from further away" },
	{ id = "BigBasketForever", name = "Big Basket Forever", price = 149, passId = 0, text = "Start every run with a Wool Sack" },
	{ id = "ElectricForever", name = "Electric Clipper Forever", price = 249, passId = 0, text = "Start every run with the Electric Clipper" },
	{ id = "CloudBlimp", name = "Cloud Tractor", price = 449, passId = 0, text = "A faster tractor that carries 2,000 wool" },
	{ id = "VIP", name = "VIP", price = 99, passId = 0, text = "VIP Corner, VIP Helm and a VIP tag" },
}
Config.Products = {
	{ id = "CoinBoost", name = "Coin Boost", price = 25, minutes = 15, productId = 0 },
	{ id = "ShearBoost", name = "Shear Boost", price = 25, minutes = 15, productId = 0 },
}
-- Prices are the owner's call to me (GDD says fixed price, no number). One purchase unlocks the whole category's colours.
Config.Cosmetics = {
	{ id = "ToolSkins", name = "Tool Skins", price = 75, productId = 0 },
	{ id = "WoolPops", name = "Wool Pops", price = 49, productId = 0 },
	{ id = "ShearTrails", name = "Shear Trails", price = 99, productId = 0 },
	{ id = "FarmerHats", name = "Farmer Hats", price = 59, productId = 0 },
	{ id = "WagonPaints", name = "Wagon Paints", price = 79, productId = 0 },
}

-- What each cosmetic unlocks. The first option of each list is the free default. color tints a grey copy of the model's texture.
-- Never gold: gold marks the Golden Clipper and the Golden Fleece, which are earned. Looks only: no option changes a number.
local CANDY, OCEAN, LIME, GRAPE, FIRE = Color3.fromRGB(255, 105, 185), Color3.fromRGB(60, 160, 255), Color3.fromRGB(105, 230, 75), Color3.fromRGB(170, 95, 255), Color3.fromRGB(255, 115, 45)
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 90)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 40)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(70, 230, 90)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(60, 160, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 80, 255)),
})
local function colours(first: any, last: any): { any }
	return { first, { id = "Candy", name = "Candy", color = CANDY }, { id = "Ocean", name = "Ocean", color = OCEAN }, { id = "Lime", name = "Lime", color = LIME }, { id = "Grape", name = "Grape", color = GRAPE }, last }
end
Config.Looks = {
	ToolSkins = colours({ id = "Classic", name = "Classic" }, { id = "Fire", name = "Fire", color = FIRE }),
	WoolPops = colours({ id = "Classic", name = "White" }, { id = "Rainbow", name = "Rainbow", seq = RAINBOW }),
	ShearTrails = colours({ id = "None", name = "None" }, { id = "Rainbow", name = "Rainbow", seq = RAINBOW }),
	WagonPaints = colours({ id = "Classic", name = "Classic" }, { id = "Fire", name = "Fire", color = FIRE }),
	FarmerHats = {
		{ id = "Class", name = "Class Hat" },
		{ id = "Cowboy", name = "Cowboy", hat = "HatCowboy" }, { id = "Daisy", name = "Sun Hat", hat = "HatDaisy" }, { id = "Beanie", name = "Beanie", hat = "HatBeanie" },
		{ id = "Cap", name = "Farm Cap", hat = "HatCap" }, { id = "Sheep", name = "Sheep Hat", hat = "HatSheep" },
		{ id = "VIP", name = "VIP Helm", hat = "HatVIP", pass = "VIP" }, -- comes with the VIP pass, not with Farmer Hats
	},
}
Config.LookIndex = {} :: { [string]: { [string]: any } }
for cat, list in Config.Looks do
	Config.LookIndex[cat] = {}
	for _, o in list do Config.LookIndex[cat][o.id] = o end
end
-- parts of a wagon that keep their own colours when it is painted
Config.PaintSkips = { "Wheel", "Pony", "Propeller" }

-- Badge ids come from Creator Hub; 0 means not created yet, so nothing is awarded and nothing errors.
Config.Badges = {
	Welcome = { name = "Welcome to the Farm", id = 0, gems = 10 },
	FirstSnip = { name = "First Snip", id = 0, gems = 10 },
	Shepherd = { name = "Shepherd", id = 0, gems = 20 },
	FlockMaster = { name = "Flock Master", id = 0, gems = 30 },
	LegendaryShearer = { name = "Legendary Shearer", id = 0, gems = 50 },
	BuzzBuzz = { name = "Buzz Buzz", id = 0, gems = 10 },
	FluffBomber = { name = "Fluff Bomber", id = 0, gems = 10 },
	MegaRamDown = { name = "Mega Ram Down", id = 0, gems = 30 },
	FarmSheared = { name = "Farm Sheared", id = 0, gems = 50 },
	QuickClippers = { name = "Quick Clippers", id = 0, gems = 30 },
	SpeedShearer = { name = "Speed Shearer", id = 0, gems = 50 },
	WoolCollector = { name = "Wool Collector", id = 0, gems = 50 },
	TeamFluff = { name = "Team Fluff", id = 0, gems = 30 },
}

-- ---- client view
Config.View = {
	rigRange = 60, rigMax = 8, rigMaxLow = 5, -- full sheep with tufts: the GDD says ~45 studs, big sheep reach further
	lodRange = 420,
}
Config.SuperReach = 12

return Config
