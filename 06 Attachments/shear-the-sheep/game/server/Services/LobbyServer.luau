--!strict
-- LobbyServer: the four party pads. Owner, Update 2: step on a free pad and the Create Party window pops up. Choose 1 to 4 players, friends only or not,
-- pick a run from Past Runs if you want to go on with it, then press Start. From then on everyone on the pad only has EXIT, and the pad shows the players
-- and a countdown (Config.PartyWait, or Config.PartyFull once every spot is filled, so a party of one starts in 3 seconds). When it runs out the party
-- goes to a reserved server. Owner, 2026-11-10: a player in a party walks freely inside the pad's square but cannot leave it; only EXIT (or the
-- window's X) takes them out. The square's edges are walls that only party members' own screens make solid (LobbyUI); the server also puts anyone
-- who got out back inside. Anyone who cannot join a pad (being made, full, friends only or starting) is pushed back out of its square.
-- Pad attributes the clients read: Members ("id,id"), Leader, Setup, MaxSize, FriendsOnly, EndsAt (server time, 0 = none), Starting, At.
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Lib = ServerScriptService:WaitForChild("Lib")
local RemoteGuard = require(Lib:WaitForChild("RemoteGuard"))
local Progression = require(script.Parent.ProgressionServer)

local Lobby = {}

type Pad = {
	id: number, model: Model, zone: BasePart, members: { Player }, setup: boolean, maxSize: number, friendsOnly: boolean,
	endsAt: number, starting: boolean, lastBeep: number, run: any,
}
local pads: { Pad } = {}
local padOf: { [Player]: Pad } = {}
local cooldown: { [Player]: number } = {}
local toldAt: { [Player]: Pad } = {} -- the pad a player was last told "full" about, said once
local friendCache: { [string]: boolean } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function toast(p: Player, text: string)
	Remotes.Get("Toast"):FireClient(p, text, "info")
end

local function sign(pad: Pad)
	local n = #pad.members
	local text
	if n == 0 then
		text = "PLAY 0/" .. Config.PartyMax
	elseif pad.setup then
		text = "MAKING..."
	elseif pad.starting then
		text = "GO!"
	else
		local left = math.max(0, math.ceil(pad.endsAt - now()))
		text = string.format("%d/%d  %ds", n, pad.maxSize, left)
	end
	local face = pad.model:FindFirstChild("CountSign")
	local gui = face and face:FindFirstChildOfClass("SurfaceGui")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then label.Text = text end
end

local function publish(pad: Pad)
	local ids = {}
	for _, m in pad.members do table.insert(ids, tostring(m.UserId)) end
	local model = pad.model
	model:SetAttribute("Members", table.concat(ids, ","))
	model:SetAttribute("Leader", if pad.members[1] then pad.members[1].UserId else 0)
	model:SetAttribute("Setup", pad.setup)
	model:SetAttribute("MaxSize", pad.maxSize)
	model:SetAttribute("FriendsOnly", pad.friendsOnly)
	model:SetAttribute("EndsAt", pad.endsAt)
	model:SetAttribute("Starting", pad.starting)
	sign(pad)
end

local function free(pad: Pad)
	pad.setup, pad.friendsOnly, pad.starting = false, false, false
	pad.maxSize, pad.endsAt, pad.lastBeep, pad.run = Config.PartyMax, 0, 0, nil
end

-- The square's four edge walls, see-through and solid for nobody here: a party member's own screen makes their pad's walls solid (LobbyUI).
local function buildWalls(m: Model, zone: BasePart)
	local h = 16
	local floor = zone.CFrame * CFrame.new(0, -zone.Size.Y / 2 + h / 2, 0)
	for _, side in { { zone.Size.X / 2 + 0.5, 0, 1, zone.Size.Z + 2 }, { -zone.Size.X / 2 - 0.5, 0, 1, zone.Size.Z + 2 },
		{ 0, zone.Size.Z / 2 + 0.5, zone.Size.X + 2, 1 }, { 0, -zone.Size.Z / 2 - 0.5, zone.Size.X + 2, 1 } } do
		local w = Instance.new("Part")
		w.Name = "PadWall"
		w.Size = Vector3.new(side[3], h, side[4])
		w.CFrame = floor * CFrame.new(side[1], 0, side[2])
		w.Anchored = true
		w.CanCollide = false
		w.CanQuery = false
		w.CanTouch = false
		w.Transparency = 1
		w.Parent = m
	end
end

local function leave(p: Player)
	local pad = padOf[p]
	if not pad then return end
	padOf[p] = nil
	local i = table.find(pad.members, p)
	if i then table.remove(pad.members, i) end
	p:SetAttribute("PartyPad", "")
	-- the leader left while still choosing, or the last player left: the pad is free again
	if #pad.members == 0 or (pad.setup and i == 1) then
		for _, other in table.clone(pad.members) do
			padOf[other] = nil
			other:SetAttribute("PartyPad", "")
		end
		table.clear(pad.members)
		free(pad)
	end
	publish(pad)
end

local function join(p: Player, pad: Pad)
	leave(p)
	table.insert(pad.members, p)
	padOf[p] = pad
	p:SetAttribute("PartyPad", "QueuePad" .. pad.id)
	if #pad.members == 1 then
		-- the first player makes the party: the pad waits while they choose
		free(pad)
		pad.setup = true
	elseif #pad.members >= pad.maxSize then
		pad.endsAt = math.min(pad.endsAt, now() + Config.PartyFull)
	end
	publish(pad)
	local Analytics = require(script.Parent.AnalyticsServer)
	Analytics.Funnel(p, "Party", 1)
	Analytics.Onboarding(p, "Stepped on a party pad")
	if #pad.members > 1 then -- joined a party someone else made
		Analytics.Funnel(p, "Party", 2, "Joiner", "Size " .. pad.maxSize, if pad.run then "Continue" else "New run")
		Analytics.Onboarding(p, "Party ready")
	end
end

local function rootOf(p: Player): BasePart?
	local c = p.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function inZone(zone: BasePart, pos: Vector3): boolean
	local l = zone.CFrame:PointToObjectSpace(pos)
	local h = zone.Size / 2
	return math.abs(l.X) <= h.X and math.abs(l.Y) <= h.Y and math.abs(l.Z) <= h.Z
end

local function isFriend(p: Player, leader: Player): boolean
	if p == leader then return true end
	local key = p.UserId .. ":" .. leader.UserId
	local known = friendCache[key]
	if known ~= nil then return known end
	local ok, yes = pcall(function() return p:IsFriendsWith(leader.UserId) end)
	local result = ok and yes == true
	if ok then friendCache[key] = result end
	return result
end

-- Why a player standing on this pad cannot join it, or nil when they can.
local function refusal(p: Player, pad: Pad): string?
	if #pad.members == 0 then return nil end
	if pad.starting then return "This party is starting!" end
	if pad.setup then return "Wait, a party is being made!" end
	if #pad.members >= pad.maxSize then return "This party is full!" end
	if pad.friendsOnly and not isFriend(p, pad.members[1]) then return "Friends only!" end
	return nil
end

-- EXIT or the X: step off toward the spawn, so they do not rejoin at once.
local function stepOff(p: Player, pad: Pad)
	local root = rootOf(p)
	if root then
		local spot = pad.zone.Position + pad.zone.CFrame.LookVector * (pad.zone.Size.Z / 2 + 5) -- pads face the plaza
		root.CFrame = CFrame.lookAt(Vector3.new(spot.X, root.Position.Y, spot.Z), Vector3.new(pad.zone.Position.X, root.Position.Y, pad.zone.Position.Z))
	end
	cooldown[p] = os.clock() + 2
end

local function start(pad: Pad)
	if pad.starting then return end
	pad.starting = true
	publish(pad)
	local members = table.clone(pad.members)
	local leader = members[1]
	local Analytics = require(script.Parent.AnalyticsServer)
	for _, m in members do
		Analytics.Funnel(m, "Party", 3, "Party of " .. #members)
		Analytics.Onboarding(m, "Left for the run")
		Analytics.Leaving(m, "Went to the run")
	end
	-- A past run goes back to the same reserved server. If it is still alive there, friends who left simply rejoin it.
	local past = pad.run
	local ok, err = pcall(function()
		local code = if past and type(past.code) == "string" and past.code ~= "" then past.code else TeleportService:ReserveServer(Config.Places.Run)
		local opts = Instance.new("TeleportOptions")
		opts.ReservedServerAccessCode = code
		opts:SetTeleportData({
			runId = if past then past.id else string.sub(HttpService:GenerateGUID(false), 1, 8), mode = if past then "continue" else "new",
			leader = if past then past.leader or leader.UserId else leader.UserId, size = #members, code = code,
		})
		TeleportService:TeleportAsync(Config.Places.Run, members, opts)
	end)
	if not ok then
		warn("[Lobby] teleport failed: " .. tostring(err))
		for _, m in members do toast(m, "Could not start. Trying again!") end
		pad.starting = false
		pad.endsAt, pad.lastBeep = now() + Config.PartyWait, 0
		publish(pad)
	end
end

local function scan()
	for _, p in Players:GetPlayers() do
		local current = padOf[p]
		if current and current.starting then continue end -- a starting party stays together
		local root = rootOf(p)
		local found: Pad? = nil
		if root then
			for _, pad in pads do
				if inZone(pad.zone, root.Position) then
					found = pad
					break
				end
			end
		end
		if current then
			-- in a party: free inside the square, but anyone who got out (a jump, a shove, a respawn) is put back inside. Only EXIT leaves.
			if root and found ~= current then
				local z = current.zone
				local l = z.CFrame:PointToObjectSpace(root.Position)
				local hx, hz = z.Size.X / 2 - 2, z.Size.Z / 2 - 2
				local back = z.CFrame:PointToWorldSpace(Vector3.new(math.clamp(l.X, -hx, hx), 0, math.clamp(l.Z, -hz, hz)))
				root.CFrame = CFrame.new(back.X, math.max(root.Position.Y, z.Position.Y - z.Size.Y / 2 + 3), back.Z) * root.CFrame.Rotation
			end
		elseif not found then
			toldAt[p] = nil
		else
			local why = refusal(p, found)
			if why then
				-- not this party: back out of the square, so the party has the pad to itself
				stepOff(p, found)
				if toldAt[p] ~= found then
					toldAt[p] = found
					toast(p, why)
				end
			elseif (cooldown[p] or 0) < os.clock() then
				join(p, found)
			end
		end
	end
	-- countdowns: the sign every tick, a beep for the last three seconds, then the run
	local t = now()
	for _, pad in pads do
		if pad.endsAt > 0 and not pad.starting and not pad.setup and #pad.members > 0 then
			local left = pad.endsAt - t
			local n = math.ceil(left)
			if n <= 3 and n >= 1 and n ~= pad.lastBeep then
				pad.lastBeep = n
				for _, m in pad.members do Remotes.Get("Countdown"):FireClient(m, n) end
			end
			if left <= 0 then task.spawn(start, pad) end
			sign(pad)
		end
	end
end

-- START from the party window: only the pad's first player, only while choosing. runId is "" for a new run.
local function create(p: Player, size: number, friendsOnly: boolean, runId: string)
	local pad = padOf[p]
	if not pad or not pad.setup or pad.members[1] ~= p then return end
	local d = Progression.Data(p)
	pad.run = nil
	if d and runId ~= "" then
		for _, r in d.runs do
			if r.id == runId then pad.run = r end
		end
	end
	pad.setup = false
	pad.maxSize = math.clamp(math.floor(size), 1, Config.PartyMax)
	pad.friendsOnly = friendsOnly
	local wait = if #pad.members >= pad.maxSize then Config.PartyFull else Config.PartyWait
	pad.endsAt, pad.lastBeep = now() + wait, 0
	publish(pad)
	local Analytics = require(script.Parent.AnalyticsServer)
	Analytics.Funnel(p, "Party", 2, "Leader", "Size " .. pad.maxSize .. (if friendsOnly then " friends" else ""), if pad.run then "Continue" else "New run")
	Analytics.Onboarding(p, "Party ready")
end

-- Studio has no real saves: lets a test fill the Past Runs list.
function Lobby.TestSave(player: Player, field: number, pct: number?)
	local id = "test" .. math.random(1000, 9999)
	Progression.NoteRun(player, { id = id, field = field, pct = pct or 30, at = os.time() - math.random(0, 300000), code = "", leader = player.UserId })
	Progression.Sync(player)
end

function Lobby.Init() end

function Lobby.Start()
	local st = workspace:WaitForChild("Lobby"):WaitForChild("Stations")
	-- Lobby redesign (2026-11-09): no floating labels over stations; the stalls carry their own signs and the pads glow
	for i = 1, 4 do
		local m = st:WaitForChild("QueuePad" .. i) :: Model
		local zone = m:FindFirstChild("QueueZone") :: BasePart
		local pad: Pad = {
			id = i, model = m, zone = zone, members = {}, setup = false, maxSize = Config.PartyMax,
			friendsOnly = false, endsAt = 0, starting = false, lastBeep = 0, run = nil,
		}
		m:SetAttribute("At", zone.Position)
		buildWalls(m, zone)
		table.insert(pads, pad)
		publish(pad)
	end
	-- stations open from their glowing pads on the client (LobbyUI), so there are no prompts here
	Players.PlayerAdded:Connect(function(p) p:SetAttribute("PartyPad", "") end)
	for _, p in Players:GetPlayers() do p:SetAttribute("PartyPad", "") end
	Players.PlayerRemoving:Connect(function(p)
		leave(p)
		cooldown[p] = nil
		toldAt[p] = nil
	end)
	task.spawn(function()
		while true do
			scan()
			task.wait(0.25)
		end
	end)
	RemoteGuard.Bind(Remotes.Get("PartyCreate"), {
		minInterval = 1,
		validate = function(_, size, friendsOnly, runId)
			return RemoteGuard.IsNumber(size, 1, Config.PartyMax) and type(friendsOnly) == "boolean" and RemoteGuard.IsString(runId, 16)
		end,
		handler = create,
	})
	RemoteGuard.Bind(Remotes.Get("PartyLeave"), {
		minInterval = 0.5,
		handler = function(p)
			local pad = padOf[p]
			if pad and not pad.starting then
				require(script.Parent.AnalyticsServer).Event(p, "Party Left", 1, if pad.setup then "While choosing" else "While waiting",
					if pad.members[1] == p then "Leader" else "Joiner", #pad.members .. " on the pad")
				leave(p)
				stepOff(p, pad)
			end
		end,
	})
	TeleportService.TeleportInitFailed:Connect(function(p)
		toast(p, "Could not start. Try again!")
		local pad = padOf[p]
		if pad then
			pad.starting = false
			leave(p)
			publish(pad)
		end
	end)
end

return Lobby
