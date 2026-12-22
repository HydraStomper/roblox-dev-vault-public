--!strict
-- TravelSpots (shared, Free Roam): the places TRAVEL on the city map can take a player to. The server (TravelService)
-- turns each into a road piece once at start: the road piece nearest to the anchor (a landmark's Kit id, a sea road piece
-- Index, or a point), searched in `folder` (a Workspace child) or everywhere. The client only shows the names.
export type Spot = { name: string, kit: string?, piece: number?, point: Vector3?, folder: string? }

local TravelSpots: { Spot } = {
	{ name = "FORT", kit = "L01" },
	{ name = "RAML STATION", kit = "L05" },
	{ name = "STANLEY BRIDGE", piece = 46 },
	{ name = "STADIUM", kit = "L15" },
	{ name = "CANAL ROAD", point = Vector3.new(1200, 0, -850), folder = "CanalRoad" },
	{ name = "PALACE GATE", kit = "L19" },
}

return TravelSpots
