--!strict
-- LobbyService (server, every mode): travel between the modes, and party travel with friends.
-- Public servers of the root place run Free Roam (PlaceConfig.pick), so a new player drives at once. The MODES button
-- (LobbyController) and the glowing portal on the Raml Station square (Free Roam) ask to go to a mode:
--   Free Roam ("Lobby" is the old name for it): the root place, a public server, where Roblox's Join can follow friends.
--   any other mode: a reserved server of the root place (TeleportOptions.ReservedServerId, a GUID) with { mode } as
--   teleport data (Main reads it). Players leaving this server for the same mode share one reserved server until it is
--   full, so a race has opponents. A mode with its own place in PlaceConfig.PLACES goes there instead.
-- Party travel: when a player picks a mode, their Roblox friends in this server get a "Go with <name>?" card. When all
-- have answered (or after ASK_TIME), the player and every friend who said yes go in ONE TeleportAsync and land together.
-- LobbyService.TravelParty(players, mode, data) is that last step, for other services: data.private = true gives the
-- group a fresh reserved server of their own (a private race with friends).
-- Teleport data is hints only (mode, plus AnalyticsService's session info per player); coins load from the data store.
-- Teleports do not work inside Studio: a test started from the Studio plugin "Alexandria Modes" is ended instead with
-- the chosen mode (the plugin starts a new test in it); any other Studio test tells the client so.
-- Remote "Lobby": client -> { mode } | { answer = leaderUserId, yes = boolean }
--   server -> { type = "Going", mode } | { type = "NoTeleport", mode, why = "studio" | "failed" }
--           | { type = "Waiting", mode } (to the picker: friends were asked) | { type = "Invite", from, id, mode }
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlaceConfig = require(ReplicatedStorage.Shared.PlaceConfig)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local AnalyticsService = require(script.Parent.AnalyticsService)

local LobbyService = {}
local MODES = { Lobby = true, FreeRoam = true, Bike = true, Checkpoint = true, Racing = true }
local ASK_TIME = 8 -- seconds friends have to answer "Go with <name>?"
local remote: RemoteEvent
local going: { [any]: boolean } = {}
local codes: { [string]: string } = {} -- mode -> reserved server id, shared by this server's players
type Ask = { mode: string, asked: { [any]: boolean }, yes: { any } }
local asks: { [any]: Ask } = {} -- the player who picked -> friends asked and who said yes
local friendCache: { [string]: boolean } = {}

local function send(player: any, msg: { [string]: any })
	if typeof(player) == "Instance" and player.Parent then remote:FireClient(player, msg) end
end

-- are these two Roblox friends? (a web call, cached; a test may replace it)
function LobbyService.IsFriend(a: Player, b: Player): boolean
	local key = math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)
	if friendCache[key] == nil then
		local ok, yes = pcall(function() return a:IsFriendsWithAsync(b.UserId) end)
		if not ok then return false end
		friendCache[key] = yes == true
	end
	return friendCache[key]
end

-- send these players together to a mode in ONE teleport. Returns false when nobody could go (Studio, or all failed).
function LobbyService.TravelParty(players: { Player }, mode: string, data: { [string]: any }?): boolean
	if mode == "Lobby" then mode = "FreeRoam" end
	local group = {}
	for _, p in players do
		if p.Parent and not going[p] then going[p] = true; table.insert(group, p) end
	end
	if #group == 0 then return false end
	if RunService:IsStudio() then
		for _, p in group do going[p] = nil end
		local sts = game:GetService("StudioTestService")
		local ok, args = pcall(function() return sts:GetTestArgs() end)
		if ok and type(args) == "table" and args.alexandriaModes then
			for _, p in group do send(p, { type = "Going", mode = mode }) end
			task.wait(0.8) -- let them read "Off to ..."
			sts:EndTest({ mode = mode }) -- the plugin restarts the test in this mode
		else
			for _, p in group do send(p, { type = "NoTeleport", mode = mode, why = "studio" }) end
		end
		return false
	end
	for _, p in group do send(p, { type = "Going", mode = mode }) end
	local root = if PlaceConfig.PLACES.Lobby ~= 0 then PlaceConfig.PLACES.Lobby else game.PlaceId -- 0 = this place is the root
	local own = PlaceConfig.PLACES[mode]
	local private = if data and data.private == true then HttpService:GenerateGUID(false) else nil
	for attempt = 1, 3 do
		local here = {}
		for _, p in group do if p.Parent then table.insert(here, p) end end
		if #here == 0 then return false end
		local ok, err = pcall(function()
			local td: { [string]: any } = if data then table.clone(data) else {}
			td.mode = mode
			td.party = {}
			for _, p in here do td.party[tostring(p.UserId)] = AnalyticsService.Carry(p) end
			local opts = Instance.new("TeleportOptions")
			opts:SetTeleportData(td)
			local target = root
			if own and own ~= 0 then
				target = own
			elseif mode ~= "FreeRoam" then
				if not private and not codes[mode] then codes[mode] = HttpService:GenerateGUID(false) end
				opts.ReservedServerId = private or codes[mode]
			end
			TeleportService:TeleportAsync(target, here, opts)
		end)
		if ok then return true end
		warn("[Lobby] teleport failed", mode, attempt, err)
		if private then private = HttpService:GenerateGUID(false) else codes[mode] = nil end -- full or gone: a new one
		task.wait(attempt)
	end
	for _, p in group do
		going[p] = nil
		send(p, { type = "NoTeleport", mode = mode, why = "failed" })
	end
	return false
end

-- friends asked are done (or time is up): the picker and every friend who said yes go together
local function go(leader: any)
	local ask = asks[leader]
	if not ask then return end
	asks[leader] = nil
	local group = { leader }
	for _, p in ask.yes do table.insert(group, p) end
	LobbyService.TravelParty(group, ask.mode)
end

-- a player picked a mode: ask their friends in this server, or go at once when there are none
local function pick(player: any, mode: string, everyone: { any })
	if mode == "Lobby" then mode = "FreeRoam" end
	if mode == PlaceConfig.mode() or going[player] or asks[player] then return end
	local ask: Ask = { mode = mode, asked = {}, yes = {} }
	for _, p in everyone do
		if p ~= player and not going[p] and LobbyService.IsFriend(player, p) then ask.asked[p] = true end
	end
	if next(ask.asked) == nil then LobbyService.TravelParty({ player }, mode) return end
	asks[player] = ask
	send(player, { type = "Waiting", mode = mode })
	for p in ask.asked do send(p, { type = "Invite", from = player.DisplayName, id = player.UserId, mode = mode }) end
	task.delay(ASK_TIME, go, player)
end

-- a friend answered the card
local function answer(friend: any, leaderId: number, yes: boolean)
	for leader, ask in asks do
		if leader.UserId == leaderId and ask.asked[friend] then
			ask.asked[friend] = nil
			if yes then table.insert(ask.yes, friend) end
			if next(ask.asked) == nil then go(leader) end
			return
		end
	end
end
LobbyService._pick, LobbyService._answer, LobbyService._asks = pick, answer, asks -- for the Studio test only

function LobbyService.Init()
	remote = Remotes.Init({ "Lobby" }):FindFirstChild("Lobby") :: RemoteEvent
end

-- a spot on the Raml Station square (road piece 21), or nil when the slice is missing
local function square(offset: CFrame): CFrame?
	local road = Workspace:FindFirstChild("SeaFrontSlice") and (Workspace :: any).SeaFrontSlice:FindFirstChild("Road")
	if not road then return nil end
	for _, m in road:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Index") == 21 then return m:GetPivot() * offset end
	end
	return nil
end

-- Free Roam: a glowing ring on the square; its prompt opens the MODES cards (LobbyController)
local function portal()
	local at = square(CFrame.new(58, 0, -6))
	if not at then return end
	local ring = Instance.new("Part")
	ring.Name = "ModesPortal"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.6, 12, 12)
	ring.CFrame = (at :: CFrame) * CFrame.new(0, 6.5, 0) * CFrame.Angles(0, math.rad(90), 0)
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 205, 40)
	ring.Transparency = 0.35
	ring.Anchored = true; ring.CanCollide = false; ring.CanTouch = false; ring.CastShadow = false
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(10, 2.5); sign.StudsOffset = Vector3.new(0, 8, 0); sign.MaxDistance = 120; sign.AlwaysOnTop = false
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = Enum.Font.FredokaOne
	t.Text = "MORE GAMES"; t.TextColor3 = Color3.fromRGB(255, 205, 40); t.TextStrokeTransparency = 0
	t.Parent = sign
	sign.Parent = ring
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ModesPortal"
	prompt.ActionText = "Play"; prompt.ObjectText = "More games"
	prompt.HoldDuration = 0; prompt.MaxActivationDistance = 14; prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = ring
	ring.Parent = Workspace
end

function LobbyService.Start()
	local mode = PlaceConfig.mode()
	local spot = square(CFrame.new(58, 0.2, 20))
	if spot and mode == "Lobby" then -- the old lobby (a fallback only: Studio tests, or a Lobby place in PLACES)
		for _, s in Workspace:GetChildren() do
			if s:IsA("SpawnLocation") then s.Enabled = false end
		end
		local s = Instance.new("SpawnLocation")
		s.Name = "LobbySpawn"
		s.Size = Vector3.new(10, 1, 10)
		s.CFrame = spot :: CFrame
		s.Anchored = true; s.CanCollide = false; s.CanQuery = false; s.Transparency = 1; s.Duration = 0
		local decal = s:FindFirstChildOfClass("Decal")
		if decal then decal:Destroy() end
		s.Parent = Workspace
	end
	if mode == "FreeRoam" then portal() end
	TeleportService.TeleportInitFailed:Connect(function(player: Player, _, message: string)
		going[player] = nil
		warn("[Lobby] teleport init failed:", message)
		send(player, { type = "NoTeleport", mode = "", why = "failed" })
	end)
	RemoteGuard.Bind(remote, {
		minInterval = 0.5,
		validate = function(_, msg: any)
			if type(msg) ~= "table" then return false end
			if msg.answer ~= nil then return type(msg.answer) == "number" and type(msg.yes) == "boolean" end
			return type(msg.mode) == "string" and MODES[msg.mode] == true
		end,
		handler = function(player: Player, msg: any)
			if msg.answer ~= nil then answer(player, msg.answer, msg.yes) else pick(player, msg.mode, Players:GetPlayers()) end
		end,
	})
	Players.PlayerRemoving:Connect(function(p)
		going[p] = nil
		asks[p] = nil
	end)
end

return LobbyService
