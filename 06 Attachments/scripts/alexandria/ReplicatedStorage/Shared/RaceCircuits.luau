--!strict
-- RaceCircuits (shared, Racing): the circuits on the sea road. Server (RaceService) and client (RaceController) read this
-- one list. Every circuit has the same shape as the first one: out east on the city side through two gates, a U-turn
-- through a gap opened in the median at piece `far`, back west on the sea side through the same two gates, a U-turn at
-- piece `near`, and over the start line at piece `start`. Piece numbers are SeaFrontSlice.Road "Index" attributes
-- (1..83; 50..61 are Stanley Bridge). Turn pieces must be plain K01 road (the median is opened there).
-- Order needed: near < start < g[1] < g[2] < far.
-- sky = true: circuit 5, Shared.RainbowRoad, its own road away from the sea road (start/far/near/g unused, 0).
export type Circuit = { id: number, name: string, short: string, about: string, start: number, far: number, near: number, g: { number }, sky: boolean? }

local RaceCircuits: { Circuit } = {
	{ id = 1, name = "CORNICHE", short = "CORNICHE", about = "The classic lap on the west half of the sea road.",
		start = 8, far = 42, near = 3, g = { 20, 36 } },
	{ id = 2, name = "STANLEY BRIDGE", short = "BRIDGE", about = "Short and fast, up and over Stanley Bridge both ways.",
		start = 48, far = 67, near = 45, g = { 56, 63 } },
	{ id = 3, name = "GRAND CORNICHE", short = "GRAND", about = "The whole sea road, end to end. Long laps, top speed.",
		start = 12, far = 82, near = 3, g = { 30, 70 } },
	{ id = 4, name = "EAST SPRINT", short = "SPRINT", about = "A tiny lap at the east end. Two tight U-turns.",
		start = 68, far = 82, near = 65, g = { 72, 78 } },
	{ id = 5, name = "RAINBOW ROAD", short = "RAINBOW", about = "A long rainbow road in the sky. Big drops, tight loops!",
		start = 0, far = 0, near = 0, g = {}, sky = true },
}

for _, c in RaceCircuits do
	assert(c.sky or c.near < c.start and c.start < c.g[1] and c.g[1] < c.g[2] and c.g[2] < c.far, "RaceCircuits: bad order in " .. c.name)
end

return RaceCircuits
