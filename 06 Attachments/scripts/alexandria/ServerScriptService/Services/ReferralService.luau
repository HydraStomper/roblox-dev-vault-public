--!strict
-- ReferralService (server, every mode): the two-sided referral. Looks only, never pay-to-win.
-- The invited friend: joined through an invite (JoinData.ReferredByPlayerId, or the LaunchData "ref<userId>" that
-- SocialController puts on the INVITE prompt) with a brand-new profile (first join under NEW_SECS ago). Welcome gift:
-- the Friend Yellow paint on every vehicle (attribute FriendGift, read by PaintService), put on their taxi at once.
-- Saved as data.friendGift = true and data.ref = { by, secs, sent }.
-- After PLAY_SECS of play (any mode, over any number of visits) the inviter is credited once through the mailbox
-- DataStore "Referrals" (key = inviter UserId, so the inviter may be offline):
--   { from = { [friendId] = true }, day, today, total }  capped DAILY a UTC day and LIFETIME for ever; a friend already in
--   `from` never counts twice (idempotent). A friend over today's cap is tried again on their next visit.
-- The inviter's server reads the box (GetAsync, read-only, so nothing is lost if a server stops) on join and every
-- CLAIM_EVERY s, and keeps data.refs = box.total. Rewards: 1 friend = FRIEND HORN (attribute HornId, TaxiService plays
-- it), 3 friends = a flag on the roof of their taxi (everyone sees it). Attribute "Referrals" = data.refs.
-- Remote "Referral": server -> { type = "Welcome" } | { type = "Reward", n, item = "horn" | "flag" | nil }
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local NEW_SECS = 600 -- a profile younger than this counts as brand-new
local PLAY_SECS = 600 -- the friend plays 10 min before the inviter is credited
local DAILY, LIFETIME = 3, 20
local CLAIM_EVERY = 120
local FRIEND_HORN = "rbxassetid://9119663310" -- old-car "ahooga" klaxon (Pro Sound Effects, not yet auditioned)
local FLAG_AT = 3

local ReferralService = {}
local remote: RemoteEvent
local store: any
local tried: { [Player]: boolean } = {} -- the credit was tried this visit

local function today(): number return os.time() // 86400 end

-- the mailbox step (pure, self-checked in Init): returns the new box and "ok" | "dup" | "full" | "today"
local function credit(box: any, friend: string, day: number): (any, string)
	local b = if type(box) == "table" then box else { from = {}, day = day, today = 0, total = 0 }
	if type(b.from) ~= "table" then b.from = {} end
	if b.from[friend] then return b, "dup" end
	if (b.total or 0) >= LIFETIME then return b, "full" end
	if b.day ~= day then b.day = day; b.today = 0 end
	if (b.today or 0) >= DAILY then return b, "today" end
	b.from[friend] = true
	b.today = (b.today or 0) + 1
	b.total = (b.total or 0) + 1
	return b, "ok"
end

-- Studio has no DataStore access here: the same shape, in memory
local function memoryStore(): any
	local rows: { [string]: any } = {}
	return {
		UpdateAsync = function(_, key: string, fn: (any) -> any)
			local new = fn(rows[key])
			if new ~= nil then rows[key] = new end
			return new
		end,
		GetAsync = function(_, key: string) return rows[key] end,
	}
end

-- the inviter's taxi gets a little flag on the roof
local function addFlag(m: Model)
	local hull = m.PrimaryPart
	if m:FindFirstChild("FriendFlag") or not hull then return end
	local cf, size = m:GetBoundingBox()
	local base = cf * CFrame.new(0, size.Y / 2, size.Z * 0.2)
	local flag = Instance.new("Model")
	flag.Name = "FriendFlag"
	local function part(name: string, s: Vector3, at: CFrame, color: Color3): Part
		local p = Instance.new("Part")
		p.Name = name; p.Size = s; p.CFrame = at; p.Color = color
		p.Material = Enum.Material.SmoothPlastic; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true; p.CastShadow = false
		local w = Instance.new("WeldConstraint")
		w.Part0 = hull; w.Part1 = p; w.Parent = p
		p.Parent = flag
		return p
	end
	part("Pole", Vector3.new(0.15, 3, 0.15), base * CFrame.new(0, 1.5, 0), Color3.fromRGB(245, 245, 245))
	local cloth = part("Cloth", Vector3.new(0.05, 1.1, 1.7), base * CFrame.new(0, 2.45, 0.9), Color3.fromRGB(255, 222, 70))
	for _, face in { Enum.NormalId.Right, Enum.NormalId.Left } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "♥"; t.TextScaled = true
		t.TextColor3 = Color3.fromRGB(255, 90, 160); t.Font = Enum.Font.FredokaOne
		t.Parent = sg
		sg.Parent = cloth
	end
	flag.Parent = m
end

local function taxiOf(player: Player): Model?
	local folder = Workspace:FindFirstChild("PlayerTaxis")
	if not folder then return nil end
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Owner") == player.UserId then return m end
	end
	return nil
end

-- the inviter's rewards from data.refs
local function apply(player: Player)
	local data = PlayerData.Get(player)
	if not data then return end
	local n = if type(data.refs) == "number" then data.refs else 0
	player:SetAttribute("Referrals", n)
	player:SetAttribute("FriendGift", data.friendGift == true)
	if n >= 1 then player:SetAttribute("HornId", FRIEND_HORN) end
	local m = taxiOf(player)
	if n >= FLAG_AT and m then addFlag(m) end
end

-- inviter side: read the mailbox and take in new friends
function ReferralService.claim(player: Player)
	local data = PlayerData.Get(player)
	if not data then return end
	local ok, box = pcall(function() return store:GetAsync(tostring(player.UserId)) end)
	if not ok or type(box) ~= "table" or type(box.total) ~= "number" then return end
	local had = if type(data.refs) == "number" then data.refs else 0
	if box.total <= had then return end
	PlayerData.Set(player, "refs", box.total)
	apply(player)
	local item = if had < 1 and box.total >= 1 then "horn" elseif had < FLAG_AT and box.total >= FLAG_AT then "flag" else nil
	remote:FireClient(player, { type = "Reward", n = box.total, item = item })
end

-- invited side: credit the inviter once (returns the mailbox status, for tests)
function ReferralService.send(player: Player): string?
	local data = PlayerData.Get(player)
	local ref = data and data.ref
	if type(ref) ~= "table" or ref.sent or type(ref.by) ~= "number" then return nil end
	tried[player] = true
	local status = ""
	local ok, err = pcall(function()
		store:UpdateAsync(tostring(ref.by), function(box: any)
			local new, s = credit(box, tostring(player.UserId), today())
			status = s
			return if s == "ok" then new else nil -- nil: no write
		end)
	end)
	if not ok then warn("[Referral] credit failed", err) return nil end
	if status ~= "today" then ref.sent = true end -- over today's cap: next visit tries again
	local inviter = Players:GetPlayerByUserId(ref.by)
	if inviter and status == "ok" then task.spawn(ReferralService.claim, inviter) end
	return status
end

-- invited side: a brand-new profile that came through an invite gets the welcome gift
function ReferralService.welcome(player: Player, by: number)
	local data = PlayerData.Get(player)
	if not data or data.ref ~= nil or by == player.UserId or by <= 0 then return end
	if os.time() - (data.firstJoin or 0) > NEW_SECS then return end
	data.ref = { by = by, secs = 0, sent = false }
	data.friendGift = true
	if type(data.paints) ~= "table" then data.paints = {} end -- PaintService's shape: put the gift on the taxi now
	local e = data.paints[data.taxi]
	if type(e) ~= "table" then e = { have = {} }; data.paints[data.taxi] = e end
	e.on = "FriendYellow"
	apply(player) -- FriendGift attribute -> PaintService repaints
	remote:FireClient(player, { type = "Welcome" })
end

local function inviterOf(player: Player): number?
	for _ = 1, 10 do -- LaunchData can arrive a moment late: look for a few seconds
		if not player.Parent then return nil end
		local jd = player:GetJoinData() :: any
		if type(jd.ReferredByPlayerId) == "number" and jd.ReferredByPlayerId > 0 then return jd.ReferredByPlayerId end
		local id = if type(jd.LaunchData) == "string" then tonumber(string.match(jd.LaunchData, "^ref(%d+)$")) else nil
		if id then return id end
		task.wait(0.5)
	end
	return nil
end

local function joined(player: Player)
	local t0 = os.clock()
	while not player:GetAttribute("DataLoaded") and os.clock() - t0 < 30 and player.Parent do task.wait(0.2) end
	if not player.Parent or not PlayerData.Get(player) then return end
	apply(player)
	local by = inviterOf(player)
	if by then ReferralService.welcome(player, by) end
	ReferralService.claim(player)
end

function ReferralService.Init()
	remote = Remotes.Init({ "Referral" }):FindFirstChild("Referral") :: RemoteEvent
	store = if RunService:IsStudio() then memoryStore() else DataStoreService:GetDataStore("Referrals")
	-- self-check of the mailbox rules
	local b, s = credit(nil, "1", 10)
	assert(s == "ok" and b.total == 1, "Referral: first")
	b, s = credit(b, "1", 10)
	assert(s == "dup" and b.total == 1, "Referral: dup")
	b = credit(b, "2", 10); b, s = credit(b, "3", 10)
	assert(s == "ok" and b.today == 3, "Referral: three")
	b, s = credit(b, "4", 10)
	assert(s == "today" and b.total == 3, "Referral: daily cap")
	b, s = credit(b, "4", 11)
	assert(s == "ok" and b.today == 1 and b.total == 4, "Referral: next day")
	b.total = LIFETIME
	b, s = credit(b, "5", 12)
	assert(s == "full", "Referral: lifetime cap")
end

function ReferralService.Start()
	Players.PlayerAdded:Connect(joined)
	for _, p in Players:GetPlayers() do task.spawn(joined, p) end
	Players.PlayerRemoving:Connect(function(p) tried[p] = nil end)
	-- Studio only (the command bar has its own module copies): ServerStorage.ReferralTest:Invoke(action, ...)
	--   "welcome" player inviterId | "play" player secs (adds play time, sends when due) | "credit" inviterId friendId |
	--   "claim" player | "box" key | "data" player
	if RunService:IsStudio() then
		local test = Instance.new("BindableFunction")
		test.Name = "ReferralTest"
		test.OnInvoke = function(action: string, a: any, b: any): any
			if action == "welcome" then ReferralService.welcome(a, b) return PlayerData.Get(a).ref
			elseif action == "play" then
				local ref = (PlayerData.Get(a) :: any).ref
				ref.secs += b
				return if ref.secs >= PLAY_SECS then ReferralService.send(a) else "waiting"
			elseif action == "credit" then
				local status = ""
				store:UpdateAsync(tostring(a), function(box: any)
					local new, s = credit(box, tostring(b), today())
					status = s
					return if s == "ok" then new else nil
				end)
				return status
			elseif action == "claim" then ReferralService.claim(a) return (PlayerData.Get(a) :: any).refs
			elseif action == "box" then return store:GetAsync(tostring(a))
			elseif action == "data" then return PlayerData.Get(a) end
			return nil
		end
		test.Parent = game:GetService("ServerStorage")
	end
	-- a new taxi (spawn, swap) gets the flag again
	task.spawn(function()
		local folder = Workspace:WaitForChild("PlayerTaxis", 60)
		if not folder then return end
		folder.ChildAdded:Connect(function(m: Instance)
			task.defer(function()
				local owner = Players:GetPlayerByUserId(m:GetAttribute("Owner") :: number? or 0)
				if owner and m.Parent then apply(owner) end
			end)
		end)
	end)
	-- play time of invited friends, and the inviters' mailbox
	local STEP = 10
	local sinceClaim = 0
	while true do
		task.wait(STEP)
		sinceClaim += STEP
		for _, p in Players:GetPlayers() do
			local data = PlayerData.Get(p)
			local ref = data and data.ref
			if type(ref) == "table" and not ref.sent then
				ref.secs = (ref.secs or 0) + STEP
				if ref.secs >= PLAY_SECS and not tried[p] then task.spawn(ReferralService.send, p) end
			end
			if sinceClaim >= CLAIM_EVERY then task.spawn(ReferralService.claim, p) end
		end
		if sinceClaim >= CLAIM_EVERY then sinceClaim = 0 end
	end
end

return ReferralService
