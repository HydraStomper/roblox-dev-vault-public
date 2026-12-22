--!strict
-- RoadSpec (shared): the sea road's cross-section in studs, across a K01 road piece (x = 0 on the median, + = city side).
-- ONE place for the road width: TrafficService, CheckpointService, RaceService, BikeService (and its controller), TaxiService
-- and the builders in ServerStorage.Tools read these. The meshes themselves (K01, K02, K07, K11, tunnels, bridge) come from
-- the Blender generators alexandria_city_kit.py / alexandria_landmarks*.py, whose constants must match.
-- Widened 2026-11-13 (owner: the sea road is too narrow; +25 percent, 64.8 -> 81 studs). Old values in [brackets]: put them back
-- (and the old templates from ServerStorage.CityKit_Backup_RoadWidth) to reverse it. The map outside the kerbs did not move:
-- the sidewalk and the promenade gave up the width (sidewalk 16 -> 7.9, promenade 22 -> 13.9).
local RoadSpec = {
	KERB = 40.5, -- outer kerb edge [32.4]
	ASPHALT = 39.3, -- road surface edge [31.2]
	MEDIAN = 2.4, -- half width of the median, unchanged
	LANE_INNER = 12.5, -- traffic lane beside the median [10.2]
	LANE_MID = 21, -- the dashed line between the two lanes of a side: the bike lane, the race line [17]
	LANE_OUTER = 29.6, -- the kerb lane (Sea Road Dash's slow third lane) [24]
	GATE_WIDTH = 34, -- a race gate: inner lane line to edge line [26]
	GATE_CENTRE = 21, -- its centre across the road [17]
	SIDEWALK_PIVOT = 44.45, -- K07 pivot, city side (7.9 wide, outer edge 48.4) [40.4]
	SIDEWALK_OUTER = 48.4, -- the building line, unchanged
	PROMENADE_PIVOT = -44.4, -- K02 pivot, sea side (slab -54.4 to -40.5, 13.9 wide), unchanged
	PALM = -47.4, -- palms in the promenade [-37.2]
	BUS_STOP = 40.5, -- the shelter's front, on the city sidewalk [34.4]
	TAXI_STOP = 28, -- where a taxi waits beside the kerb [22]
	TAXI_PASSENGER = 44, -- where a passenger waits on the pavement [38]
	TAXI_STEP_OUT = 42, -- where a passenger steps out [36]
}
return RoadSpec
