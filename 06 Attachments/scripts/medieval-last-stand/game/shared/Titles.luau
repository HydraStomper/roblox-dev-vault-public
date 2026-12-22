--!strict
-- Titles (2026-11-20): 38 titles a player earns by playing and wears above their head (Locker > TITLES).
-- Looks only. Each title unlocks by itself when a number reaches `need`:
--   Matches, Kills (knockouts), Wins, Top3, Level, Mastery (the best mastery level on any weapon),
--   Skins (sword skins owned). The same check runs on the server (equipping) and the client (the Locker).
local Config = require(script.Parent.Config)
local Cosmetics = require(script.Parent.Cosmetics)

export type Title = { name: string, rarity: string, stat: string, need: number }

local Titles = {}

local function T(name: string, rarity: string, stat: string, need: number): Title
	return { name = name, rarity = rarity, stat = stat, need = need }
end

Titles.List = {
	-- level
	T("Page", "Common", "Level", 1),
	T("Apprentice", "Common", "Level", 5),
	T("Knight", "Uncommon", "Level", 10),
	T("Baron", "Rare", "Level", 20),
	T("Count", "Rare", "Level", 30),
	T("Duke", "Epic", "Level", 40),
	T("Prince", "Epic", "Level", 50),
	T("High King", "Legendary", "Level", 75),
	-- matches played
	T("Newcomer", "Common", "Matches", 1),
	T("Squire", "Common", "Matches", 5),
	T("Adventurer", "Uncommon", "Matches", 15),
	T("Veteran", "Rare", "Matches", 40),
	T("Old Guard", "Epic", "Matches", 100),
	T("Eternal Knight", "Legendary", "Matches", 250),
	-- knockouts
	T("Brawler", "Common", "Kills", 1),
	T("Fighter", "Uncommon", "Kills", 10),
	T("Warrior", "Rare", "Kills", 50),
	T("Champion", "Epic", "Kills", 150),
	T("Warlord", "Legendary", "Kills", 400),
	T("Legend of the Arena", "Mythic", "Kills", 1000),
	-- wins
	T("Victor", "Uncommon", "Wins", 1),
	T("Survivor", "Rare", "Wins", 5),
	T("Last Knight Standing", "Epic", "Wins", 10),
	T("Unbeaten", "Epic", "Wins", 25),
	T("King of the Hill", "Legendary", "Wins", 50),
	T("Crowned Legend", "Mythic", "Wins", 100),
	-- top 3 finishes
	T("Podium", "Common", "Top3", 1),
	T("Contender", "Uncommon", "Top3", 5),
	T("Elite", "Rare", "Top3", 20),
	T("Hero of the Realm", "Legendary", "Top3", 50),
	-- weapon mastery (best weapon)
	T("Trainee", "Common", "Mastery", 2),
	T("Blade Adept", "Rare", "Mastery", 5),
	T("Weapon Master", "Epic", "Mastery", 8),
	T("Grandmaster", "Legendary", "Mastery", 10),
	-- collection
	T("Collector", "Uncommon", "Skins", 10),
	T("Treasure Hunter", "Rare", "Skins", 25),
	T("Hoarder", "Epic", "Skins", 50),
	T("Royal Armory", "Legendary", "Skins", 100),
	-- (2026-11-22) the VIP pass: player attribute PassVIP = 1
	T("VIP", "Legendary", "VIP", 1),
} :: { Title }

function Titles.ByName(name: string): Title?
	for _, t in Titles.List do
		if t.name == name then return t end
	end
	return nil
end

-- A player's number for a stat, from their attributes.
function Titles.Stat(player: Player, stat: string): number
	local function n(attr: string): number
		local v = player:GetAttribute(attr)
		return if type(v) == "number" then v else 0
	end
	if stat == "Level" then return (Config.LevelFor(n("XP"))) end
	if stat == "VIP" then return n("PassVIP") end
	if stat == "Mastery" then
		local best = 1
		for name, v in player:GetAttributes() do
			if name:match("^Mastery_") and type(v) == "number" then best = math.max(best, (Cosmetics.MasteryFor(v))) end
		end
		return best
	end
	if stat == "Skins" then
		local owned = player:GetAttribute("OwnedSwords")
		local count = 0
		if type(owned) == "string" then
			for _ in owned:gmatch("[^,]+") do count += 1 end
		end
		return count
	end
	return n(stat)
end

function Titles.Has(player: Player, t: Title): boolean
	return Titles.Stat(player, t.stat) >= t.need
end

-- What to do for it, short (lock badges) and long (the Locker note).
function Titles.HowShort(t: Title): string
	if t.stat == "Level" then return "LEVEL " .. t.need end
	if t.stat == "VIP" then return "VIP PASS" end
	if t.stat == "Matches" then return t.need .. " MATCHES" end
	if t.stat == "Kills" then return t.need .. " KNOCKOUTS" end
	if t.stat == "Wins" then return t.need .. (if t.need == 1 then " WIN" else " WINS") end
	if t.stat == "Top3" then return "TOP 3 x" .. t.need end
	if t.stat == "Mastery" then return "MASTERY " .. t.need end
	return t.need .. " SKINS"
end

function Titles.HowLong(t: Title): string
	if t.stat == "Level" then return "Reach level " .. t.need .. "." end
	if t.stat == "VIP" then return "Get the VIP pass in the Shop (PASSES)." end
	if t.stat == "Matches" then return "Play " .. t.need .. (if t.need == 1 then " match." else " matches.") end
	if t.stat == "Kills" then return "Knock out " .. t.need .. (if t.need == 1 then " fighter." else " fighters.") end
	if t.stat == "Wins" then return "Win " .. t.need .. (if t.need == 1 then " match." else " matches.") end
	if t.stat == "Top3" then return "Finish in the top 3 " .. t.need .. " times." end
	if t.stat == "Mastery" then return "Get any weapon to mastery " .. t.need .. "." end
	return "Own " .. t.need .. " sword skins."
end

return Titles
