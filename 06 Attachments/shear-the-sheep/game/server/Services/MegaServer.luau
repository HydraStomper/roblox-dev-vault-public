--!strict
-- MegaServer: the Mega Ram, the boss of the last field, and the end of the run. Owner, 2026-11-09: it stands alone in the middle of the field and is
-- the hardest sheep to shear. It only sees players in front of it, so you sneak up from behind. Seen, it lowers its head (Mo "aim") and charges
-- ("charge"); a hit counts toward a knockout (KnockoutServer). A charge that hits nobody leaves it dizzy ("dizzy"), and Config.Boss.dodges of those
-- in a row knock it out ("ko"). Cut it long enough and it turns round. Crowd it and it rears up ("rear") and stomps a shockwave ("stomp", BossClient
-- draws it). Left alone with players by, its wool grows back. Shearing it bald ends the run.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RunManager = require(script.Parent.RunManager)
local Flock = require(script.Parent.FlockServer)
local Knockout = require(script.Parent.KnockoutServer)

local Mega = {}

local VAULT_AFTER = 3 -- seconds of the ram's celebration before the Vault cutscene
local FINISH_AFTER = 13 -- the Vault cutscene has played by then, and the Game Complete screen comes up
local STEP = 0.2
local body: Model? = nil
local RS = Random.new()

-- The ram is solid, so nobody walks through it. Owner, Update 3: no invisible ramps. A lift is how you get up.
local function buildBody(pos: Vector3, yaw: number)
	local m = Instance.new("Model")
	m.Name = "MegaBody"
	local tmpl = ReplicatedStorage.Assets.Sheep.Sheep_MegaRam :: Model
	local e = tmpl:GetExtentsSize()
	-- Its back is solid to stand on from the lift (each player's screen makes it solid only from above).
	local p = Instance.new("Part")
	p.Name = "Back"
	p.Size = Vector3.new(e.X * 0.72, 2, e.Z * 0.62)
	p.CFrame = CFrame.new(0, e.Y * 0.72 - 1, 0)
	p.Anchored = true
	p.Transparency = 1
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = m
	-- Owner, 2026-11-10: nobody walks under it any more. A solid block fills the space under its belly, inside its body.
	local belly = Instance.new("Part")
	belly.Name = "Belly"
	belly.Size = Vector3.new(e.X * 0.6, e.Y * 0.72 - 2, e.Z * 0.5)
	belly.CFrame = CFrame.new(0, (e.Y * 0.72 - 2) / 2, 0)
	belly.Anchored = true
	belly.Transparency = 1
	belly.CanTouch = false
	belly.CanQuery = false
	belly.Parent = m
	m.WorldPivot = CFrame.identity
	m.Parent = workspace
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, 0))
	body = m
end

local phase, phaseEnd = "", 0
local restUntil, nextGraze, nextStomp, crowdSince = 0, 0, 0, 0
local lastCut, lastRegrow, cuts, dodges = 0, 0, 0, 0
local target: Player? = nil
local cutter: Player? = nil

function Mega.Cut(player: Player)
	lastCut = os.clock()
	cuts += 1
	cutter = player
end

local function root(plr: Player?): BasePart?
	return plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function flat(a: Vector3, b: Vector3): Vector3
	return Vector3.new(b.X - a.X, 0, b.Z - a.Z)
end

local function setMo(mega: Flock.Sheep, mo: string)
	if mega.cfg:GetAttribute("Mo") ~= mo then mega.cfg:SetAttribute("Mo", mo) end
end

local function yawOf(mega: Flock.Sheep): number
	return (mega.cfg:GetAttribute("H") or 0) :: number
end

local function face(mega: Flock.Sheep, to: Vector3)
	if to.Magnitude > 0.5 then mega.cfg:SetAttribute("H", math.atan2(-to.X, -to.Z)) end
end

local function partyNear(pos: Vector3): boolean
	for _, plr in Players:GetPlayers() do
		local r = root(plr)
		if r and flat(pos, r.Position).Magnitude < Config.Boss.near + 50 then return true end
	end
	return false
end

-- the nearest player in front of it, on the ground (not on its back, not knocked out)
local function seen(mega: Flock.Sheep, pos: Vector3): Player?
	local yaw = yawOf(mega)
	local ahead = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local best, bd = nil, Config.Boss.sight + mega.radius
	for _, plr in Players:GetPlayers() do
		local r = root(plr)
		if r and r.Position.Y < pos.Y + 25 and not plr:GetAttribute("KnockedOut") then
			local to = flat(pos, r.Position)
			local d = to.Magnitude
			if d > 1 and d < bd and to.Unit:Dot(ahead) > Config.Boss.cone then best, bd = plr, d end
		end
	end
	return best
end

local function crowded(mega: Flock.Sheep, pos: Vector3): boolean
	for _, plr in Players:GetPlayers() do
		local r = root(plr)
		if r and r.Position.Y < pos.Y + 25 and flat(pos, r.Position).Magnitude < mega.radius + Config.Boss.crowd then return true end
	end
	return false
end

local function calm(mega: Flock.Sheep, now: number, seconds: number)
	phase = ""
	restUntil = now + seconds
	mega.cfg:SetAttribute("Fc", 0)
	setMo(mega, "")
end

local function charge(mega: Flock.Sheep, now: number, pos: Vector3)
	local cfg = Config.Boss
	local r = root(target)
	mega.cfg:SetAttribute("Fc", 0)
	if r then
		local to = flat(pos, r.Position)
		if to.Magnitude > 1 then
			local dir = to.Unit
			for _, k in { 1, 0.7, 0.45 } do
				local d = (to.Magnitude + cfg.past) * k
				if Flock.TryWalk(mega, now, pos.X + dir.X * d, pos.Z + dir.Z * d, cfg.charge) then
					face(mega, dir)
					phase = "charge"
					setMo(mega, "charge")
					Knockout.Charging(Config.MegaId, mega.t1)
					return
				end
			end
		end
	end
	-- no clear run at you: it gives up and wanders back toward the middle instead of aiming again and again
	calm(mega, now, 4)
	nextGraze = 0
end

-- a charge is over: it hit someone (happy, it rests), or it missed (dizzy, and a few misses in a row knock it out)
local function afterCharge(mega: Flock.Sheep, now: number, pos: Vector3)
	local cfg = Config.Boss
	if Knockout.Landed(Config.MegaId) then
		dodges = 0
		calm(mega, now, RS:NextNumber(cfg.rest[1], cfg.rest[2]))
		return
	end
	dodges += 1
	if dodges >= cfg.dodges then
		dodges = 0
		phase, phaseEnd = "ko", now + cfg.ko
		setMo(mega, "ko")
		Remotes.Get("MegaEvent"):FireAllClients("ko", pos)
		for _, plr in Players:GetPlayers() do require(script.Parent.AnalyticsServer).Funnel(plr, "Run", 10) end
	else
		phase, phaseEnd = "dizzy", now + cfg.dizzy
		setMo(mega, "dizzy")
		Remotes.Get("MegaEvent"):FireAllClients("dodge", pos, dodges)
	end
end

local function regrow(mega: Flock.Sheep, now: number, pos: Vector3)
	local cfg = Config.Boss
	if phase == "dizzy" or phase == "ko" or mega.left >= mega.tufts then return end
	if now - lastCut < cfg.regrowAfter or now - lastRegrow < cfg.regrowEvery then return end
	lastRegrow = now
	local dead = {}
	for i = 1, mega.tufts do
		if buffer.readu8(mega.hp, i - 1) == 0 then table.insert(dead, i) end
	end
	if #dead == 0 then return end
	local i = dead[RS:NextInteger(1, #dead)]
	buffer.writeu8(mega.hp, i - 1, Config.Sheep[mega.t].hp)
	mega.left += 1
	mega.cfg:SetAttribute("W", mega.left)
	Remotes.Get("TuftState"):FireAllClients(mega.id, Flock.MaskOf(mega))
	Remotes.Get("MegaEvent"):FireAllClients("regrow", pos, i)
end

local function think(mega: Flock.Sheep, now: number, pos: Vector3, home: Vector3)
	local cfg = Config.Boss
	if phase == "aim" then
		if now >= phaseEnd then charge(mega, now, pos) end
	elseif phase == "charge" then
		-- hits are reported over the network, so it waits a moment after it stops before it decides
		if now >= mega.t1 + 0.6 then afterCharge(mega, now, pos) end
	elseif phase == "dizzy" or phase == "ko" then
		if now >= phaseEnd then
			-- back up from a knockout, it shakes itself: whoever is on its back is thrown off (BossClient)
			if phase == "ko" then Remotes.Get("MegaEvent"):FireAllClients("wake", pos) end
			cuts = 0
			calm(mega, now, RS:NextNumber(cfg.rest[1], cfg.rest[2]))
		end
	elseif phase == "rear" then
		if now >= phaseEnd then
			phase, phaseEnd = "stomp", now + cfg.waveTime
			setMo(mega, "stomp")
			Knockout.Charging(0, now + cfg.waveTime)
			Remotes.Get("MegaEvent"):FireAllClients("stomp", pos)
			for _, plr in Players:GetPlayers() do require(script.Parent.NoRewardsServer).Count(plr, "stomps") end
		end
	elseif phase == "stomp" then
		if now >= phaseEnd then calm(mega, now, 1) end
	else
		if crowded(mega, pos) then
			if crowdSince == 0 then crowdSince = now end
		else
			crowdSince = 0
		end
		if crowdSince > 0 and now - crowdSince >= cfg.crowdFor and now >= nextStomp then
			crowdSince = 0
			nextStomp = now + cfg.stompEvery
			Flock.Halt(mega, now)
			phase, phaseEnd = "rear", now + cfg.warn
			setMo(mega, "rear")
			Remotes.Get("MegaEvent"):FireAllClients("rear", pos)
			return
		end
		if now < restUntil then return end
		local plr = seen(mega, pos)
		local cutterRoot = root(cutter)
		if plr then
			target = plr
			Flock.Halt(mega, now)
			local r = root(plr) :: BasePart
			face(mega, flat(pos, r.Position))
			mega.cfg:SetAttribute("Fc", plr.UserId)
			phase, phaseEnd = "aim", now + cfg.aim
			setMo(mega, "aim")
		elseif cuts >= cfg.turnAfter and cutterRoot then
			-- enough cuts: it turns round to find who is doing it, and sees them on its next look
			cuts = 0
			Flock.Halt(mega, now)
			face(mega, flat(pos, cutterRoot.Position))
		elseif now >= nextGraze and now >= mega.t1 then
			nextGraze = now + RS:NextNumber(6, 10)
			local a, d = RS:NextNumber(0, 2 * math.pi), RS:NextNumber(0, cfg.home)
			local x, z = home.X + math.cos(a) * d, home.Z + math.sin(a) * d
			if Flock.TryWalk(mega, now, x, z, cfg.walk) then face(mega, flat(pos, Vector3.new(x, 0, z))) end
		end
	end
end

local function brain(mega: Flock.Sheep)
	local zone = (workspace.Farm.Pasture8_GoldenSummit:FindFirstChild("SheepZone") :: BasePart).Position
	buildBody(Flock.PosV(mega), yawOf(mega))
	while mega.left > 0 do
		task.wait(STEP)
		local now = os.clock()
		local pos = Flock.PosV(mega)
		if body then body:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yawOf(mega), 0)) end
		if Config.Test.Boss and RunManager.IsOpen(8) and partyNear(pos) then
			think(mega, now, pos, zone)
			regrow(mega, now, pos)
		end
	end
end

-- The last tuft is off: celebrate, open the Wool Vault, then the Farm Complete screen.
function Mega.MegaDown(player: Player)
	RunManager.Run.megaDown = true
	local mega = Flock.Sheep[Config.MegaId]
	if mega then mega.cfg:SetAttribute("Mo", "") end
	local state = ReplicatedStorage:FindFirstChild("RunState") :: Configuration
	state:SetAttribute("MegaDown", true)
	Remotes.Get("MegaEvent"):FireAllClients("down")
	local Analytics = require(script.Parent.AnalyticsServer)
	for _, plr in Players:GetPlayers() do
		require(script.Parent.ProgressionServer).Award(plr, "MegaRamDown")
		Analytics.Funnel(plr, "Run", 11)
		Analytics.Field(plr, "complete", 8)
		Analytics.Onboarding(plr, "Mega Ram sheared")
		Analytics.Event(plr, "Run End", math.floor(RunManager.Run.elapsed / 60), "Won", "Field 8")
	end
	if body then body:Destroy() end
	task.delay(VAULT_AFTER, function() Remotes.Get("MegaEvent"):FireAllClients("vault") end)
	task.delay(FINISH_AFTER, function() RunManager.Finish(player) end)
end

function Mega.Init() end

function Mega.Start()
	local function go()
		task.defer(function()
			while not Flock.Sheep[Config.MegaId] do task.wait(0.2) end
			local mega = Flock.Sheep[Config.MegaId]
			if mega.left > 0 then brain(mega) end
			-- a continued run that stopped between the last tuft and the end screen still gets its ending
			if mega.left == 0 and not RunManager.Run.finished and not RunManager.Run.megaDown then Mega.MegaDown(Players:GetPlayers()[1]) end
		end)
	end
	if RunManager.Run.begun then go() else RunManager.Started:Connect(go) end
end

return Mega
