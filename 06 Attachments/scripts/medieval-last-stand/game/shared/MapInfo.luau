--!strict
-- MapInfo: where things are on the map. Reads the attributes on Workspace.Map (Origin, Half, CenterRadius),
-- so code never repeats the layout numbers. The map is the Map V1 arena (2026-11-18): a meadow ring of
-- 24 spawn pads around the centre horn, inside a forest; Half covers the forest, CenterRadius the horn area.
local MapInfo = {}

export type Zone = "NE" | "NW" | "SE" | "SW" | "Center"

MapInfo.Quadrants = { "NE", "NW", "SE", "SW" }
MapInfo.Names = { NE = "North-East", NW = "North-West", SE = "South-East", SW = "South-West", Center = "Middle", All = "Everything" } :: { [string]: string }
-- which way each quadrant lies from the centre (x, z); north is -Z
MapInfo.Signs = {
	NE = Vector2.new(1, -1), NW = Vector2.new(-1, -1), SE = Vector2.new(1, 1), SW = Vector2.new(-1, 1),
} :: { [string]: Vector2 }

local map: Model? = nil
local origin = Vector3.zero
local half = 220
local centerRadius = 56

local function load(): Model
	if map then return map end
	local m = workspace:WaitForChild("Map", 60)
	assert(m and m:IsA("Model"), "[MapInfo] Workspace.Map is missing (the Map V1 arena)")
	origin = (m:GetAttribute("Origin") :: Vector3?) or origin
	half = (m:GetAttribute("Half") :: number?) or half
	centerRadius = (m:GetAttribute("CenterRadius") :: number?) or centerRadius
	map = m
	return m
end

function MapInfo.Map(): Model return load() end
function MapInfo.Origin(): Vector3 load(); return origin end
function MapInfo.Half(): number load(); return half end
function MapInfo.CenterRadius(): number load(); return centerRadius end

-- The zone a position is in, and its flat distance from the centre.
function MapInfo.ZoneAt(position: Vector3): (Zone, number)
	load()
	local dx, dz = position.X - origin.X, position.Z - origin.Z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance <= centerRadius then return "Center", distance end
	if dx >= 0 then
		return if dz < 0 then "NE" else "SE", distance
	end
	return if dz < 0 then "NW" else "SW", distance
end

-- Middle of a quadrant, on the ground.
function MapInfo.QuadrantCenter(quadrant: string): Vector3
	load()
	local s = MapInfo.Signs[quadrant]
	return origin + Vector3.new(s.X * half / 2, 0, s.Y * half / 2)
end

return MapInfo
