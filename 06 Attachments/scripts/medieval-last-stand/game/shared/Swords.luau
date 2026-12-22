--!strict
-- Swords (ReplicatedStorage.Shared): the weapon skin catalogue (owner, 2026-11-19). Started with the swords; since
-- the MLS Library pass (2026-11-19) every weapon type and shield has skins here.
--   Types: each TYPE is a weapon in the Loadout with its own moves and stats (Config.Weapons / Config.Ranged /
--     Config.Shields). The models are skins: looks only. Rarity changes the look, the trail colour and the
--     sparkle, never the stats, and a Robux pack weapon is never stronger than a free one (vault rule: never
--     pay-to-win). Mastery is the only way to get stronger: +1% damage and attack speed per mastery level of that
--     type, up to +10% (Swords.MasteryBoost).
--   Skins: model = the name of the model in ReplicatedStorage.WeaponKit.Swords. source says how you get it:
--     Default (everyone owns it), Crate (coin crates in the Shop), Level n, Mastery n (of that type), Pack (Robux),
--     Daily n (only from day n of the daily reward streak; never in crates, packs or the shop).
--   Packs: Robux products. productId 0 = not made yet: the shop says "coming soon" (the owner makes the product on
--     the Creator Hub and puts its id here).
--   group: "sword" (the six sword types), "melee", "ranged", "shield" (the Locker sorts by it).
local Swords = {}

export type SwordType = { key: string, name: string, twoHanded: boolean, blurb: string, default: string, group: string }
Swords.Types = {
	{ key = "Sword", name = "SWORD", twoHanded = false, blurb = "Balanced cuts", default = "Prism", group = "sword" },
	{ key = "Katana", name = "KATANA", twoHanded = false, blurb = "Fast slashes, a dashing draw-cut", default = "Dune Scimitar", group = "sword" },
	{ key = "Rapier", name = "RAPIER", twoHanded = false, blurb = "Quick thrusts, long reach", default = "Balancer", group = "sword" },
	{ key = "Cleaver", name = "CLEAVER", twoHanded = false, blurb = "Heavy chops, big hits", default = "Guillotine", group = "sword" },
	{ key = "Greatsword", name = "GREATSWORD", twoHanded = true, blurb = "Two hands, huge swings, blocks with the blade", default = "Borderland Bastard", group = "sword" },
	{ key = "Scythe", name = "SCYTHE", twoHanded = true, blurb = "Wide sweeps, the longest reach", default = "Blood Crescent", group = "sword" },
	-- MLS Library pass: the other weapons, their skins made from Workspace.MLS_Library (source-tools/LibraryBuilder)
	{ key = "Axe", name = "AXE", twoHanded = false, blurb = "Big chops", default = "Ice Axe", group = "melee" },
	{ key = "Spear", name = "SPEAR", twoHanded = false, blurb = "Long pokes, keeps your shield", default = "Iron Spear", group = "melee" },
	{ key = "Mace", name = "MACE", twoHanded = false, blurb = "Slow, heavy bonks", default = "Iron Mace", group = "melee" },
	{ key = "Dagger", name = "DAGGER", twoHanded = false, blurb = "Very fast stabs", default = "Ice Dagger", group = "melee" },
	{ key = "Halberd", name = "HALBERD", twoHanded = true, blurb = "Two hands: long chops and hooks", default = "Halberd", group = "melee" },
	{ key = "Pike", name = "PIKE", twoHanded = true, blurb = "Two hands: the longest pokes", default = "Pike", group = "melee" },
	{ key = "Hammer", name = "HAMMER", twoHanded = true, blurb = "Two hands: huge slow slams", default = "Great Hammer", group = "melee" },
	{ key = "Staff", name = "STAFF", twoHanded = true, blurb = "Two hands: fast spinning hits", default = "Quarterstaff", group = "melee" },
	{ key = "Bow", name = "BOW", twoHanded = true, blurb = "Hold to draw, let go to shoot", default = "Shortbow", group = "ranged" },
	{ key = "Longbow", name = "LONGBOW", twoHanded = true, blurb = "Slow draw, strong far shots", default = "Longbow", group = "ranged" },
	{ key = "Crossbow", name = "CROSSBOW", twoHanded = true, blurb = "One strong bolt, then reload", default = "Crossbow", group = "ranged" },
	{ key = "HandCrossbow", name = "HAND CROSSBOW", twoHanded = false, blurb = "Small bolts, keeps your shield", default = "Hand Crossbow", group = "ranged" },
	{ key = "Repeater", name = "REPEATER", twoHanded = true, blurb = "Five quick bolts, then reload", default = "Repeater", group = "ranged" },
	{ key = "HeavyCrossbow", name = "HEAVY CROSSBOW", twoHanded = true, blurb = "Huge bolts, found in supply drops", default = "Heavy Crossbow", group = "ranged" },
	{ key = "Thrown", name = "KNIVES", twoHanded = false, blurb = "Quick light throws", default = "Throwing Knives", group = "ranged" },
	{ key = "ThrowingAxes", name = "THROWING AXES", twoHanded = false, blurb = "Spinning axes that hit hard", default = "Throwing Axes", group = "ranged" },
	{ key = "Javelin", name = "JAVELIN", twoHanded = false, blurb = "One big far throw", default = "Javelin", group = "ranged" },
	{ key = "Shield", name = "SHIELD", twoHanded = false, blurb = "Blocks most of a hit", default = "Round Shield", group = "shield" },
	{ key = "Buckler", name = "BUCKLER", twoHanded = false, blurb = "Small and quick, blocks less", default = "Buckler", group = "shield" },
	{ key = "TowerShield", name = "TOWER SHIELD", twoHanded = false, blurb = "Blocks almost all, walks slowly", default = "Tower Shield", group = "shield" },
} :: { SwordType }

Swords.Rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
Swords.RarityColor = {
	Common = Color3.fromRGB(200, 200, 200), Uncommon = Color3.fromRGB(110, 220, 110), Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(190, 100, 255), Legendary = Color3.fromRGB(255, 190, 60), Mythic = Color3.fromRGB(255, 80, 120),
} :: { [string]: Color3 }

export type Skin = { name: string, type: string, rarity: string, source: string, need: number?, pack: string? }
local function S(name: string, typ: string, rarity: string, source: string, need: number?): Skin
	return { name = name, type = typ, rarity = rarity, source = source, need = need }
end

Swords.Skins = {
	-- SWORD
	S("Prism", "Sword", "Common", "Default"),
	S("Verdant", "Sword", "Common", "Crate"),
	S("Floating Shards", "Sword", "Uncommon", "Crate"),
	S("War Lyre", "Sword", "Uncommon", "Crate"),
	S("Mycelium", "Sword", "Uncommon", "Crate"),
	S("Wing Fin", "Sword", "Uncommon", "Crate"),
	S("Flame Fin", "Sword", "Rare", "Crate"),
	S("Devils Fork", "Sword", "Rare", "Crate"),
	S("Dawnbreaker", "Sword", "Rare", "Level", 5),
	S("Hourglass", "Sword", "Rare", "Pack"),
	S("Specter", "Sword", "Epic", "Crate"),
	S("Stained Glass", "Sword", "Epic", "Crate"),
	S("Clockmaker", "Sword", "Epic", "Pack"),
	S("Black Candle", "Sword", "Epic", "Pack"),
	S("Crystal Heart", "Sword", "Epic", "Level", 10),
	S("Thunder", "Sword", "Epic", "Mastery", 5),
	S("Solar", "Sword", "Legendary", "Daily", 7), -- daily reward day 7 only (owner 2026-11-21: "a nice and cool one")
	S("Ice Heart", "Sword", "Legendary", "Crate"),
	S("Eternal Flame", "Sword", "Legendary", "Pack"),
	S("Star Heart", "Sword", "Mythic", "Mastery", 10),
	-- KATANA
	S("Dune Scimitar", "Katana", "Common", "Default"),
	S("Marsh Lantern", "Katana", "Uncommon", "Crate"),
	S("Serpent", "Katana", "Rare", "Crate"),
	S("Double Fang", "Katana", "Rare", "Crate"),
	S("Ash Blade", "Katana", "Rare", "Pack"),
	S("Broken Moon", "Katana", "Epic", "Crate"),
	S("Dragon Tooth", "Katana", "Epic", "Pack"),
	S("Serpent Fang", "Katana", "Epic", "Mastery", 5),
	S("Viper Fang", "Katana", "Legendary", "Crate"),
	S("Void Song", "Katana", "Mythic", "Mastery", 10),
	-- RAPIER
	S("Balancer", "Rapier", "Common", "Default"),
	S("Rose Thorn", "Rapier", "Uncommon", "Crate"),
	S("Frost Thorn", "Rapier", "Rare", "Crate"),
	S("Silver Needle", "Rapier", "Rare", "Pack"),
	S("Venom Spike", "Rapier", "Epic", "Crate"),
	S("Clock Needle", "Rapier", "Epic", "Pack"),
	S("Wind Cutter", "Rapier", "Epic", "Mastery", 5),
	S("Gold Cutter", "Rapier", "Legendary", "Crate"),
	S("Kraken Harpoon", "Rapier", "Legendary", "Pack"),
	S("Shooting Star", "Rapier", "Mythic", "Mastery", 10),
	-- CLEAVER
	S("Guillotine", "Cleaver", "Common", "Default"),
	S("Iron Chewer", "Cleaver", "Uncommon", "Crate"),
	S("Rust Fang", "Cleaver", "Common", "Daily", 2), -- daily reward day 2 only (owner: "a bad skin on day 2")
	S("Ember Fang", "Cleaver", "Rare", "Pack"),
	S("Axe Sword", "Cleaver", "Rare", "Crate"),
	S("Saw Moon", "Cleaver", "Epic", "Crate"),
	S("Iron Fang", "Cleaver", "Epic", "Mastery", 5),
	S("Bonebreaker", "Cleaver", "Epic", "Pack"),
	S("Sawshark", "Cleaver", "Epic", "Pack"),
	S("Living Coral", "Cleaver", "Legendary", "Pack"),
	S("Raven Wing", "Cleaver", "Mythic", "Mastery", 10),
	-- GREATSWORD
	S("Borderland Bastard", "Greatsword", "Common", "Default"),
	S("Steel Bastard", "Greatsword", "Uncommon", "Crate"),
	S("Three Sisters", "Greatsword", "Rare", "Crate"),
	S("Dragon Scale", "Greatsword", "Rare", "Crate"),
	S("Spine", "Greatsword", "Epic", "Pack"),
	S("Titan", "Greatsword", "Epic", "Mastery", 5),
	S("Last Oath", "Greatsword", "Legendary", "Level", 20),
	S("Abyss", "Greatsword", "Legendary", "Level", 30),
	S("Magma Scale", "Greatsword", "Legendary", "Pack"),
	S("Dead Kings Oath", "Greatsword", "Mythic", "Mastery", 10),
	-- SCYTHE
	S("Blood Crescent", "Scythe", "Common", "Default"),
	S("Long Sickle", "Scythe", "Epic", "Mastery", 5),
	S("Jaw", "Scythe", "Epic", "Pack"),
	S("Shipwreckers Anchor", "Scythe", "Legendary", "Pack"),
	S("Guardian Scythe", "Scythe", "Mythic", "Mastery", 10),
	S("War Scythe", "Scythe", "Rare", "Crate"),
	-- MLS LIBRARY PASS (2026-11-19). Gilded / Crowned / Horned / Legend = the base weapon with the owner's gold
	-- rarity add-ons (MLS_Library.Rarity).
	-- AXE
	S("Ice Axe", "Axe", "Common", "Default"),
	S("Double Axe", "Axe", "Rare", "Crate"),
	-- SPEAR
	S("Iron Spear", "Spear", "Common", "Default"),
	S("Lance", "Spear", "Uncommon", "Crate"),
	S("Gilded Spear", "Spear", "Rare", "Crate"),
	S("Trident", "Spear", "Epic", "Crate"),
	S("Crowned Spear", "Spear", "Epic", "Mastery", 5),
	S("Legend Spear", "Spear", "Legendary", "Mastery", 10),
	-- MACE
	S("Iron Mace", "Mace", "Common", "Default"),
	S("Spiked Club", "Mace", "Uncommon", "Crate"),
	S("Morning Star", "Mace", "Uncommon", "Crate"),
	S("War Hammer", "Mace", "Rare", "Crate"),
	S("Flail", "Mace", "Rare", "Crate"),
	S("Gilded Mace", "Mace", "Rare", "Crate"),
	S("Crowned Mace", "Mace", "Epic", "Mastery", 5),
	S("Legend Mace", "Mace", "Legendary", "Mastery", 10),
	-- DAGGER
	S("Ice Dagger", "Dagger", "Common", "Default"),
	S("Steel Dagger", "Dagger", "Uncommon", "Crate"),
	S("Gilded Dagger", "Dagger", "Rare", "Crate"),
	S("Horned Dagger", "Dagger", "Epic", "Mastery", 5),
	S("Legend Dagger", "Dagger", "Legendary", "Mastery", 10),
	-- TWO-HANDED POLEARMS AND HAMMERS
	S("Halberd", "Halberd", "Common", "Default"),
	S("Glaive", "Halberd", "Rare", "Crate"),
	S("Bardiche", "Halberd", "Epic", "Mastery", 5),
	S("Pike", "Pike", "Common", "Default"),
	S("Great Hammer", "Hammer", "Common", "Default"),
	S("Battle Axe", "Hammer", "Epic", "Mastery", 5),
	S("Quarterstaff", "Staff", "Common", "Default"),
	-- BOWS
	S("Shortbow", "Bow", "Common", "Default"),
	S("Recurve Bow", "Bow", "Uncommon", "Crate"),
	S("Gilded Bow", "Bow", "Rare", "Crate"),
	S("Horned Bow", "Bow", "Epic", "Mastery", 5),
	S("Longbow", "Longbow", "Common", "Default"),
	S("Legend Bow", "Longbow", "Legendary", "Crate"),
	-- CROSSBOWS
	S("Crossbow", "Crossbow", "Common", "Default"),
	S("Gilded Crossbow", "Crossbow", "Rare", "Crate"),
	S("Royal Crossbow", "Crossbow", "Epic", "Crate"),
	S("Crowned Crossbow", "Crossbow", "Epic", "Mastery", 5),
	S("Hand Crossbow", "HandCrossbow", "Common", "Default"),
	S("Repeater", "Repeater", "Common", "Default"),
	S("Heavy Crossbow", "HeavyCrossbow", "Common", "Default"),
	-- THROWN
	S("Throwing Knives", "Thrown", "Common", "Default"),
	S("Twin Daggers", "Thrown", "Rare", "Crate"),
	S("Throwing Axes", "ThrowingAxes", "Common", "Default"),
	S("Javelin", "Javelin", "Common", "Default"),
	-- SHIELDS
	S("Round Shield", "Shield", "Common", "Default"),
	S("Kite Shield", "Shield", "Uncommon", "Crate"),
	S("Heater Shield", "Shield", "Uncommon", "Crate"),
	S("Oval Shield", "Shield", "Rare", "Crate"),
	S("Hex Shield", "Shield", "Rare", "Crate"),
	S("Horned Shield", "Shield", "Epic", "Crate"),
	S("Spiked Shield", "Shield", "Epic", "Mastery", 5),
	S("Buckler", "Buckler", "Common", "Default"),
	S("Tower Shield", "TowerShield", "Common", "Default"),
	S("Crest Shield", "TowerShield", "Epic", "Crate"),
} :: { Skin }

export type Pack = { key: string, name: string, productId: number, price: number, swords: { string }, coins: number?, gems: number?, blurb: string }
-- price = the suggested Robux price shown until the real product exists (the product's own price wins then)
Swords.Packs = {
	{ key = "Starter", name = "STARTER PACK", productId = 3734574025, price = 99, swords = { "Ember Fang", "Ash Blade", "Silver Needle" }, coins = 1500, gems = 100, blurb = "3 swords, 1,500 coins, 100 gems" },
	{ key = "Ocean", name = "OCEAN PACK", productId = 3734574198, price = 399, swords = { "Kraken Harpoon", "Sawshark", "Living Coral", "Shipwreckers Anchor" }, blurb = "4 sea swords" },
	{ key = "Clockwork", name = "CLOCKWORK PACK", productId = 3734574266, price = 249, swords = { "Clockmaker", "Hourglass", "Clock Needle" }, blurb = "3 clockwork swords" },
	{ key = "Inferno", name = "INFERNO PACK", productId = 3734574320, price = 299, swords = { "Eternal Flame", "Black Candle", "Magma Scale" }, blurb = "3 fire swords" },
	{ key = "Bone", name = "BONE PACK", productId = 3734574380, price = 349, swords = { "Spine", "Bonebreaker", "Dragon Tooth", "Jaw" }, blurb = "4 bone swords" },
} :: { Pack }

Swords.MasteryBoostPerLevel = 0.01 -- +1% damage and attack speed per mastery level above 1
Swords.MasteryBoostMax = 0.10

local byName: { [string]: Skin } = {}
local byType: { [string]: SwordType } = {}
for _, s in Swords.Skins do byName[s.name] = s end
for _, t in Swords.Types do byType[t.key] = t end
for _, p in Swords.Packs do
	for _, n in p.swords do
		local s = byName[n]
		if s then s.pack = p.key end
	end
end

function Swords.Skin(name: string): Skin?
	return byName[name]
end

function Swords.Type(key: string): SwordType?
	return byType[key]
end

-- The type key for a name shown on screen ("HAND CROSSBOW" -> "HandCrossbow", "KNIVES" -> "Thrown"), or nil.
function Swords.KeyFromName(text: string): string?
	local upper = text:upper()
	for _, t in Swords.Types do
		if t.name == upper or t.key:upper() == upper then return t.key end
	end
	return nil
end

-- True for every weapon type that has skins (since the MLS Library pass: all of them, shields too).
function Swords.IsSword(weaponType: string): boolean
	return byType[weaponType] ~= nil
end

-- The skin model a fighter shows for a type: the chosen skin when it fits the type, else the type's default.
function Swords.SkinOrDefault(typeKey: string, chosen: any): Skin?
	local s = if type(chosen) == "string" then byName[chosen] else nil
	if s and s.type == typeKey then return s end
	local t = byType[typeKey]
	return if t then byName[t.default] else nil
end

function Swords.SkinsOf(typeKey: string): { Skin }
	local list = {}
	for _, s in Swords.Skins do
		if s.type == typeKey then table.insert(list, s) end
	end
	return list
end

function Swords.RarityIndex(rarity: string): number
	return table.find(Swords.Rarities, rarity) or 1
end

-- The stat boost a mastery level gives (1 = none).
function Swords.MasteryBoost(level: number): number
	return 1 + math.clamp((level - 1) * Swords.MasteryBoostPerLevel, 0, Swords.MasteryBoostMax)
end

return Swords
