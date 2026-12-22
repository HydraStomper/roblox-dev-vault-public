--!strict
-- CityPaints (edit-time data for BuildDistrict): the colours a placed building copy may take for each recolourable
-- look (the default looks wallA, wallB, shutterA, awnA, signA, shopA, domeA from ImportCityKit), invented shop and
-- tower names for the blank sign boards, and the optional parts a copy may leave out. Generated from
-- alexandria_buildings.py (PAINTS, SIGNS, TOWER_SIGNS, OPTIONAL); Studio colour = Blender colour ^ (1/1.6), as ImportCityKit.
local CityPaints = {}

CityPaints.PAINTS = {
	-- 2026-11-14: faded Alexandria tones replace the candy ones (old: 232,181,81  235,165,144  165,204,229  169,222,193  208,130,93)
	wallA = { { 244, 229, 193 }, { 218, 180, 110 }, { 216, 176, 156 }, { 182, 193, 198 }, { 211, 185, 144 }, { 198, 204, 184 }, { 239, 235, 225 }, { 196, 140, 108 } },
	wallB = { { 189, 191, 193 }, { 218, 197, 165 }, { 235, 235, 232 } },
	shutterA = { { 52, 112, 110 }, { 70, 104, 74 }, { 130, 87, 53 }, { 66, 96, 128 }, { 175, 179, 177 } },
	awnA = { { 186, 64, 52 }, { 52, 128, 84 }, { 58, 100, 160 }, { 222, 132, 52 }, { 226, 178, 60 } },
	signA = { { 28, 44, 87 }, { 189, 39, 34 }, { 28, 120, 68 }, { 0, 130, 139 }, { 34, 34, 37 } },
	shopA = { { 186, 64, 52 }, { 52, 128, 84 }, { 58, 100, 160 }, { 222, 132, 52 }, { 40, 112, 118 }, { 226, 178, 60 } },
	domeA = { { 53, 144, 115 }, { 181, 115, 60 }, { 92, 150, 138 }, { 148, 155, 165 }, { 230, 185, 60 } },
} :: { [string]: { { number } } }
-- B03 towers paint their walls from wallB; B01, B02, B04 and B05 from wallA
CityPaints.SIGNS = { "SEA BREEZE JUICE", "KOSHERI CORNER", "LUCKY PHONE SHOP", "UNCLE SAMI SWEETS", "CORNICHE BAKERY", "PHARAOH TOYS", "BLUE WAVE FISH", "SUNNY MANGO", "TRAM STOP SNACKS", "LIGHTHOUSE BOOKS", "GOLDEN FALAFEL", "HAPPY KITE SHOP", "NILE ICE CREAM", "TAXI TEA HOUSE", "PEARL BARBER", "STAR SPICE MARKET" }
CityPaints.TOWER_SIGNS = { "SEA VIEW TOWER", "BLUE BAY OFFICES", "CORNICHE HOTEL", "PEARL TOWER" }
CityPaints.HOTEL_SIGNS = { "SEASIDE PALACE HOTEL", "GRAND LIGHTHOUSE HOTEL", "PEARL OF THE SEA HOTEL" }
CityPaints.OPTIONAL = {
	B01 = { "Balcony", "BalconyRail", "WashLine", "Wash", "AC", "Dish", "Tank", "TankStand" },
	B02 = { "Balcony", "BalconyRail", "Awning", "AC", "Dish", "Shed", "ShedRoof", "ShedDoor" },
	B03 = { "Shades", "Canopy", "CanopyEdge", "CanopyPosts", "AC", "Dish", "Antenna", "Beacon" },
	B04 = { "Balcony", "BalconyRail", "Awning", "AwningPosts", "Canopy", "Flags", "FlagPoles", "AC" },
	B05 = { "Balcony", "BalconyRail", "AC" },
	B06 = { "Crenels", "CourtWall", "CourtCap" },
	B07 = {  },
} :: { [string]: { string } }

return CityPaints
