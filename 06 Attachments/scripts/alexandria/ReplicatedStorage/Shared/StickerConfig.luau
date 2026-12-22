--!strict
-- StickerConfig (shared): the City sticker book. 40 stickers in four pages, built from TaxiConfig so new vehicles and
-- places join the book by themselves:
--   SPECIAL RIDERS (3): one per special passenger (TaxiService RARE keys)
--   CITY SPOTS (13):    one per drop-off place in TaxiConfig.PLACES (sea road spots and landmarks)
--   GARAGE (20):        one per vehicle sold for coins (pass-only vehicles are left out, so the book stays free)
--   FIRSTS (4):         first fare, first bike run, first race win, first Checkpoint shift
-- MILESTONES: share of the book -> bonus coins.
local TaxiConfig = require(script.Parent.TaxiConfig)

export type Sticker = { id: string, name: string, icon: string, page: string }
local StickerConfig = {
	PAGES = { "SPECIAL RIDERS", "CITY SPOTS", "GARAGE", "FIRSTS" },
	MILESTONES = { { pct = 25, coins = 500 }, { pct = 50, coins = 1500 }, { pct = 100, coins = 5000 } },
	LIST = {} :: { Sticker },
}

local list = StickerConfig.LIST
for _, r in { { "Tourist", "TOURIST", "🗺️" }, { "Wedding", "JUST MARRIED", "💐" }, { "VIP", "VIP", "⭐" } } do
	table.insert(list, { id = "rare:" .. r[1], name = r[2], icon = r[3], page = "SPECIAL RIDERS" })
end
for _, p in TaxiConfig.PLACES do
	table.insert(list, { id = "place:" .. p.name, name = string.upper(p.name), icon = "📍", page = "CITY SPOTS" })
end
for _, t in TaxiConfig.TAXIS do
	if not t.pass then
		table.insert(list, { id = "car:" .. t.id, name = string.upper(t.name), icon = if t.class == "Bikes" then "🏍️" else "🚕", page = "GARAGE" })
	end
end
for _, m in { { "FreeRoam", "FIRST FARE", "🚖" }, { "Bike", "FIRST BIKE RUN", "🌊" }, { "Racing", "FIRST RACE WIN", "🏆" }, { "Checkpoint", "FIRST SHIFT", "👮" } } do
	table.insert(list, { id = "mode:" .. m[1], name = m[2], icon = m[3], page = "FIRSTS" })
end

StickerConfig.BY_ID = {} :: { [string]: Sticker }
for _, s in list do StickerConfig.BY_ID[s.id] = s end

return StickerConfig
