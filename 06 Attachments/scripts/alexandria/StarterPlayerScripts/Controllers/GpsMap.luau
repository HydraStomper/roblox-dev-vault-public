--!strict
-- GpsMap (client helper, Free Roam; no Start, TaxiController owns it): the round minimap in the corner and its GPS.
-- Draws Shared.CityMapData (the same baked roads as the full city map), north up, centred on the player. It is a
-- CanvasGroup: the only container that clips rotated road pieces and rounds the corners.
-- GPS: the shortest way along the baked roads to the goal. The road pieces on it turn yellow, and update() returns
-- the point to steer at (a little way ahead), so the HUD arrow follows the streets instead of pointing through houses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SPAN = 520 -- studs across the minimap
local AHEAD = 150 -- the arrow aims at the first road piece on the route at least this many studs away
local SEA = Color3.fromRGB(40, 110, 170)
local LAND = Color3.fromRGB(226, 208, 168)
local ROAD = Color3.fromRGB(70, 72, 80)
local ROUTE = Color3.fromRGB(255, 205, 40)
local BLK = Color3.fromRGB(20, 20, 24)

-- a road piece as a line (a to b) with a width; links = the pieces it touches
type Node = { x: number, z: number, ax: number, az: number, bx: number, bz: number, w: number, frame: Frame, links: { number } }

local GpsMap = {}
GpsMap.__index = GpsMap

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do (o :: any)[k] = v end
	if parent then o.Parent = parent end
	return o
end

-- distance from point p to the line a-b (flat)
local function segDist(px: number, pz: number, n: Node): number
	local dx, dz = n.bx - n.ax, n.bz - n.az
	local len2 = dx * dx + dz * dz
	local t = if len2 > 0 then math.clamp(((px - n.ax) * dx + (pz - n.az) * dz) / len2, 0, 1) else 0
	local cx, cz = n.ax + dx * t - px, n.az + dz * t - pz
	return math.sqrt(cx * cx + cz * cz)
end

local function gap(a: Node, b: Node): number
	return math.min(segDist(a.ax, a.az, b), segDist(a.bx, a.bz, b), segDist(a.x, a.z, b),
		segDist(b.ax, b.az, a), segDist(b.bx, b.bz, a), segDist(b.x, b.z, a))
end

function GpsMap.new(holder: GuiObject)
	local data = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CityMapData")) :: any
	local b = data.bounds :: { number }
	local group = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = SEA }, holder)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, group)
	new("UIStroke", { Color = ROUTE, Thickness = 3 }, group)
	local canvas = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(b[3] - b[1], b[4] - b[2]) }, group)
	local scale = new("UIScale", {}, canvas)
	local function rect(r: { number }, color: Color3, z: number): Frame
		return new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(r[1] - b[1], r[2] - b[2]),
			Size = UDim2.fromOffset(r[4], r[3]), Rotation = r[5], BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z }, canvas)
	end
	for _, r in data.land do rect(r, LAND, 1) end
	local nodes: { Node } = {}
	for _, r in data.roads do
		local f = rect(r, ROAD, 2)
		local long, wide = math.max(r[3], r[4]), math.min(r[3], r[4])
		if wide >= 20 then -- thinner pieces are lines and medians, not somewhere to drive
			local th = math.rad(r[5])
			local dx, dz = if r[3] >= r[4] then -math.sin(th) else math.cos(th), if r[3] >= r[4] then math.cos(th) else math.sin(th)
			local h = long / 2
			table.insert(nodes, { x = r[1], z = r[2], ax = r[1] - dx * h, az = r[2] - dz * h, bx = r[1] + dx * h, bz = r[2] + dz * h,
				w = wide, frame = f, links = {} })
		end
	end
	-- which pieces touch (once, off the first frame)
	task.spawn(function()
		for i = 1, #nodes do
			local a = nodes[i]
			for j = i + 1, #nodes do
				local c = nodes[j]
				if math.abs(a.x - c.x) < 200 and math.abs(a.z - c.z) < 200 and gap(a, c) < (a.w + c.w) / 2 + 6 then
					table.insert(a.links, j)
					table.insert(c.links, i)
				end
			end
			if i % 60 == 0 then task.wait() end
		end
	end)
	-- over the map: the goal dot (held on the rim when far) and you, an arrow in the middle
	local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.13, 0.13), BackgroundColor3 = ROUTE, Visible = false, ZIndex = 3 }, holder)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, dot)
	new("UIStroke", { Color = BLK, Thickness = 2 }, dot)
	local me = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.24, 0.24),
		BackgroundTransparency = 1, Text = "▲", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), ZIndex = 4 }, holder)
	new("UIStroke", { Color = BLK, Thickness = 2 }, me)
	return setmetatable({ b = b, holder = holder, canvas = canvas, scale = scale, nodes = nodes, dot = dot, me = me,
		path = {} :: { number }, lit = {} :: { Frame }, goal = nil :: Vector3?, routed = 0, drawn = 0 }, GpsMap)
end

local function nearest(nodes: { Node }, x: number, z: number): number
	local best, bd = 0, math.huge
	for i, n in nodes do
		if math.abs(n.x - x) < bd + 100 then
			local d = segDist(x, z, n)
			if d < bd then best, bd = i, d end
		end
	end
	return best
end

-- shortest way from piece `from` to piece `to`, as piece numbers from the goal's end back to the start's
-- shortcut: plain Dijkstra with a scan for the next piece (about 480 pieces, a few ms); a heap if the map grows a lot
local function route(nodes: { Node }, from: number, to: number): { number }
	local dist: { [number]: number }, prev: { [number]: number }, done: { [number]: boolean } = { [from] = 0 }, {}, {}
	while true do
		local u, ud = 0, math.huge
		for i, d in dist do
			if not done[i] and d < ud then u, ud = i, d end
		end
		if u == 0 then return {} end
		if u == to then break end
		done[u] = true
		local a = nodes[u]
		for _, v in a.links do
			local c = nodes[v]
			local nd = ud + math.sqrt((a.x - c.x) ^ 2 + (a.z - c.z) ^ 2)
			if nd < (dist[v] or math.huge) then dist[v] = nd; prev[v] = u end
		end
	end
	local path = { to }
	while path[#path] ~= from do table.insert(path, prev[path[#path]]) end
	return path
end

-- every frame. pos = where you are, face = the way you point, goal = where the job wants you (or nil).
-- Returns the point to steer at: along the route, or nil when there is no goal or no road way to it.
function GpsMap.update(self: any, pos: Vector3, face: Vector3, goal: Vector3?): Vector3?
	local nodes = self.nodes :: { Node }
	local now = os.clock()
	local px = (self.holder :: GuiObject).AbsoluteSize.X
	local s = px / SPAN
	if now - self.drawn > 1 / 20 then -- the map itself moves 20 times a second (a CanvasGroup redraws on every change)
		self.drawn = now
		local b = self.b :: { number };
		(self.scale :: UIScale).Scale = s;
		(self.canvas :: Frame).Position = UDim2.fromOffset(px / 2 - (pos.X - b[1]) * s, px / 2 - (pos.Z - b[2]) * s);
		(self.me :: TextLabel).Rotation = math.deg(math.atan2(face.X, -face.Z))
	end
	local dot = self.dot :: Frame
	if not goal then
		dot.Visible = false
		if self.goal then
			for _, f in self.lit :: { Frame } do f.BackgroundColor3 = ROAD; f.ZIndex = 2 end
			self.lit = {}; self.path = {}; self.goal = nil
		end
		return nil
	end
	local dx, dz = (goal.X - pos.X) / SPAN, (goal.Z - pos.Z) / SPAN
	local r = math.sqrt(dx * dx + dz * dz)
	if r > 0.44 then dx, dz = dx / r * 0.44, dz / r * 0.44 end
	dot.Visible = true
	dot.Position = UDim2.fromScale(0.5 + dx, 0.5 + dz)
	-- a new goal, or 2 seconds on: work the route out again from where you are now
	if goal ~= self.goal or now - self.routed > 2 then
		self.goal = goal; self.routed = now
		for _, f in self.lit :: { Frame } do f.BackgroundColor3 = ROAD; f.ZIndex = 2 end
		local from, to = nearest(nodes, pos.X, pos.Z), nearest(nodes, goal.X, goal.Z)
		local path = if from > 0 and to > 0 then route(nodes, from, to) else {}
		local lit = {}
		for _, i in path do
			nodes[i].frame.BackgroundColor3 = ROUTE; nodes[i].frame.ZIndex = 3
			table.insert(lit, nodes[i].frame)
		end
		self.path = path; self.lit = lit
	end
	local path = self.path :: { number }
	for i = #path, 1, -1 do -- the path is stored from the goal back to you
		local n = nodes[path[i]]
		if (n.x - pos.X) ^ 2 + (n.z - pos.Z) ^ 2 > AHEAD * AHEAD then return Vector3.new(n.x, pos.Y, n.z) end
	end
	return if #path > 0 then goal else nil
end

return GpsMap
