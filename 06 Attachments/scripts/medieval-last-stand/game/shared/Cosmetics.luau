--!strict
-- Cosmetics: the shop's catalogue and numbers (coins and earned gems only; nothing here makes anyone stronger).
--   Armor: the Locker looks. Crate armor drops from crates; earned armor unlocks by itself (Wins / Level / Top3).
--   Crates: price in coins and the chance of each rarity (percent). A rarity with no crate armor pays the jackpot.
--   Spin: the Lucky Spin wheel, in the same order as the wheel's prizes 1..8; one free spin per FreeSpinEvery.
--   Mastery: XP per weapon from knockouts and matches; MasteryNeed[n] is the XP to go from mastery n to n + 1.
local Cosmetics = {}

-- model = the armor set in ReplicatedStorage.WearKit.Armor (made from Workspace.MLS_Library by
-- source-tools/WearBuilder, 2026-11-19): every piece is worn on its own body part (chest, belt, shoulders,
-- forearms, shins, sometimes a helmet). Armor is looks only (GDD: "Armor sets: cosmetic only").
export type Armor = { name: string, rarity: string, earn: string?, need: number?, model: string? }
Cosmetics.Armor = {
	{ name = "Leather", rarity = "Common", model = "Leather" },
	{ name = "Scout", rarity = "Uncommon", model = "Scout" },
	{ name = "Guard", rarity = "Rare", model = "Medium" },
	{ name = "Knight", rarity = "Epic", model = "Heavy" },
	{ name = "King", rarity = "Legendary", earn = "Wins", need = 10, model = "Royal" },
	{ name = "Ranger", rarity = "Rare", earn = "Level", need = 20, model = "Light" },
	{ name = "Dragon", rarity = "Epic", earn = "Top3", need = 5, model = "Dragon" },
	{ name = "Monk", rarity = "Uncommon", model = "Monk" },
	-- MLS Library pass: four more sets (Warlord is the first Legendary armor in the crates)
	{ name = "Norse", rarity = "Uncommon", model = "Norse" },
	{ name = "Lamellar", rarity = "Rare", model = "Lamellar" },
	{ name = "Crusader", rarity = "Epic", model = "Crusader" },
	{ name = "Warlord", rarity = "Legendary", model = "Warlord" },
} :: { Armor }

-- Extras (looks only): worn on top of any armor, one per slot. Head replaces the armor's own helmet.
--   earn: Crate (crates), Level n, Wins n, Top3 n. model = the piece in ReplicatedStorage.WearKit.Extras.
export type Extra = { name: string, slot: string, rarity: string, earn: string, need: number?, model: string }
Cosmetics.Extras = {
	{ name = "Open Helm", slot = "Head", rarity = "Rare", earn = "Crate", model = "HelmetOpen" },
	{ name = "Winged Helm", slot = "Head", rarity = "Epic", earn = "Level", need = 25, model = "HelmetWinged" },
	{ name = "Cape", slot = "Back", rarity = "Rare", earn = "Wins", need = 25, model = "Cape" },
	{ name = "Back Banner", slot = "Back", rarity = "Epic", earn = "Top3", need = 10, model = "BackBanner" },
	{ name = "Utility Belt", slot = "Waist", rarity = "Uncommon", earn = "Level", need = 15, model = "UtilityBelt" },
} :: { Extra }
Cosmetics.ExtraSlots = { "Head", "Back", "Waist" }

function Cosmetics.ExtraByName(name: string): Extra?
	for _, e in Cosmetics.Extras do
		if e.name == name then return e end
	end
	return nil
end

Cosmetics.Rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" } -- Mythic: sword mastery rewards only, never in crates

-- (2026-11-20, owner: gems are hard to get, a lot of grinding) every crate costs a lot of coins OR a few gems; the
-- player picks. Gems only come from matches (1), top 3 (5), wins (15), the spin and the daily reward.
export type Crate = { name: string, price: number, gems: number, rates: { [string]: number } }
Cosmetics.Crates = {
	{ name = "Wood Crate", price = 150, gems = 15, rates = { Common = 70, Uncommon = 22, Rare = 6, Epic = 1.8, Legendary = 0.2 } },
	{ name = "Knight Crate", price = 400, gems = 40, rates = { Common = 55, Uncommon = 27, Rare = 12, Epic = 5, Legendary = 1 } },
	{ name = "Royal Crate", price = 1000, gems = 100, rates = { Common = 30, Uncommon = 30, Rare = 22, Epic = 13, Legendary = 5 } },
} :: { Crate }
Cosmetics.Jackpot = 1000 -- coins for a Legendary roll that finds nothing new
Cosmetics.DuplicateRefund = 0.5 -- part of the crate price paid back for armor you already own

export type Prize = { kind: string, amount: number?, weight: number, label: string }
-- gems: about 2 per match on average in a full server, so a paid spin every ~13 matches plus the free daily one
Cosmetics.SpinCost = 30 -- gems
Cosmetics.FreeSpinEvery = 24 * 60 * 60
Cosmetics.Spin = {
	{ kind = "Coins", amount = 500, weight = 5, label = "500" },
	{ kind = "Gems", amount = 10, weight = 8, label = "10" },
	{ kind = "Armor", weight = 6, label = "ARMOR" },
	{ kind = "Coins", amount = 100, weight = 26, label = "100" },
	{ kind = "Coins", amount = 300, weight = 10, label = "300" },
	{ kind = "Gems", amount = 3, weight = 20, label = "3" },
	{ kind = "Crate", weight = 5, label = "CRATE" },
	{ kind = "Coins", amount = 250, weight = 20, label = "250" },
} :: { Prize }

Cosmetics.GemsForMatch = 1
-- DAILY REWARD (2026-11-20): a 7-day streak, one claim a day (DailyEvery after the last claim); missing a day
-- (DailyMiss without a claim) starts again at day 1; after day 7 it loops.
-- (2026-11-21, owner) Two weapon skins only the daily reward gives: day 2 a plain one (Rust Fang), day 7 a legendary
-- one (Solar) (Swords source "Daily"). Owning it already (the second time round the streak) gives coins instead.
-- The Knight Crate moved to day 6.
export type Daily = { kind: string, amount: number?, crate: number?, skin: string?, instead: number?, label: string }
Cosmetics.DailyEvery = 20 * 60 * 60
Cosmetics.DailyMiss = 48 * 60 * 60
Cosmetics.Daily = {
	{ kind = "Coins", amount = 100, label = "100" },
	{ kind = "Skin", skin = "Rust Fang", instead = 150, label = "RUST FANG" },
	{ kind = "Gems", amount = 3, label = "3" },
	{ kind = "Coins", amount = 250, label = "250" },
	{ kind = "Gems", amount = 5, label = "5" },
	{ kind = "Crate", crate = 2, label = "KNIGHT CRATE" },
	{ kind = "Skin", skin = "Solar", instead = 600, label = "SOLAR" },
} :: { Daily }
Cosmetics.GemsForWin = 15
Cosmetics.GemsForTop3 = 5

Cosmetics.MasteryWeapons = { "Sword", "Katana", "Rapier", "Cleaver", "Greatsword", "Scythe", "Axe", "Spear", "Mace", "Dagger",
	"Halberd", "Pike", "Hammer", "Staff", "Shield", "Buckler", "TowerShield", "Bow", "Longbow", "Crossbow", "HandCrossbow", "Repeater",
	"Thrown", "ThrowingAxes", "Javelin" }
Cosmetics.MasteryNeed = { 250, 500, 800, 1000, 1250, 1500, 1800, 2100, 2400, 2800 }
Cosmetics.MasteryForKnockout = 40
Cosmetics.MasteryForMatch = 10

-- Mastery level, XP into it and XP it needs (the top level keeps the last need).
function Cosmetics.MasteryFor(xp: number): (number, number, number)
	local level = 1
	for _, need in Cosmetics.MasteryNeed do
		if xp < need then return level, xp, need end
		xp -= need
		level += 1
	end
	local last = Cosmetics.MasteryNeed[#Cosmetics.MasteryNeed]
	return level, math.min(xp, last), last
end

function Cosmetics.ArmorByName(name: string): Armor?
	for _, a in Cosmetics.Armor do
		if a.name == name then return a end
	end
	return nil
end

-- ROBUX (2026-11-22): passes and developer products made in Creator Hub (universe 10777120208), managed (regional)
-- pricing on. Sword packs live in Swords.Packs. Prices shown in the UI are the base prices.
Cosmetics.Robux = {
	VipPass = 2096725890, -- 299: free gems every day, the VIP title (gold)
	CoinsPass = 2097287725, -- 199: double coins from every match (coins only, no power)
	VipDailyGems = 25,
	-- Lucky Spins: product id -> spins; Lucky1x/15x/30x buttons in that order
	Spins = { [3734573279] = 1, [3734573483] = 15, [3734573607] = 30 } :: { [number]: number },
	SpinButtons = { Lucky1xButton = 3734573279, Lucky15xButton = 3734573483, Lucky30xButton = 3734573607 } :: { [string]: number },
	-- gem packs: product id -> gems; GemPack1..4 buttons in that order
	Gems = { [3734573658] = 100, [3734573859] = 550, [3734573914] = 1200, [3734573977] = 3000 } :: { [number]: number },
	GemButtons = { GemPack1Button = 3734573658, GemPack2Button = 3734573859, GemPack3Button = 3734573914, GemPack4Button = 3734573977 } :: { [string]: number },
}
-- a lucky spin has better odds for the rare prizes ("Better odds for rare cosmetics"): these kinds weigh this much more
Cosmetics.LuckyBoost = { Armor = 3, Crate = 3 } :: { [string]: number }

return Cosmetics
