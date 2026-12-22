--!strict
-- Config: every tuning number in the game, taken from the GDD (Shear the Sheep, 2026-11-04). Logic never holds a number.
local Config = {}

Config.Places = { Lobby = 102439050357515, Run = 109840122322442 }
Config.GroupId = 1009901356
Config.PartyMax = 4
Config.PartyWait = 20 -- a made party waits this long for friends
Config.PartyFull = 3  -- every spot filled, so a party of one starts 3 seconds after Start
Config.SaveVersion = 1
Config.RunSaveVersion = 4 -- 3: runs have their own id, a player can keep several. 4: new sheep counts per field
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
	{ id = "BigFluff", name = "Big Fluff", scale = 2.0, tufts = 45, hp = 12, speed = 4.0 },
	{ id = "CloudSheep", name = "Cloud Sheep", scale = 2.5, tufts = 60, hp = 20, speed = 3.8 },
	{ id = "HugeWoolly", name = "Huge Woolly", scale = 3.2, tufts = 80, hp = 30, speed = 3.5 },
	{ id = "YetiSheep", name = "Yeti Sheep", scale = 4.0, tufts = 100, hp = 42, speed = 3.3 },
	{ id = "GoldenGiant", name = "Golden Giant", scale = 5.0, tufts = 120, hp = 35, speed = 3.0 },
	{ id = "MegaRam", name = "Mega Ram", scale = 12.0, tufts = 600, hp = 90, speed = 2.0 },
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
-- Owner, 2026-11-09: a gate opens only when every sheep in its field is sheared, and it still costs coins; a player who is short goes through
-- with what they have (wool never grows back, so there is no other way to earn). More sheep in the first fields; a whole run is 2-3 hours.
-- The last field holds only the Mega Ram.
Config.Pastures = {
	{ id = 1, name = "Meadow Field", folder = "Pasture1_Meadow", wool = "White Wool", coins = 1, mix = { { 1, 20 }, { 2, 35 } }, gems = 5, gate = 150 },
	{ id = 2, name = "Clover Field", folder = "Pasture2_CloverHill", wool = "Soft Wool", coins = 2, mix = { { 2, 20 }, { 3, 40 } }, gems = 10, gate = 500 },
	{ id = 3, name = "River Field", folder = "Pasture3_Riverside", wool = "Curly Wool", coins = 3, mix = { { 3, 15 }, { 4, 40 } }, gems = 15, gate = 1300 },
	{ id = 4, name = "Pine Field", folder = "Pasture4_PineRidge", wool = "Thick Wool", coins = 4, mix = { { 4, 12 }, { 5, 43 } }, gems = 20, gate = 3000 },
	{ id = 5, name = "Blossom Field", folder = "Pasture5_BlossomValley", wool = "Cloud Wool", coins = 6, mix = { { 5, 12 }, { 6, 43 } }, gems = 25, gate = 5000 },
	{ id = 6, name = "Autumn Field", folder = "Pasture6_AutumnFields", wool = "Cozy Wool", coins = 8, mix = { { 6, 10 }, { 7, 40 } }, gems = 30, gate = 9000 },
	{ id = 7, name = "Snowy Field", folder = "Pasture7_SnowyPeaks", wool = "Frost Wool", coins = 11, mix = { { 7, 10 }, { 8, 40 } }, gems = 40, gate = 18000 },
	{ id = 8, name = "Golden Field", folder = "Pasture8_GoldenSummit", wool = "Gold Wool", coins = 15, mix = {}, gems = 0, gate = 0 },
}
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
	{ id = "BigShears", name = "Big Shears", power = 4, snips = 6, radius = 1, cost = 500, continuous = false },
	{ id = "ElectricClipper", name = "Electric Clipper", power = 8, snips = 9, radius = 0, cost = 4000, continuous = true },
	{ id = "TurboClipper", name = "Turbo Clipper", power = 20, snips = 10, radius = 2, cost = 30000, continuous = true },
	{ id = "GoldenClipper", name = "Golden Clipper", power = 50, snips = 12, radius = 3, cost = 100000, continuous = true },
}
Config.ToolIndex = {} :: { [string]: number }
for i, t in Config.Tools do Config.ToolIndex[t.id] = i end

Config.Helpers = {
	FluffBomb = { id = "FluffBomb", name = "Fluff Bomb", cost = 6000, pop = 0.30, blast = 24, cooldown = 12, throwRange = 70 },
}

Config.Carriers = {
	{ id = "Hands", name = "Hands", capacity = 20, cost = 0 },
	{ id = "SmallBasket", name = "Small Basket", capacity = 40, cost = 20 },
	{ id = "BigBasket", name = "Big Basket", capacity = 100, cost = 600 },
	{ id = "WoolSack", name = "Wool Sack", capacity = 200, cost = 3500 },
	{ id = "GiantSack", name = "Giant Sack", capacity = 400, cost = 15000 },
	{ id = "MegaBalePack", name = "Mega Bale Pack", capacity = 800, cost = 60000 },
}
Config.CarrierIndex = {} :: { [string]: number }
for i, c in Config.Carriers do Config.CarrierIndex[c.id] = i end

-- cost = base x 2.1^(level - 1), rounded to friendly numbers. Reach is how far you can shear from. text and icon are for the Barn card.
Config.UpgradeGrowth = 2.1
Config.Upgrades = {
	{ id = "Sharpness", name = "Sharpness", levels = 8, base = 300, each = 0.25, icon = "Strength", text = "Cut 25% harder each level" },
	{ id = "SnipSpeed", name = "Snip Speed", levels = 6, base = 750, each = 0.10, icon = "Bolt", text = "Snip 10% faster each level" },
	{ id = "CutRadius", name = "Cut Radius", levels = 5, base = 3500, each = 0.5, icon = "Move", text = "Cut a wider patch each level" },
	{ id = "Reach", name = "Reach", levels = 3, base = 500, extra = { 0, 3, 6, 10 }, icon = "Magnet", text = "Shear from further away" },
	{ id = "WalkSpeed", name = "Walk Speed", levels = 6, base = 200, each = 0.08, icon = "Wind", text = "Walk 8% faster each level" },
	{ id = "BombBlast", name = "Bomb Blast", levels = 4, base = 5000, each = 0.10, icon = "Bomb", text = "Bigger Fluff Bomb each level" },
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
	{ id = "FarmTractor", name = "Tractor", model = "FarmTractor", speed = 36, capacity = 700, price = 6000, cur = "coin", seats = 3 },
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
	{ id = "TwoXCoins", name = "2X Coins", price = 199, passId = 2074462823, text = "Every sale pays double" },
	{ id = "SuperReach", name = "Super Reach", price = 129, passId = 2074276782, text = "Shear from further away" },
	{ id = "BigBasketForever", name = "Big Basket Forever", price = 149, passId = 2076166782, text = "Start every run with a Wool Sack" },
	{ id = "ElectricForever", name = "Electric Clipper Forever", price = 249, passId = 2074702836, text = "Start every run with the Electric Clipper" },
	{ id = "CloudBlimp", name = "Cloud Tractor", price = 449, passId = 2075056749, text = "A faster tractor that carries 2,000 wool" },
	{ id = "VIP", name = "VIP", price = 99, passId = 2075680763, text = "VIP Corner, VIP Helm and a VIP tag" },
	-- lobby redesign (owner, 2026-11-09): 2X Luck is a pass in the Shop; it doubles the chance of Rare or better classes on every spin
	{ id = "TwoXLuck", name = "2X Luck", price = 149, passId = 2075512697, text = "Rare classes come twice as often" },
	-- owner, 2026-11-09: slot 1 is free; the second class slot needs this pass
	{ id = "ExtraSlot", name = "Extra Class Slot", price = 99, passId = 2075044782, text = "Keep a second class in its own slot" },
}
Config.ClassSlots = 2 -- slot 1 free, slot 2 with the Extra Class Slot pass
Config.Products = {
	{ id = "CoinBoost", name = "Coin Boost", price = 25, minutes = 15, productId = 3730059816 },
	{ id = "ShearBoost", name = "Shear Boost", price = 25, minutes = 15, productId = 3730059857 },
	-- Lucky Spins: free class spins with 5x luck for Rare or better (owner, 2026-11-09). Prices are my call.
	{ id = "LuckySpin1", name = "Lucky Spin x1", price = 49, spins = 1, productId = 3730059901 },
	{ id = "LuckySpin5", name = "Lucky Spin x5", price = 149, spins = 5, productId = 3730059993 },
	{ id = "LuckySpin10", name = "Lucky Spin x10", price = 329, spins = 10, productId = 3730060125 },
	-- owner, 2026-11-09: knocked out by rams, a player revives for 9 Robux or loses the run
	{ id = "Revive", name = "Revive", price = 9, revive = true, productId = 3730060156 },
}
-- Rammed this many times inside window seconds knocks you out. decide: seconds to revive; safe: seconds nothing can hit you after a revive;
-- lostScreen: seconds the "run lost" screen shows before the trip back to the lobby.
Config.Knockout = { hits = 3, window = 120, decide = 10, safe = 4, lostScreen = 3.5 }
Config.LuckySpinLuck = 5 -- a Lucky Spin makes Rare, Epic and Legendary this many times likelier
Config.PassLuck = 2 -- the 2X Luck pass
Config.AutoStopRarity = 4 -- Auto Spin stops by itself on Epic or better, so a kid never spins away a great class
-- Cosmetics are no longer Robux products (owner, 2026-11-09). They are bought with gems in the Cosmetic Shop (the Barn) and worn from the Inventory.
Config.Cosmetics = {} :: { any }

-- ---- the Cosmetic Shop. Each item has a rarity by how cool it looks. Every 30 minutes the shop shows 6 new items, picked by the rarity chances below,
-- the same in every server (seeded by the time). Stock is for the whole server (16 players at most): one buy takes one for everyone, rarer means less.
Config.CosmeticRarities = {
	{ id = "Common", name = "COMMON", chance = 40, price = 50, stock = 8, pal = "gray" },
	{ id = "Uncommon", name = "UNCOMMON", chance = 30, price = 100, stock = 5, pal = "green" },
	{ id = "Rare", name = "RARE", chance = 18, price = 200, stock = 3, pal = "cyan" },
	{ id = "Epic", name = "EPIC", chance = 9, price = 400, stock = 2, pal = "magenta" },
	{ id = "Legendary", name = "LEGENDARY", chance = 3, price = 800, stock = 1, pal = "orange" },
}
Config.ShopRestock = 30 * 60
Config.ShopSize = 6
-- one: the word after an item's name ("Ember Shears", "Blue Trail"); hats already say what they are
Config.LookCategories = {
	{ id = "ToolSkins", name = "Shears", kind = "Shears skin", tab = "Shears", one = "Shears" },
	{ id = "WoolPops", name = "Wool Pops", kind = "Wool pop", tab = "Pops", one = "Wool Pop" },
	{ id = "ShearTrails", name = "Trails", kind = "Shears trail", tab = "Trails", one = "Trail" },
	{ id = "FarmerHats", name = "Hats", kind = "Hat", tab = "Hats", one = "" },
	{ id = "WagonPaints", name = "Tractor", kind = "Tractor paint", tab = "Tractor", one = "Tractor" },
}
function Config.LookName(cat: string, o: any): string
	for _, c in Config.LookCategories do
		if c.id == cat and c.one ~= "" then return o.name .. " " .. c.one end
	end
	return o.name
end

-- What each category holds. The first option is the free default. color tints a grey copy of the model's texture; seq is a colour run for
-- pops and trails; fx adds sparkles. Never plain gold: gold marks the Golden Clipper and the Golden Fleece, which are earned. Looks only.
local function c3(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end
local function run(...: Color3): ColorSequence
	local list = { ... }
	local keys = {}
	for i, c in list do table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#list - 1), c)) end
	return ColorSequence.new(keys)
end
local RAINBOW = run(c3(255, 60, 90), c3(255, 200, 40), c3(70, 230, 90), c3(60, 160, 255), c3(190, 80, 255))
local GALAXY = run(c3(70, 30, 160), c3(150, 60, 255), c3(255, 110, 220), c3(90, 200, 255))
local FIRE = run(c3(255, 230, 80), c3(255, 120, 30), c3(220, 40, 30))
local CONFETTI = run(c3(255, 90, 170), c3(255, 220, 60), c3(80, 220, 255), c3(140, 255, 120))
Config.Looks = {
	ToolSkins = {
		{ id = "Classic", name = "Classic" },
		{ id = "Bubblegum", name = "Bubblegum", rarity = 1, color = c3(255, 120, 200), text = "Sweet pink shears!" },
		{ id = "Mint", name = "Mint", rarity = 2, color = c3(90, 230, 170), text = "Cool minty green shears." },
		{ id = "Grape", name = "Grape", rarity = 2, color = c3(160, 90, 255), text = "Juicy purple shears." },
		{ id = "Ember", name = "Ember", rarity = 3, color = c3(255, 110, 40), fx = "ember", text = "Hot orange shears that throw sparks!" },
		{ id = "Frost", name = "Frost", rarity = 3, color = c3(150, 220, 255), fx = "snow", text = "Icy blue shears that drop snowflakes!" },
		{ id = "Neon", name = "Neon", rarity = 4, color = c3(60, 255, 120), fx = "glow", text = "Glowing green shears. They shine in the dark!" },
		{ id = "Galaxy", name = "Galaxy", rarity = 5, color = c3(110, 50, 220), fx = "stars", seq = GALAXY, text = "Shears full of twinkling stars!" },
	},
	WoolPops = {
		{ id = "Classic", name = "White" },
		{ id = "Pink", name = "Pink", rarity = 1, color = c3(255, 140, 200), text = "Wool pops in soft pink." },
		{ id = "Sky", name = "Sky", rarity = 1, color = c3(120, 200, 255), text = "Wool pops in sky blue." },
		{ id = "Mint", name = "Mint", rarity = 2, color = c3(110, 235, 170), text = "Wool pops in fresh mint." },
		{ id = "Confetti", name = "Confetti", rarity = 3, seq = CONFETTI, text = "Every snip throws party confetti!" },
		{ id = "Star", name = "Star", rarity = 4, color = c3(255, 230, 90), fx = "stars", text = "Wool bursts into shiny stars!" },
		{ id = "Rainbow", name = "Rainbow", rarity = 5, seq = RAINBOW, fx = "stars", text = "A rainbow burst on every snip!" },
	},
	ShearTrails = {
		{ id = "None", name = "None" },
		{ id = "Pink", name = "Pink", rarity = 1, color = c3(255, 120, 200), text = "A pink swoosh behind your shears." },
		{ id = "Blue", name = "Blue", rarity = 1, color = c3(80, 170, 255), text = "A blue swoosh behind your shears." },
		{ id = "Green", name = "Green", rarity = 2, color = c3(90, 230, 110), text = "A green swoosh behind your shears." },
		{ id = "Purple", name = "Purple", rarity = 2, color = c3(170, 100, 255), text = "A purple swoosh behind your shears." },
		{ id = "Fire", name = "Fire", rarity = 3, seq = FIRE, text = "A trail of fire!" },
		{ id = "Rainbow", name = "Rainbow", rarity = 4, seq = RAINBOW, text = "A rainbow follows every snip!" },
		{ id = "Galaxy", name = "Galaxy", rarity = 5, seq = GALAXY, fx = "stars", text = "A trail of space and stars!" },
	},
	FarmerHats = {
		{ id = "Class", name = "Class Hat" },
		{ id = "Cap", name = "Farm Cap", hat = "HatCap", rarity = 1, text = "A comfy farm cap." },
		{ id = "Beanie", name = "Beanie", hat = "HatBeanie", rarity = 1, text = "A warm woolly beanie." },
		{ id = "Cowboy", name = "Cowboy", hat = "HatCowboy", rarity = 2, text = "Yee-haw! A big cowboy hat." },
		{ id = "Daisy", name = "Sun Hat", hat = "HatDaisy", rarity = 2, text = "A sunny straw hat with a daisy." },
		{ id = "Sheep", name = "Sheep Hat", hat = "HatSheep", rarity = 3, text = "Be a sheep! Baa!" },
		{ id = "VIP", name = "VIP Helm", hat = "HatVIP", pass = "VIP" }, -- comes with the VIP pass, never in the shop
	},
	WagonPaints = {
		{ id = "Classic", name = "Classic" },
		{ id = "Candy", name = "Candy", rarity = 1, color = c3(255, 105, 185), text = "A candy pink tractor." },
		{ id = "Ocean", name = "Ocean", rarity = 1, color = c3(60, 160, 255), text = "An ocean blue tractor." },
		{ id = "Lime", name = "Lime", rarity = 2, color = c3(105, 230, 75), text = "A zesty lime tractor." },
		{ id = "Grape", name = "Grape", rarity = 2, color = c3(170, 95, 255), text = "A grape purple tractor." },
		{ id = "Fire", name = "Fire", rarity = 3, color = c3(255, 100, 35), fx = "ember", text = "A red-hot tractor with sparks!" },
		{ id = "Neon", name = "Neon", rarity = 4, color = c3(60, 255, 120), fx = "glow", text = "A glowing neon tractor!" },
		{ id = "Galaxy", name = "Galaxy", rarity = 5, color = c3(110, 50, 220), fx = "stars", text = "A tractor from outer space!" },
	},
}
-- Every item the Cosmetic Shop can sell, as "Category:Id".
Config.ShopItems = {} :: { string }
for _, cat in Config.LookCategories do
	for _, o in Config.Looks[cat.id] do
		if o.rarity and not o.pass then table.insert(Config.ShopItems, cat.id .. ":" .. o.id) end
	end
end
-- The 6 items on sale in a 30-minute period. Same answer on every server and every client for the same period.
function Config.ShopRotation(period: number): { string }
	local rng = Random.new(period * 7919 + 17)
	local byRarity: { { string } } = {}
	for i = 1, #Config.CosmeticRarities do byRarity[i] = {} end
	for _, key in Config.ShopItems do
		local cat, id = string.match(key, "^(%w+):(%w+)$")
		local o = Config.Looks[cat :: string]
		for _, x in o do
			if x.id == id then table.insert(byRarity[x.rarity], key) end
		end
	end
	local picked: { string } = {}
	local used: { [string]: boolean } = {}
	local tries = 0
	while #picked < Config.ShopSize and tries < 200 do
		tries += 1
		local roll = rng:NextNumber() * 100
		local r = #Config.CosmeticRarities
		for i, rar in Config.CosmeticRarities do
			roll -= rar.chance
			if roll <= 0 then
				r = i
				break
			end
		end
		local pool = byRarity[r]
		if #pool > 0 then
			local key = pool[rng:NextInteger(1, #pool)]
			if not used[key] then
				used[key] = true
				table.insert(picked, key)
			end
		end
	end
	-- the cheapest first, so a kid sees what they can buy straight away
	table.sort(picked, function(a, b)
		local function rar(k: string): number
			local cat, id = string.match(k, "^(%w+):(%w+)$")
			for _, x in Config.Looks[cat :: string] do
				if x.id == id then return x.rarity end
			end
			return 0
		end
		local ra, rb = rar(a), rar(b)
		if ra ~= rb then return ra < rb end
		return a < b
	end)
	return picked
end
function Config.ShopPeriod(): number
	return workspace:GetServerTimeNow() // Config.ShopRestock
end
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

-- ---- Task A tests (owner, 2026-11-08). Each one switches off on its own: false puts that system back as it was before.
-- The old files are also kept in backup/2026-11-08 before Task A.
Config.Test = {
	Moods = true, -- Phase 1: sheep that react (run away, charge, sleep)
	Sparkle = true, -- Phase 2: a sparkle tuft that pops the wool round it
	Boss = true, -- Phase 4: the Mega Ram fights back (stomp, shockwave, dizzy, wool grows back)
}
-- Phase 3 (throwing wool into the press) was tried and removed by the owner on 2026-11-08: wool never drops again.
-- Its code is kept in backup/2026-11-08 removed wool throw.

-- Phase 1: each sheep kind has a mood. calm: as before. shy: runs off when you come close. ram: lowers its head and charges, then is dizzy.
-- sleepy: sleeps on the spot and runs off if you jump near it. Owner, 2026-11-09: shy and ram sheep do it again after a rest; a woken sheep
-- falls asleep again after 10-20 seconds.
Config.Moods = {
	Lamb = "calm", Woolly = "calm", Puffball = "shy", CottonRam = "ram", BigFluff = "sleepy",
	CloudSheep = "shy", HugeWoolly = "sleepy", YetiSheep = "ram", GoldenGiant = "calm", MegaRam = "calm",
}
Config.Mood = {
	shyRange = 16, shyRun = 22, shySpeed = 16, -- how close scares it, how far and fast it runs
	ramRange = 26, ramWarn = 1.8, ramSpeed = 30, ramPast = 10, dizzy = 5, -- how close sets it off, the head-down warning, the charge, the dizzy time
	again = { 6, 10 }, -- seconds a shy or ram sheep rests before it can run or charge again
	bump = 60, dizzyHit = 2, -- how hard a charge pushes you, and how much harder cuts hit a dizzy sheep
	wakeRange = 16, wakeRun = 14, wakeSpeed = 9, sleepAgain = { 10, 20 }, -- a jump this close wakes a sleepy sheep; it sleeps again after this long
}

-- Phase 2: one tuft on a sheep you stand by sparkles and hops to another spot now and then. Snip it and the wool round it pops off too.
Config.Sparkle = { move = 3, gap = 1.2, radius = 1.8 } -- seconds on one tuft, the pause after a pop, pop size (times the sheep's scale)

-- The Mega Ram (owner, 2026-11-09): alone in the middle of the last field, the hardest sheep. It sees players in front of it: sneak up from behind.
-- When it sees you it lowers its head and charges. Dodge a charge and it is dizzy; dodge `dodges` in a row and it is knocked out, and every cut counts
-- koHit times. Cut it long enough and it turns round. Crowd it and it rears up and stomps a shockwave (jump it). Left alone, its wool grows back.
Config.Boss = {
	near = 110, -- how close a player must be for it to fight
	home = 40, walk = 2.5, -- it grazes this far round the middle of the field, this fast
	sight = 85, cone = 0.4, -- it sees players in front of it this far away (cone: 1 straight ahead, 0 square to its side)
	turnAfter = 20, -- tufts cut before it turns round to look for whoever is cutting it
	aim = 1.6, charge = 32, past = 20, rest = { 3, 6 }, -- head-down warning, charge speed, how far past you it runs, rest after a charge
	dizzy = 5, dizzyHit = 2, -- a charge that hits nobody leaves it dizzy for this long, and cuts count this many times
	dodges = 3, ko = 7, koHit = 4, -- this many dodged charges in a row knock it out for this long, and cuts count this many times
	wakeFling = 75, -- owner, 2026-11-10: anyone on its back when it wakes from a knockout is thrown off this hard
	crowd = 15, crowdFor = 4, stompEvery = 14, -- someone this close to its side for this long makes it stomp, at most this often
	warn = 1.8, waveRange = 80, waveTime = 1.6, waveHeight = 2.5, bump = 55, -- rear-up warning, the wave's reach, speed and height, its push
	regrowAfter = 10, regrowEvery = 1.5, -- seconds with no cuts before wool grows back, then one tuft this often
}

-- Phase 0: Studio-only No Rewards test (workspace attribute DevNoRewards). Coins, gems, badges and goals are hidden, every gate opens after
-- this many sheep, and each new field hands over that field's tool and basket. Never on in a live game.
Config.NoRewards = { gateSheep = 8, gear = { 1, 2, 3, 4, 4, 5, 5, 6 }, basket = { 1, 2, 3, 3, 4, 4, 5, 5 } }

-- ---- client view
Config.View = {
	rigRange = 60, rigMax = 8, rigMaxLow = 5, -- full sheep with tufts: the GDD says ~45 studs, big sheep reach further
	lodRange = 420,
}
Config.SuperReach = 12
Config.IdleGlow = 20 -- seconds without new wool before the nearest sheep left glow through walls (GuideClient)

return Config
