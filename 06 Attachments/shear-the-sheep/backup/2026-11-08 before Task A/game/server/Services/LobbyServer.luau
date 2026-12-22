--!strict
-- LobbyServer: the four party pads. Owner, Update 2: step on a free pad and the Create Party window pops up. Choose 1 to 4 players, friends only or not,
-- pick a run from Past Runs if you want to go on with it, then press Start. From then on everyone on the pad only has EXIT, and the pad shows the players
-- and a countdown (Config.PartyWait, or Config.PartyFull once every spot is filled, so a party of one starts in 3 seconds). When it runs out the party
-- goes to a reserved server. Walking off the pad leaves the party.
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
local Interact = require(Lib:WaitForChild("Interact"))
local Progression = require(script.Parent.ProgressionServer)

local Lobby = {}

type Pad = {
	id: number, model: Model, zone: BasePart, members: { Player }, setup: boolean, maxSize: number, friendsOnly: boolean,
	endsAt: number, starting: boolean, lastBeep: number, run: any, tag: BasePart,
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
	local text, tag
	if n == 0 then
		text, tag = "0/" .. Config.PartyMax, "PLAY"
	elseif pad.setup then
		text, tag = "MAKING...", "PLAY " .. n .. "/" .. pad.maxSize
	elseif pad.starting then
		text, tag = "GO!", "GO!"
	else
		local left = math.max(0, math.ceil(pad.endsAt - now()))
		text = string.format("%d/%d  %ds", n, pad.maxSize, left)
		tag = "PLAY " .. n .. "/" .. pad.maxSize .. "  " .. left
	end
	if pad.tag:GetAttribute("Label") ~= tag then pad.tag:SetAttribute("Label", tag) end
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

local function leave(p: Player)
	local pad = padOf[p]
	if not pad then return end
	padOf[p] = nil
	local i = table.find(pad.members, p)
	if i then table.remove(pad.members, i) end
	p:SetAttribute("PartyPad", "")
	-- the leader walked away while still choosing, or the last player left: the pad is free again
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
		local spot = pad.zone.Position + Vector3.new(0, 0, pad.zone.Size.Z / 2 + 5)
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
		if found ~= current then
			if not found then
				leave(p)
				toldAt[p] = nil
			elseif (cooldown[p] or 0) < os.clock() then
				local why = refusal(p, found)
				if not why then
					join(p, found)
				elseif toldAt[p] ~= found then
					toldAt[p] = found
					toast(p, why)
				end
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
	local function label(name: string, text: string, pal: string, icon: string?, lift: number?)
		local m = st:FindFirstChild(name) :: Model?
		if not m then return end
		local pivot, size = m:GetBoundingBox()
		Interact.Add(name, pivot.Position + Vector3.new(0, size.Y / 2 + (lift or 3), 0), text, pal, icon, 74)
	end
	for i = 1, 4 do
		local m = st:WaitForChild("QueuePad" .. i) :: Model
		local zone = m:FindFirstChild("QueueZone") :: BasePart
		local tag = Interact.Add("QueuePad" .. i, zone.Position + Vector3.new(0, 9, 0), "PLAY", "green", nil, 80)
		local pad: Pad = {
			id = i, model = m, zone = zone, members = {}, setup = false, maxSize = Config.PartyMax,
			friendsOnly = false, endsAt = 0, starting = false, lastBeep = 0, run = nil, tag = tag,
		}
		m:SetAttribute("At", zone.Position)
		table.insert(pads, pad)
		publish(pad)
	end
	local function prompt(name: string, action: string, object: string, promptName: string)
		local m = st:FindFirstChild(name) :: Model?
		local part = m and m:FindFirstChildWhichIsA("MeshPart")
		if part then
			local p = Instance.new("ProximityPrompt")
			p.Name = promptName
			p.ActionText = action
			p.ObjectText = object
			p.MaxActivationDistance = 18
			p.RequiresLineOfSight = false
			p.Parent = part
		end
	end
	prompt("DailyBasket", "Open", "Daily Reward", "DailyPrompt")
	prompt("GroupMailbox", "Claim", "Group Reward", "GroupPrompt")
	prompt("ClassStand", "Classes", "Class Stand", "ClassPrompt")
	prompt("IndexStand", "Open", "Index", "IndexPrompt")
	label("DailyBasket", "DAILY REWARD", "purple", "Gift")
	label("GroupMailbox", "GROUP REWARD", "cyan", "Friends")
	label("ClassStand", "CLASSES", "orange")
	label("IndexStand", "INDEX", "magenta", "Book")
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
