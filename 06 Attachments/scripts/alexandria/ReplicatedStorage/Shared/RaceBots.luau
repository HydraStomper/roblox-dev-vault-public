--!strict
-- RaceBots (shared, Racing): the computer racers' circuit and speed profile. The server and every client run this
-- same maths, so a bot is only a distance along its path (the server sends a small progress snapshot twice a second,
-- never positions). A bot is NOT a physics car: it is drawn anchored on the path, so it can never crash or flip.
-- The path is the racing circuit seen from the road pieces: city side east to the far U-turn, back west along the sea
-- side, the near U-turn, and the city side again to the start line. s = 0 is the start line; s counts studs driven.
local RaceBots = {}
RaceBots.LAPS = 3
RaceBots.TOP_SPEED = 190 -- studs per second: the Supercar's top speed (VehicleConfig); a 100 % bot drives this fast on a straight
RaceBots.TURN_SLOW = 0.45 -- speed factor in the middle of a U-turn
RaceBots.TURN_EASE = 90 -- studs before and after a U-turn over which a bot slows down and speeds up again
local ARC = 12 -- straight pieces a U-turn semicircle is cut into

export type Path = { pts: { Vector3 }, cum: { number }, length: number, turns: { { number } }, base: number }

-- the vertices of one lap at a lane offset (studs from the road centre, + is the city side), and the vertex numbers
-- where the two U-turns begin and end { farStart, farEnd, nearStart, nearEnd }
function RaceBots.circuit(piece: (number) -> CFrame, lane: number, startP: number, farP: number, nearP: number): ({ Vector3 }, { number })
	local pts: { Vector3 } = {}
	local function at(i: number, x: number, z: number): Vector3
		return (piece(i) * CFrame.new(x, 0, z)).Position
	end
	for i = startP, farP do table.insert(pts, at(i, lane, 0)) end
	local turn = { #pts }
	for k = 1, ARC do
		local a = math.pi * k / ARC
		table.insert(pts, at(farP, lane * math.cos(a), -lane * math.sin(a)))
	end
	table.insert(turn, #pts)
	for i = farP - 1, nearP + 1, -1 do table.insert(pts, at(i, -lane, 0)) end
	table.insert(pts, at(nearP, -lane, 0))
	table.insert(turn, #pts)
	for k = 1, ARC do
		local a = math.pi * k / ARC
		table.insert(pts, at(nearP, -lane * math.cos(a), lane * math.sin(a)))
	end
	table.insert(turn, #pts)
	for i = nearP + 1, startP - 1 do table.insert(pts, at(i, lane, 0)) end
	return pts, turn
end

-- speed factor along the path: 1 on the straights, TURN_SLOW in the middle of a U-turn
function RaceBots.factor(path: Path, s: number): number
	s %= path.length
	local d = math.huge
	for _, t in path.turns do
		if s >= t[1] and s <= t[2] then
			d = 0
			break
		end
		d = math.min(d, math.abs(s - t[1]), math.abs(s - t[2]))
	end
	return RaceBots.TURN_SLOW + (1 - RaceBots.TURN_SLOW) * math.min(1, d / RaceBots.TURN_EASE)
end

-- path from the vertices; base = studs per second of a 100 % bot on a straight
function RaceBots.make(pts: { Vector3 }, turn: { number }): Path
	local cum = { 0 }
	for i = 2, #pts do cum[i] = cum[i - 1] + (pts[i] - pts[i - 1]).Magnitude end
	local length = cum[#pts] + (pts[1] - pts[#pts]).Magnitude
	local turns = {}
	for i = 1, #turn - 1, 2 do table.insert(turns, { cum[turn[i]], cum[turn[i + 1]] }) end -- pairs: start, end of a slow bend
	local path: Path = { pts = pts, cum = cum, length = length, base = 0, turns = turns }
	path.base = RaceBots.TOP_SPEED
	return path
end

local function point(path: Path, s: number): Vector3
	s %= path.length
	local lo, hi = 1, #path.pts
	while lo < hi do
		local mid = (lo + hi + 1) // 2
		if path.cum[mid] <= s then lo = mid else hi = mid - 1 end
	end
	local a = path.pts[lo]
	local b = path.pts[lo % #path.pts + 1]
	local len = (b - a).Magnitude
	return a:Lerp(b, if len > 1e-3 then (s - path.cum[lo]) / len else 0)
end

-- where a bot at distance s stands (road height) and which way it faces; sway = sideways wobble in studs
function RaceBots.pose(path: Path, s: number, sway: number): CFrame
	local d = point(path, s + 4) - point(path, s - 4)
	local dir = Vector3.new(d.X, 0, d.Z).Unit
	local pos = point(path, s) + Vector3.new(-dir.Z, 0, dir.X) * sway
	return CFrame.lookAt(pos, pos + dir)
end

-- distance along the path of the point nearest to pos, looking only 250 studs either side of near
function RaceBots.project(path: Path, pos: Vector3, near: number): number
	local n = #path.pts
	local best, bestD = near % path.length, math.huge
	for i = 1, n do
		local a, b = path.pts[i], path.pts[i % n + 1]
		local c = path.cum[i]
		local seg = (if i < n then path.cum[i + 1] else path.length) - c
		local diff = (c + seg / 2 - near) % path.length
		if diff > path.length / 2 then diff -= path.length end
		if math.abs(diff) <= 250 then
			local ab = b - a
			local t = math.clamp((pos - a):Dot(ab) / math.max(ab:Dot(ab), 1e-3), 0, 1)
			local d = (a + ab * t - pos).Magnitude
			if d < bestD then
				bestD = d
				best = c + t * seg
			end
		end
	end
	return best
end

return RaceBots
