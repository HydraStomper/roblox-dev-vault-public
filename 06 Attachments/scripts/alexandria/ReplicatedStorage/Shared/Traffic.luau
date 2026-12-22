--!strict
-- Traffic (shared): where every traffic car is at a given server time. TrafficService (server) builds the lanes from
-- the slice's road pieces and publishes them, with the car list, as attributes of ReplicatedStorage.TrafficData. Both
-- sides decode them and call Traffic.pose(lanes, car, workspace:GetServerTimeNow()), so every player and the server
-- see the same traffic without any positions being sent. Cars never stop: a lane is a loop from one tunnel to the
-- other, and the jump back happens inside the dark tunnels.
export type Lane = { points: { Vector3 }, cum: { number }, length: number }
export type Car = { model: string, lane: number, offset: number, speed: number }

local Traffic = {}

function Traffic.encodeLane(points: { Vector3 }): string
	local parts = table.create(#points)
	for i, p in points do parts[i] = string.format("%.2f,%.2f,%.2f", p.X, p.Y, p.Z) end
	return table.concat(parts, ";")
end

function Traffic.decodeLane(s: string): Lane
	local points: { Vector3 } = {}
	for x, y, z in string.gmatch(s, "([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)") do
		table.insert(points, Vector3.new(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number))
	end
	local cum = { 0 }
	for i = 2, #points do cum[i] = cum[i - 1] + (points[i] - points[i - 1]).Magnitude end
	return { points = points, cum = cum, length = cum[#cum] }
end

function Traffic.encodeCars(cars: { Car }): string
	local parts = table.create(#cars)
	for i, c in cars do parts[i] = string.format("%s:%d:%.2f:%.2f", c.model, c.lane, c.offset, c.speed) end
	return table.concat(parts, ";")
end

function Traffic.decodeCars(s: string): { Car }
	local cars: { Car } = {}
	for model, lane, offset, speed in string.gmatch(s, "(%w+):(%d+):([%d%.]+):([%d%.]+)") do
		table.insert(cars, { model = model, lane = tonumber(lane) :: number, offset = tonumber(offset) :: number, speed = tonumber(speed) :: number })
	end
	return cars
end

-- reads ReplicatedStorage.TrafficData (waits for it on a client); nil when the server has not published traffic
function Traffic.load(folder: Instance?): ({ Lane }?, { Car }?)
	if not folder then return nil, nil end
	local lanes: { Lane } = {}
	local i = 1
	while true do
		local s = folder:GetAttribute("Lane" .. i)
		if typeof(s) ~= "string" then break end
		lanes[i] = Traffic.decodeLane(s)
		i += 1
	end
	local cs = folder:GetAttribute("Cars")
	if #lanes == 0 or typeof(cs) ~= "string" then return nil, nil end
	return lanes, Traffic.decodeCars(cs)
end

-- the car's pivot at server time t: on the road, facing the way it drives
function Traffic.pose(lanes: { Lane }, car: Car, t: number): CFrame
	local lane = lanes[car.lane]
	local s = (car.offset + car.speed * t) % lane.length
	local lo, hi = 1, #lane.cum
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if lane.cum[mid] <= s then lo = mid else hi = mid end
	end
	local a, b = lane.points[lo], lane.points[hi]
	local seg = lane.cum[hi] - lane.cum[lo]
	local pos = a:Lerp(b, if seg > 0 then (s - lane.cum[lo]) / seg else 0)
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	if dir.Magnitude < 1e-3 then dir = Vector3.new(1, 0, 0) end
	return CFrame.lookAt(pos, pos + dir)
end

return Traffic
