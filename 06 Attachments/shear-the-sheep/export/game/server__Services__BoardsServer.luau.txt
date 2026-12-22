--!strict
-- BoardsServer: the three lobby leaderboards. Sheep Sheared and Wins show everyone. Fastest Clears shows friends and your own best, as the GDD asks,
-- so paid items never decide a global speed race. Studio has no ordered stores, so it shows the players in the server.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Progression = require(script.Parent.ProgressionServer)

local Boards = {}

local STORES = { SheepSheared = "BoardSheep", Wins = "BoardWins", FastestClear = "BoardFastest" }
local ordered: { [string]: any } = {}
local nameCache: { [number]: string } = {}

local function nameOf(id: number): string
	if nameCache[id] then return nameCache[id] end
	local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(id) end)
	nameCache[id] = if ok then n else "Player"
	return nameCache[id]
end

local function fmt(stat: string, v: number): string
	if stat == "FastestClear" then return string.format("%d:%02d:%02d", v // 3600, (v % 3600) // 60, v % 60) end
	return tostring(v)
end

local function write(boardName: string, stat: string, rows: { { number } })
	local md = workspace.Lobby.Stations:FindFirstChild(boardName)
	local face = md and md:FindFirstChild("Rows")
	local g = face and face:FindFirstChildOfClass("SurfaceGui")
	local w = g and g:FindFirstChild("Window")
	if not w then return end
	for i = 1, 10 do
		local r = w:FindFirstChild(string.format("Row%02d", i))
		local row = rows[i]
		local n, v = if row then nameOf(row[1]) else "---", if row then fmt(stat, row[2]) else "---"
		for _, k in { "NameLabel", "NameLabelShadow" } do
			local l = r:FindFirstChild(k)
			if l then l.Text = n end
		end
		for _, k in { "ValueLabel", "ValueLabelShadow" } do
			local l = r:FindFirstChild(k)
			if l then l.Text = v end
		end
	end
end

local function statOf(d: any, stat: string): number
	if stat == "SheepSheared" then return d.stats.sheep end
	if stat == "Wins" then return d.stats.wins end
	return d.stats.best
end

local function submit(player: Player)
	local d = Progression.Data(player)
	if not d then return end
	for stat, store in ordered do
		local v = statOf(d, stat)
		if v > 0 then pcall(function() store:SetAsync(tostring(player.UserId), v) end) end
	end
end

local function top(stat: string, ascending: boolean, n: number): { { number } }
	local out = {}
	local store = ordered[stat]
	if store then
		local ok, pages = pcall(function() return store:GetSortedAsync(ascending, n) end)
		if ok then
			for _, e in pages:GetCurrentPage() do table.insert(out, { tonumber(e.key) :: number, e.value }) end
		end
	else
		for _, p in Players:GetPlayers() do
			local d = Progression.Data(p)
			if d and statOf(d, stat) > 0 then table.insert(out, { p.UserId, statOf(d, stat) }) end
		end
		table.sort(out, function(a, b)
			if ascending then return a[2] < b[2] end
			return a[2] > b[2]
		end)
	end
	return out
end

local function friendsBoard(player: Player)
	local d = Progression.Data(player)
	if not d then return end
	local rows = top("FastestClear", true, 100)
	local friends: { [number]: boolean } = {}
	local ok, pages = pcall(function() return Players:GetFriendsAsync(player.UserId) end)
	if ok then
		for _, f in pages:GetCurrentPage() do friends[f.Id] = true end
	end
	local out: { any } = {}
	local mine = false
	for _, r in rows do
		if friends[r[1]] or r[1] == player.UserId then
			table.insert(out, { nameOf(r[1]), fmt("FastestClear", r[2]) })
			if r[1] == player.UserId then mine = true end
		end
	end
	if not mine and d.stats.best > 0 then table.insert(out, 1, { player.DisplayName, fmt("FastestClear", d.stats.best) }) end
	Remotes.Get("Boards"):FireClient(player, out)
end

local function refresh()
	write("BoardSheep", "SheepSheared", top("SheepSheared", false, 10))
	write("BoardWins", "Wins", top("Wins", false, 10))
end

function Boards.Init()
	if not RunService:IsStudio() then
		for stat, name in STORES do ordered[stat] = DataStoreService:GetOrderedDataStore(name) end
	end
end

function Boards.Start()
	Progression.Loaded:Connect(function(player)
		task.spawn(submit, player)
		task.spawn(friendsBoard, player)
		refresh()
	end)
	task.spawn(function()
		while true do
			task.wait(120)
			refresh()
		end
	end)
end

return Boards
