--!strict
-- LobbyService (SERVER): makes the builder's Sky Lobby work. Everything hangs on the invisible parts in
-- Map.Lobby.Anchors (named in the lobby plan):
--   LobbyShop / LobbyArmory / LobbyLocker / LobbyTraining: a prompt that opens the Shop / Loadout / Locker /
--     Mastery screen (the client opens it: LobbyController, attribute OpenScreen on the prompt).
--   LobbyCampfire: a prompt that turns AFK mode on and off (attribute Action = "AFK").
--   TimerBoard: shows what the next match is doing.   BoardWins / BoardLevel: the top 10 of all players
--   (OrderedDataStore, refreshed every Config.BoardRefresh seconds).   MasteryBoard: a sign for the training yard.
--   LobbyBalcony: MatchService puts knocked-out players here while a match is on, so they can watch it.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local MapInfo = require(Shared.MapInfo)

local LobbyService = {}

local CREAM = Color3.fromRGB(246, 228, 190)
local GOLD = Color3.fromRGB(243, 199, 90)
local INK = Color3.fromRGB(43, 30, 20)
local TITLE_FONT = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
local BODY_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)

-- anchor name -> what its prompt does
local STATIONS: { [string]: { action: string, object: string, screen: string? } } = {
	LobbyShop = { action = "Open", object = "SHOP", screen = "ShopCrates" },
	LobbyArmory = { action = "Choose weapons", object = "ARMORY", screen = "Loadout" },
	LobbyLocker = { action = "Open", object = "LOCKER", screen = "Locker" },
	LobbyTraining = { action = "Open", object = "WEAPON MASTERY", screen = "Mastery" },
	LobbyCampfire = { action = "Rest (AFK on / off)", object = "CAMPFIRE" },
}

local anchors: Instance? = nil
local match: Instance
local spawnPoint: Vector3 = Vector3.zero
local timerText: TextLabel? = nil
local boards: { [string]: { rows: { { name: TextLabel, value: TextLabel } } } } = {}
local stores: { [string]: OrderedDataStore } = {}
local names: { [number]: string } = {}

local function anchor(name: string): BasePart?
	local a = anchors and anchors:FindFirstChild(name)
	return if a and a:IsA("BasePart") then a else nil
end

-- A SurfaceGui on the board face that looks at the spawn plaza.
local function surface(part: BasePart, title: string): Frame
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Board"
	local toSpawn = spawnPoint - part.Position
	gui.Face = if part.CFrame.LookVector:Dot(toSpawn) >= 0 then Enum.NormalId.Front else Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0.3
	gui.MaxDistance = 160
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.05, 0)
	pad.PaddingBottom = UDim.new(0.05, 0)
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.Parent = frame
	local head = Instance.new("TextLabel")
	head.Name = "Title"
	head.BackgroundTransparency = 1
	head.Size = UDim2.fromScale(1, 0.2)
	head.FontFace = TITLE_FONT
	head.Text = title
	head.TextColor3 = GOLD
	head.TextScaled = true
	head.TextStrokeColor3 = INK
	head.TextStrokeTransparency = 0.2
	head.Parent = frame
	gui.Parent = part
	return frame
end

local function label(parent: Instance, name: string, position: UDim2, size: UDim2, xAlign: Enum.TextXAlignment, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Position = position
	l.Size = size
	l.FontFace = BODY_FONT
	l.Text = ""
	l.TextColor3 = color or CREAM
	l.TextScaled = true
	l.TextXAlignment = xAlign
	l.TextStrokeColor3 = INK
	l.TextStrokeTransparency = 0.35
	l.Parent = parent
	return l
end

local function makePrompts()
	for anchorName, info in STATIONS do
		local part = anchor(anchorName)
		if not part then
			warn("[LobbyService] no anchor " .. anchorName)
			continue
		end
		local p = Instance.new("ProximityPrompt")
		p.Name = "StationPrompt"
		p.ActionText = info.action
		p.ObjectText = info.object
		p.HoldDuration = 0
		p.MaxActivationDistance = 14
		p.RequiresLineOfSight = false
		p.KeyboardKeyCode = Enum.KeyCode.E
		p.GamepadKeyCode = Enum.KeyCode.ButtonX
		if info.screen then p:SetAttribute("OpenScreen", info.screen) else p:SetAttribute("Action", "AFK") end
		p.Parent = part
	end
end

local function drawTimer()
	if not timerText then return end
	local state = match:GetAttribute("State")
	local text: string
	if state == "Lobby" then
		text = "WAITING FOR PLAYERS"
	elseif state == "Intermission" then
		text = "STARTS IN " .. tostring(match:GetAttribute("Countdown") or 0)
	elseif state == "Countdown" then
		text = "GET READY!"
	elseif state == "Playing" then
		text = "FIGHT ON! " .. tostring(match:GetAttribute("Alive") or 0) .. " LEFT"
	else
		local winner = (match:GetAttribute("Winner") :: string?) or ""
		text = if winner ~= "" then (winner:upper() .. " WINS!") else "MATCH OVER"
	end
	timerText.Text = text
end

local function makeBoards()
	local timer = anchor("TimerBoard")
	if timer then
		local f = surface(timer, "NEXT MATCH")
		timerText = label(f, "Status", UDim2.fromScale(0, 0.3), UDim2.fromScale(1, 0.35), Enum.TextXAlignment.Center)
		local hint = label(f, "Hint", UDim2.fromScale(0, 0.75), UDim2.fromScale(1, 0.18), Enum.TextXAlignment.Center, GOLD)
		hint.Text = "Rest at the campfire to skip a match"
	end
	local mastery = anchor("MasteryBoard")
	if mastery then
		local f = surface(mastery, "WEAPON MASTERY")
		local l = label(f, "Hint", UDim2.fromScale(0, 0.35), UDim2.fromScale(1, 0.4), Enum.TextXAlignment.Center)
		l.Text = "See how good you are with each weapon"
	end
	for boardName, title in { BoardWins = "MOST WINS", BoardLevel = "HIGHEST LEVEL" } do
		local part = anchor(boardName)
		if not part then continue end
		local f = surface(part, title)
		local rows = {}
		for i = 1, 10 do
			local y = 0.22 + (i - 1) * 0.078
			local rank = label(f, "Rank" .. i, UDim2.fromScale(0, y), UDim2.fromScale(0.1, 0.07), Enum.TextXAlignment.Left, GOLD)
			rank.Text = tostring(i) .. "."
			local n = label(f, "Name" .. i, UDim2.fromScale(0.11, y), UDim2.fromScale(0.62, 0.07), Enum.TextXAlignment.Left)
			local v = label(f, "Value" .. i, UDim2.fromScale(0.74, y), UDim2.fromScale(0.26, 0.07), Enum.TextXAlignment.Right, GOLD)
			table.insert(rows, { name = n, value = v })
		end
		boards[boardName] = { rows = rows }
	end
end

local function nameOf(userId: number): string
	if names[userId] then return names[userId] end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return p.DisplayName
	end
	local ok, infos = pcall(function() return UserService:GetUserInfosByUserIdsAsync({ userId }) end)
	local name = if ok and infos and infos[1] then infos[1].DisplayName else ("Player " .. userId)
	names[userId] = name
	return name
end

local function key(userId: number): string
	return "Player_" .. userId
end

-- Write one player's numbers to the ordered stores (wins, and XP for the level board).
local function push(player: Player)
	if player:GetAttribute("DataLoaded") ~= true or player.UserId <= 0 then return end
	-- numbers changed by the admin panel never go on the public boards
	if player:GetAttribute("AdminTouched") == true then return end
	local wins = math.floor((player:GetAttribute("Wins") :: number?) or 0)
	local xp = math.floor((player:GetAttribute("XP") :: number?) or 0)
	if stores.Wins then pcall(function() stores.Wins:SetAsync(key(player.UserId), wins) end) end
	if stores.XP then pcall(function() stores.XP:SetAsync(key(player.UserId), xp) end) end
end

local function fill(boardName: string, entries: { { userId: number, value: number } }, format: (number) -> string)
	local board = boards[boardName]
	if not board then return end
	for i, row in board.rows do
		local e = entries[i]
		if e then
			row.name.Text = nameOf(e.userId)
			row.value.Text = format(e.value)
		else
			row.name.Text = "-"
			row.value.Text = ""
		end
	end
end

local function read(store: OrderedDataStore?): { { userId: number, value: number } }?
	if not store then return nil end
	local ok, pages = pcall(function() return store:GetSortedAsync(false, 10) end)
	if not ok or not pages then return nil end
	local list = {}
	for _, item in (pages :: any):GetCurrentPage() do
		local id = tonumber(string.match(item.key, "%d+"))
		if id then table.insert(list, { userId = id, value = item.value }) end
	end
	return if #list > 0 then list else nil
end

-- Without the stores (no API access), the boards show the players in this server.
local function local_(attribute: string): { { userId: number, value: number } }
	local list = {}
	for _, p in Players:GetPlayers() do
		table.insert(list, { userId = p.UserId, value = (p:GetAttribute(attribute) :: number?) or 0 })
	end
	table.sort(list, function(a, b) return a.value > b.value end)
	return list
end

local function refreshBoards()
	for _, p in Players:GetPlayers() do push(p) end
	fill("BoardWins", read(stores.Wins) or local_("Wins"), function(v) return tostring(v) end)
	fill("BoardLevel", read(stores.XP) or local_("XP"), function(v) return "LVL " .. (Config.LevelFor(v)) end)
end

function LobbyService.Init()
	match = ReplicatedStorage:WaitForChild("Match")
	local lobby = MapInfo.Map():FindFirstChild("Lobby")
	anchors = lobby and lobby:FindFirstChild("Anchors")
	if not anchors then
		warn("[LobbyService] the map has no Lobby.Anchors: the Sky Lobby is not wired")
		return
	end
	local s = anchor("LobbySpawn")
	spawnPoint = if s then s.Position else Vector3.zero
	local suffix = if RunService:IsStudio() then "_Studio" else ""
	for statName, storeName in { Wins = "MLS_BoardWins_v1", XP = "MLS_BoardXP_v1" } do
		local ok, store = pcall(function() return DataStoreService:GetOrderedDataStore(storeName .. suffix) end)
		if ok then stores[statName] = store end
	end
end

function LobbyService.Start()
	if not anchors then return end
	makePrompts()
	makeBoards()
	for _, a in { "State", "Countdown", "Alive", "Winner" } do
		match:GetAttributeChangedSignal(a):Connect(drawTimer)
	end
	drawTimer()
	Players.PlayerRemoving:Connect(push)
	while true do
		refreshBoards()
		task.wait(Config.BoardRefresh)
	end
end

return LobbyService
