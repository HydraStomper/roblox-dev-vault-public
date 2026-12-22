--!strict
-- MoodServer: Task A, Phase 1 (owner, 2026-11-08: "Sheep that react is a great idea"). Each sheep kind has a mood (Config.Moods):
--   shy: when you come close it runs off, is tired for a moment, rests, and can run off again (owner, 2026-11-09).
--   ram: lowers its head ("!"), then charges at where you stood. A hit pushes you and counts toward a knockout (KnockoutServer). Then it is dizzy,
--   rests, and can charge again.
--   sleepy: sleeps on the spot. Jump near it and it wakes and trots off, then falls asleep again 10-20 seconds later. Once you start shearing it, it sleeps on.
-- The sheep's Mo attribute tells clients what to show: run, tired, aim, charge, dizzy, sleep, wake, or "" for nothing.
-- Config.Test.Moods = false turns it all off: every sheep is calm, as before.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Flock = require(script.Parent.FlockServer)
local Knockout = require(script.Parent.KnockoutServer)

local Mood = {}

type State = { phase: string, untilT: number, rest: number, bald: boolean, target: Player? }
local states: { [number]: State } = {}
local RS = Random.new()
-- Owner, 2026-11-10: one ram at a time goes for a player. The next one may start once this charge is over.
local rammer: { [Player]: number } = {}

local function rest(st: State, now: number)
	st.rest = now + RS:NextNumber(Config.Mood.again[1], Config.Mood.again[2])
end

local function release(s: Flock.Sheep, st: State)
	local plr = st.target
	if plr and rammer[plr] == s.id then rammer[plr] = nil end
	st.target = nil
end

local function stateOf(s: Flock.Sheep): State
	local st = states[s.id]
	if not st then
		st = { phase = "", untilT = 0, rest = 0, bald = false }
		states[s.id] = st
	end
	return st
end

local function setMo(s: Flock.Sheep, mo: string)
	if s.cfg:GetAttribute("Mo") ~= mo then s.cfg:SetAttribute("Mo", mo) end
end

-- the nearest player standing on the ground near this sheep (not on a lift high above, not riding it)
local function nearest(pos: Vector3, range: number): (Player?, Vector3?, number)
	local best, at, bd = nil, nil, range
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and math.abs(root.Position.Y - pos.Y) < 10 then
			local d = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z).Magnitude
			if d < bd then best, at, bd = plr, root.Position, d end
		end
	end
	return best, at, bd
end

-- a player jumping near: they jumped in the last half second. Each player's own game says so (FlockClient fires Jumped when the character jumps);
-- reading body speed instead also caught teleports and steep hills.
local jumpedAt: { [Player]: number } = {}
local function jumpNear(pos: Vector3, range: number): boolean
	local now = os.clock()
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and now - (jumpedAt[plr] or 0) < 0.5 then
			local d = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z).Magnitude
			if d < range then return true end
		end
	end
	return false
end

-- run away from a spot: straight away first, then a little to each side
local function runFrom(s: Flock.Sheep, now: number, pos: Vector3, from: Vector3, dist: number, speed: number): boolean
	local away = Vector3.new(pos.X - from.X, 0, pos.Z - from.Z)
	if away.Magnitude < 0.1 then away = Vector3.new(RS:NextNumber(-1, 1), 0, RS:NextNumber(-1, 1)) end
	away = away.Unit
	for _, turn in { 0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8 } do
		local dir = CFrame.Angles(0, turn, 0):VectorToWorldSpace(away)
		if Flock.TryWalk(s, now, pos.X + dir.X * dist, pos.Z + dir.Z * dist, speed) then return true end
	end
	return false
end

local function shy(s: Flock.Sheep, st: State, now: number, pos: Vector3): boolean
	local cfg = Config.Mood
	if st.phase == "run" then
		if now < s.t1 then return true end
		st.phase = "tired"
		st.untilT = now + 2.5
		setMo(s, "tired")
		return true
	elseif st.phase == "tired" then
		if now < st.untilT then return true end
		st.phase = ""
		rest(st, now)
		setMo(s, "")
		return false
	end
	if now < st.rest or s.stopped then return false end
	local plr, at = nearest(pos, cfg.shyRange + s.radius)
	if not plr or not at then return false end
	if runFrom(s, now, pos, at, cfg.shyRun * math.max(Config.Sheep[s.t].scale ^ 0.5, 1), cfg.shySpeed) then
		s.cfg:SetAttribute("Fc", 0)
		st.phase = "run"
		setMo(s, "run")
		return true
	end
	return false
end

local function ram(s: Flock.Sheep, st: State, now: number, pos: Vector3): boolean
	local cfg = Config.Mood
	if st.phase == "aim" then
		if now < st.untilT then return true end
		-- it charges at the player it aimed at, if they are still close
		local plr = st.target
		local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = if root and Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z).Magnitude < cfg.ramRange + s.radius + 12 then root.Position else nil
		if plr and at then
			local to = Vector3.new(at.X - pos.X, 0, at.Z - pos.Z)
			if to.Magnitude > 1 then
				local dir = to.Unit
				for _, k in { 1, 0.7, 0.45 } do
					local d = (to.Magnitude + cfg.ramPast) * k
					if Flock.TryWalk(s, now, pos.X + dir.X * d, pos.Z + dir.Z * d, cfg.ramSpeed) then
						s.cfg:SetAttribute("Fc", 0)
						st.phase = "charge"
						setMo(s, "charge")
						Knockout.Charging(s.id, s.t1)
						return true
					end
				end
			end
		end
		st.phase = ""
		rest(st, now)
		release(s, st)
		s.cfg:SetAttribute("Fc", 0)
		setMo(s, "")
		return false
	elseif st.phase == "charge" then
		if now < s.t1 then return true end
		release(s, st) -- the charge is over: the next ram may go for this player
		st.phase = "dizzy"
		st.untilT = now + cfg.dizzy
		setMo(s, "dizzy")
		return true
	elseif st.phase == "dizzy" then
		if now < st.untilT then return true end
		st.phase = ""
		rest(st, now)
		setMo(s, "")
		return false
	end
	if now < st.rest or s.stopped then return false end
	local plr, _, d = nearest(pos, cfg.ramRange + s.radius)
	if not plr or d < s.radius + 3 then return false end
	if rammer[plr] and rammer[plr] ~= s.id then return false end -- another ram is already going for them
	rammer[plr] = s.id
	st.target = plr
	Flock.Halt(s, now)
	s.cfg:SetAttribute("Fc", plr.UserId)
	st.phase = "aim"
	st.untilT = now + cfg.ramWarn
	setMo(s, "aim")
	return true
end

local function sleepy(s: Flock.Sheep, st: State, now: number, pos: Vector3): boolean
	local cfg = Config.Mood
	if st.phase == "wake" then
		if now < s.t1 then return true end
		st.phase = "drowsy"
		st.untilT = now + RS:NextNumber(cfg.sleepAgain[1], cfg.sleepAgain[2])
		setMo(s, "")
		return false
	elseif st.phase == "drowsy" then
		if now < st.untilT then return false end
	end
	-- asleep: it stays put. A jump close by wakes it, but once its wool is being cut it sleeps through anything.
	if st.phase ~= "sleep" then
		Flock.Halt(s, now)
		s.cfg:SetAttribute("Fc", 0)
		st.phase = "sleep"
		st.untilT = now + 1.5
		setMo(s, "sleep")
	end
	if s.left == s.tufts and now >= st.untilT and jumpNear(pos, cfg.wakeRange + s.radius) then
		local _, at = nearest(pos, cfg.wakeRange + s.radius + 6)
		if at and runFrom(s, now, pos, at, cfg.wakeRun * math.max(Config.Sheep[s.t].scale ^ 0.5, 1), cfg.wakeSpeed) then
			st.phase = "wake"
			setMo(s, "wake")
		end
	end
	return true
end

function Mood.Step(s: Flock.Sheep, now: number, pos: Vector3): boolean
	if not Config.Test.Moods or s.id == Config.MegaId then return false end
	local kind = Config.Moods[Config.Sheep[s.t].id]
	if not kind or kind == "calm" then return false end
	local st = stateOf(s)
	-- a bald sheep is just glad: no mood. When its wool grows back it starts over.
	if s.left == 0 then
		if not st.bald then
			st.bald = true
			st.phase = ""
			release(s, st)
			setMo(s, "")
		end
		return false
	elseif st.bald then
		states[s.id] = nil
		st = stateOf(s)
	end
	if kind == "shy" then return shy(s, st, now, pos) end
	if kind == "ram" then return ram(s, st, now, pos) end
	if kind == "sleepy" then return sleepy(s, st, now, pos) end
	return false
end

function Mood.Init()
	Flock.MoodStep = Mood.Step
end

function Mood.Start()
	if not Config.Test.Moods then return end
	Remotes.Get("Jumped").OnServerEvent:Connect(function(plr)
		local now = os.clock()
		if now - (jumpedAt[plr] or 0) < 0.2 then return end -- pre-ads audit: one jump counts at most every 0.2 s
		jumpedAt[plr] = now
	end)
	Players.PlayerRemoving:Connect(function(p)
		jumpedAt[p] = nil
		rammer[p] = nil
	end)
end

return Mood
