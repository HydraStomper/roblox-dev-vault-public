--!strict
-- Nav (part of BotService, SERVER): walks one bot to a goal without walking into things (owner 2026-11-21).
--   * PathfindingService with a bot-sized agent and terrain costs (keeps off water, rock is slow going), followed
--     waypoint by waypoint, jumping where the path says.
--   * Straight walking only when the goal is close and nothing solid is in the way (a fight, a crate).
--   * Long trips go in legs of LEG studs (very long paths fail or take long on this map).
--   * Re-paths when the goal moves away from where the path leads, at the end of a leg, and when stuck.
--   * Stuck (under 1.2 studs of progress in a second): hop, then re-path, then step aside twice; after that the goal
--     is given up and `failed` tells the brain to pick another.
-- Paths are computed one at a time for all bots (a queue), so a full match of bots never spikes the server.
local PathfindingService = game:GetService("PathfindingService")

local Nav = {}
Nav.__index = Nav

local LEG = 150
local AGENT = {
	AgentRadius = 2, AgentHeight = 5.5, AgentCanJump = true, AgentCanClimb = false, WaypointSpacing = 5,
	Costs = { Water = 25, Rock = 2.5, Slate = 2.5, Basalt = 2.5, CrackedLava = 3, Mud = 1.3 },
}

export type Nav = typeof(setmetatable({} :: {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	goal: Vector3?,
	arrive: number,
	pathGoal: Vector3?,
	waypoints: { PathWaypoint },
	index: number,
	queued: boolean,
	computedAt: number,
	failures: number,
	failed: boolean,
	lastCheck: number,
	lastPos: Vector3,
	stuck: number,
	side: Vector3?,
	sideUntil: number,
	moving: boolean,
}, Nav))

local queue: { Nav } = {}
local working = false
local mapParams = RaycastParams.new()
mapParams.FilterType = Enum.RaycastFilterType.Include
local rng = Random.new()

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- What counts as solid ground and walls: the map and the terrain (set once by BotService).
function Nav.SetWorld(list: { Instance })
	mapParams.FilterDescendantsInstances = list
end

-- The ground under a point (the point itself when nothing is under it).
function Nav.Ground(p: Vector3): Vector3
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 120, p.Z), Vector3.new(0, -400, 0), mapParams)
	return if hit then hit.Position else p
end

-- The ground's material under a point (to keep goals out of water).
function Nav.MaterialAt(p: Vector3): Enum.Material?
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 120, p.Z), Vector3.new(0, -400, 0), mapParams)
	return if hit then hit.Material else nil
end

-- Nothing solid between two points (eyes or chests).
function Nav.Visible(a: Vector3, b: Vector3): boolean
	return workspace:Raycast(a, b - a, mapParams) == nil
end

-- Can a bot standing at `from` (its root) walk straight to `to` (a ground point or a root)? Knee and waist high.
local function clearLine(from: Vector3, to: Vector3): boolean
	local rise = to.Y - (from.Y - 3)
	if rise > 5 or rise < -8 then return false end
	for _, h in { -1.6, 0.4 } do
		local a = from + Vector3.new(0, h, 0)
		local b = Vector3.new(to.X, a.Y, to.Z)
		if workspace:Raycast(a, b - a, mapParams) then return false end
	end
	return true
end

local function pump()
	if working then return end
	working = true
	task.spawn(function()
		while #queue > 0 do
			local nav = table.remove(queue, 1) :: Nav
			nav.queued = false
			if nav.goal and nav.model.Parent then
				local ok, err = pcall(nav._compute, nav)
				if not ok then warn("[BotService.Nav] path failed:", err) end
			end
		end
		working = false
	end)
end

function Nav.new(model: Model, humanoid: Humanoid, root: BasePart): Nav
	return setmetatable({
		model = model, humanoid = humanoid, root = root, goal = nil, arrive = 3, pathGoal = nil, waypoints = {}, index = 1,
		queued = false, computedAt = 0, failures = 0, failed = false, lastCheck = 0, lastPos = root.Position, stuck = 0,
		side = nil, sideUntil = 0, moving = false,
	}, Nav)
end

function Nav._request(self: Nav)
	if self.queued then return end
	self.queued = true
	table.insert(queue, self)
	pump()
end

function Nav._compute(self: Nav)
	local goal = self.goal
	if not goal then return end
	local from = self.root.Position
	local across = flat(goal - from)
	local target = goal
	if across.Magnitude > LEG then target = Nav.Ground(from + across.Unit * LEG) end
	-- after a failed try, aim a little to the side of the goal (the exact spot may be inside something)
	if self.failures > 0 then target += Vector3.new(rng:NextNumber(-10, 10), 0, rng:NextNumber(-10, 10)) end
	local path = PathfindingService:CreatePath(AGENT)
	local ok = pcall(function() path:ComputeAsync(from, target) end)
	self.computedAt = os.clock()
	local now = self.goal
	if not now or (now - goal).Magnitude > 6 then return end -- the goal moved far while this one was computed
	if ok and path.Status == Enum.PathStatus.Success then
		self.waypoints = path:GetWaypoints()
		self.index = math.min(2, #self.waypoints)
		self.pathGoal = goal
		self.failures = 0
	else
		self.waypoints = {}
		self.pathGoal = goal
		self.failures += 1
		if self.failures >= 3 then self.failed = true end
	end
end

-- Head for `goal` (call it every think: a goal that moved a little keeps the path). `arrive`: how close is there.
function Nav.To(self: Nav, goal: Vector3, arrive: number?)
	self.arrive = arrive or 3
	local old = self.goal
	self.goal = goal
	if old and (flat(old - goal)).Magnitude < 0.5 then return end
	if not old or (old - goal).Magnitude > 6 then
		-- a new goal: forget the old trouble
		self.failures = 0
		self.failed = false
		self.stuck = 0
	end
	local pg = self.pathGoal
	local far = (goal - self.root.Position).Magnitude
	if pg == nil or (goal - pg).Magnitude > math.max(8, far * 0.25) then
		if os.clock() - self.computedAt > 0.5 then self:_request() end
	end
end

function Nav.Stop(self: Nav)
	self.goal = nil
	self.pathGoal = nil
	self.waypoints = {}
	self.side = nil
	self.moving = false
	self.stuck = 0
	self.humanoid:MoveTo(self.root.Position)
end

-- Clear a given-up goal (after the brain read `failed`).
function Nav.Reset(self: Nav)
	self.failed = false
	self.failures = 0
	self:Stop()
end

function Nav.Arrived(self: Nav): boolean
	local goal = self.goal
	return goal ~= nil and flat(goal - self.root.Position).Magnitude <= self.arrive
end

-- Step a short sidestep right now (dodging), then carry on to the goal.
function Nav.Sidestep(self: Nav, to: Vector3, seconds: number)
	self.side = to
	self.sideUntil = os.clock() + seconds
	self.humanoid:MoveTo(to)
end

-- Move along (call about ten times a second).
function Nav.Step(self: Nav, now: number)
	local goal = self.goal
	local humanoid = self.humanoid
	local pos = self.root.Position
	if self.side and now < self.sideUntil then
		humanoid:MoveTo(self.side :: Vector3)
		self.moving = true
		return
	end
	self.side = nil
	if not goal then
		self.moving = false
		return
	end
	if flat(goal - pos).Magnitude <= self.arrive then
		if self.moving then humanoid:MoveTo(pos) end
		self.moving = false
		self.stuck = 0
		self.lastCheck = now
		self.lastPos = pos
		return
	end
	self.moving = true
	if flat(goal - pos).Magnitude < 16 and clearLine(pos, goal) then
		humanoid:MoveTo(goal)
	else
		local wps = self.waypoints
		if #wps == 0 or self.index > #wps then
			-- no path yet, or the end of a leg: ask for the next one; meanwhile keep going the way it was
			if not self.queued and now - self.computedAt > 0.4 then self:_request() end
			if #wps == 0 and clearLine(pos, pos + flat(goal - pos).Unit * 8) then humanoid:MoveTo(goal) end
		else
			local wp = wps[self.index]
			local reach = if humanoid.WalkSpeed > 18 then 4.5 else 3
			while self.index < #wps and flat(wp.Position - pos).Magnitude < reach do
				self.index += 1
				wp = wps[self.index]
			end
			if self.index == #wps and flat(wp.Position - pos).Magnitude < reach then self.index += 1 end
			if wp.Action == Enum.PathWaypointAction.Jump and flat(wp.Position - pos).Magnitude < 7 then humanoid.Jump = true end
			humanoid:MoveTo(wp.Position)
		end
	end
	-- progress check once a second
	if now - self.lastCheck >= 1 then
		local moved = flat(pos - self.lastPos).Magnitude
		self.lastCheck = now
		self.lastPos = pos
		if moved < 1.2 and humanoid.WalkSpeed > 4 then
			self.stuck += 1
			if self.stuck == 1 then
				humanoid.Jump = true
			elseif self.stuck == 2 then
				self.waypoints = {}
				self:_request()
			elseif self.stuck <= 4 then
				local side = self.root.CFrame.RightVector * (if rng:NextNumber() < 0.5 then 9 else -9)
				self:Sidestep(pos + side - self.root.CFrame.LookVector * 4, 0.9)
				self.waypoints = {}
			else
				self.failed = true
				self.stuck = 0
			end
		else
			self.stuck = 0
		end
	end
end

return Nav
