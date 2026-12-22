--!strict
-- LeaderboardService (server; Lobby, Free Roam, Sea Road Dash, Racing): the light weekly boards. Three boards, one
-- OrderedDataStore per board per week ("LB_<board>_<week>", week = os.time() // 604800, the UTC week; old weeks are
-- simply never read again):
--   coins = Free Roam coins earned from fares this week (adds up), bike = best Sea Road Dash run (points, higher wins),
--   race  = best Racing lap (centiseconds, LOWER wins),
--   winE / winM / winH = Racing wins against the bots on EASY / MEDIUM / HARD (adds up; RaceService submits 1 per paid 1st place).
-- ONLY the score paths write: TaxiService, BikeService and RaceService call LeaderboardService.submit(player, board, n).
-- A player who touched the admin panel (attribute AdminTouched) never gets an entry. A write happens only when the
-- value improves, is kept in memory and flushed at most every 20 s per player (and when they leave), so requests stay
-- far below the Roblox limits. The client can only ask ("get"); it sends no text and no numbers.
-- Kind by design: the client gets the top 10 and the player's OWN rank ("You: #47"), never anyone below the player.
-- Names are the players' DisplayNames (Roblox already filters them). Studio: if DataStore access is off, a small
-- in-memory store is used instead (like PlayerData). Remote "Board": client -> { action = "get" };
-- server -> { type = "Boards", secs = seconds to the weekly reset, boards = { {id, title, sub, kind, rows, you} } }.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local UserService = game:GetService("UserService")
local ServerStorage = game:GetService("ServerStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)

local WEEK = 604800
local FLUSH_EVERY = 20 -- seconds between writes per player
local CACHE_FOR = 90 -- seconds a scanned top list is reused by every player
local SCAN = 200 -- entries scanned per board (two pages); an own rank past this shows as "200+"
local SHOW = 10

type Board = { id: string, title: string, sub: string, asc: boolean, kind: string }
local BOARDS: { Board } = {
	{ id = "coins", title = "FREE ROAM", sub = "Coins from fares", asc = false, kind = "coins" },
	{ id = "bike", title = "SEA ROAD DASH", sub = "Best run", asc = false, kind = "points" },
	{ id = "race", title = "RACING", sub = "Best lap", asc = true, kind = "time" },
	{ id = "winE", title = "RACE WINS EASY", sub = "Wins on EASY", asc = false, kind = "wins" },
	{ id = "winM", title = "RACE WINS MEDIUM", sub = "Wins on MEDIUM", asc = false, kind = "wins" },
	{ id = "winH", title = "RACE WINS HARD", sub = "Wins on HARD", asc = false, kind = "wins" },
}
local BOARD_BY_ID: { [string]: Board } = {}
for _, b in BOARDS do BOARD_BY_ID[b.id] = b end

type State = { week: number, v: { [string]: number }, ok: { [string]: boolean }, loading: { [string]: boolean }, dirty: { [string]: boolean }, last: number }
type Entry = { userId: number, value: number }
type Cached = { week: number, t: number, list: { Entry }, busy: boolean }

local LeaderboardService = {}
local remote: RemoteEvent
local states: { [Player]: State } = {}
local cache: { [string]: Cached } = {}
local names: { [number]: string } = {}
local useMemory = false
local memory: { [string]: { [string]: number } } = {}

local function week(): number
	return os.time() // WEEK
end

local function storeName(id: string, w: number): string
	return "LB_" .. id .. "_" .. w
end

-- ---- storage: OrderedDataStore in pcall, with the Studio-only memory fallback -------------------------------------
local function failed(err: any)
	if RunService:IsStudio() then
		useMemory = true -- no DataStore access in this Studio: keep going in memory
	else
		warn("[Leaderboard] DataStore error:", err)
	end
end

-- (ok, value); value 0 when the player has no entry yet
local function storeGet(name: string, key: string): (boolean, number)
	if not useMemory then
		local ok, v = pcall(function() return DataStoreService:GetOrderedDataStore(name):GetAsync(key) end)
		if ok then return true, if type(v) == "number" then v else 0 end
		failed(v)
	end
	if useMemory then return true, (memory[name] and memory[name][key]) or 0 end
	return false, 0
end

local function storeSet(name: string, key: string, value: number): boolean
	if not useMemory then
		local ok, err = pcall(function() DataStoreService:GetOrderedDataStore(name):SetAsync(key, value) end)
		if ok then return true end
		failed(err)
	end
	if useMemory then
		memory[name] = memory[name] or {}
		memory[name][key] = value
		return true
	end
	return false
end

-- up to SCAN best entries (best first), or nil on a store error
local function storeTop(name: string, asc: boolean): { Entry }?
	local out: { Entry } = {}
	if not useMemory then
		local ok, err = pcall(function()
			local pages = DataStoreService:GetOrderedDataStore(name):GetSortedAsync(asc, 100)
			for _ = 1, SCAN // 100 do
				for _, e in pages:GetCurrentPage() do
					local id = tonumber(e.key)
					if id and type(e.value) == "number" then table.insert(out, { userId = id, value = e.value }) end
				end
				if pages.IsFinished then break end
				pages:AdvanceToNextPageAsync()
			end
		end)
		if ok then return out end
		failed(err)
		out = {}
	end
	if useMemory then
		for k, v in memory[name] or {} do table.insert(out, { userId = tonumber(k) :: number, value = v }) end
		table.sort(out, function(a, b) if a.value ~= b.value then return if asc then a.value < b.value else a.value > b.value end return a.userId < b.userId end)
		return out
	end
	return nil
end

-- ---- each player's own numbers for this week ---------------------------------------------------------------------
local function stateOf(player: Player): State
	local s = states[player]
	if not s or s.week ~= week() then
		s = { week = week(), v = {}, ok = {}, loading = {}, dirty = {}, last = 0 }
		states[player] = s
	end
	return s
end

-- load the player's stored value for a board once; false if the store could not be read (nothing is written then)
local function ensure(player: Player, s: State, id: string): boolean
	if s.ok[id] then return true end
	if s.loading[id] then
		while s.loading[id] do task.wait(0.1) end
		return s.ok[id] == true
	end
	s.loading[id] = true
	local ok, v = storeGet(storeName(id, s.week), tostring(player.UserId))
	if ok then s.v[id] = v; s.ok[id] = true end
	s.loading[id] = false
	return ok
end

local function flush(player: Player, s: State)
	if player:GetAttribute("AdminTouched") == true then s.dirty = {} return end
	for id in s.dirty do
		if storeSet(storeName(id, s.week), tostring(player.UserId), s.v[id]) then s.dirty[id] = nil end
	end
	s.last = os.clock()
end

-- called by the score paths only. coins and the win boards: add n; bike: best points; race: best lap in centiseconds (lower is better)
function LeaderboardService.submit(player: Player, id: string, value: number)
	local board = BOARD_BY_ID[id]
	if not board or player:GetAttribute("AdminTouched") == true then return end
	if not RemoteGuard.IsNumber(value, 1, 1e9) then return end
	value = math.floor(value)
	task.spawn(function()
		local s = stateOf(player)
		if not ensure(player, s, id) then return end
		local cur = s.v[id]
		if id == "coins" or board.kind == "wins" then
			s.v[id] = cur + value
		elseif board.asc then
			if cur ~= 0 and value >= cur then return end
			s.v[id] = value
		else
			if value <= cur then return end
			s.v[id] = value
		end
		s.dirty[id] = true
	end)
end

-- ---- the top list, shared by every player and kept for CACHE_FOR seconds ------------------------------------------
local function scan(board: Board): Cached?
	local w = week()
	local c = cache[board.id]
	if c and c.week == w and os.clock() - c.t < CACHE_FOR then return c end
	if c and c.busy then
		while c.busy do task.wait(0.1) end
		return c
	end
	c = c or { week = w, t = 0, list = {}, busy = false }
	c.busy = true
	local list = storeTop(storeName(board.id, w), board.asc)
	if list then c.list = list; c.week = w; c.t = os.clock() end
	c.busy = false
	cache[board.id] = c
	return if list then c else nil
end

local function resolveNames(ids: { number })
	local need: { number } = {}
	for _, id in ids do
		local p = Players:GetPlayerByUserId(id)
		if p then names[id] = p.DisplayName elseif not names[id] then table.insert(need, id) end
	end
	if #need == 0 then return end
	local ok, infos = pcall(function() return UserService:GetUserInfosByUserIdsAsync(need) end)
	if ok then
		for _, info in infos do names[info.Id] = info.DisplayName end
	end
end

local function boardFor(player: Player, board: Board, s: State): { [string]: any }
	local uid = player.UserId
	ensure(player, s, board.id)
	local c = scan(board)
	local merged: { Entry } = {}
	local full = false
	if c then
		for _, e in c.list do if e.userId ~= uid then table.insert(merged, e) end end
		full = #c.list >= SCAN
	end
	local mine = s.v[board.id] or 0
	if mine > 0 then table.insert(merged, { userId = uid, value = mine }) end
	local asc = board.asc
	table.sort(merged, function(a, b)
		if a.value ~= b.value then return if asc then a.value < b.value else a.value > b.value end
		return a.userId < b.userId
	end)
	local ids: { number } = {}
	local rows = {}
	for i = 1, math.min(SHOW, #merged) do table.insert(ids, merged[i].userId) end
	resolveNames(ids)
	for i = 1, math.min(SHOW, #merged) do
		local e = merged[i]
		table.insert(rows, { rank = i, name = names[e.userId] or "Player", value = e.value, me = e.userId == uid })
	end
	local you: { [string]: any }? = nil
	if mine > 0 then
		local rank = 0
		for i, e in merged do if e.userId == uid then rank = i break end end
		you = { value = mine, rank = rank, beyond = full and rank > SCAN }
	end
	return { id = board.id, title = board.title, sub = board.sub, kind = board.kind, rows = rows, you = you }
end

local function send(player: Player)
	local s = stateOf(player)
	local out = {}
	for _, b in BOARDS do table.insert(out, boardFor(player, b, s)) end
	remote:FireClient(player, { type = "Boards", secs = (week() + 1) * WEEK - os.time(), boards = out })
end

-- Studio test helper (memory store only, never the real one): put a made-up player on a board
function LeaderboardService.testSeed(userId: number, name: string, id: string, value: number)
	assert(RunService:IsStudio(), "Studio only")
	useMemory = true
	names[userId] = name
	storeSet(storeName(id, week()), tostring(userId), value)
	cache[id] = nil
end

function LeaderboardService.Init()
	remote = Remotes.Init({ "Board" }):FindFirstChild("Board") :: RemoteEvent
end

function LeaderboardService.Start()
	if RunService:IsStudio() then
		-- test hook: a Studio test script reaches THIS module instance through ServerStorage.LeaderboardTest:Invoke("testSeed", ...)
		local hook = Instance.new("BindableFunction")
		hook.Name = "LeaderboardTest"
		hook.OnInvoke = function(fn: string, ...: any)
			if fn == "testSeed" then LeaderboardService.testSeed(...) elseif fn == "submit" then LeaderboardService.submit(...) end
		end
		hook.Parent = ServerStorage
	end
	RemoteGuard.Bind(remote, {
		minInterval = 1,
		validate = function(_, msg: any) return type(msg) == "table" and msg.action == "get" end,
		handler = function(player: Player) send(player) end,
	})
	Players.PlayerRemoving:Connect(function(p)
		local s = states[p]
		if s then flush(p, s) end
		states[p] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(FLUSH_EVERY)
			for p, s in states do
				if next(s.dirty) and os.clock() - s.last >= FLUSH_EVERY then flush(p, s) end
			end
		end
	end)
	game:BindToClose(function()
		for p, s in states do flush(p, s) end
	end)
end

return LeaderboardService
