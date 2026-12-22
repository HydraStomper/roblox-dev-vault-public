--!strict
-- LobbyUI: Lobby HUD, Create Party, Past Runs, Daily Reward, Gem Perks. Play walks the player to the nearest free pad for them.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local UI = Shared:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local ClassesUI = require(UI:WaitForChild("ClassesUI"))
local InventoryUI = require(UI:WaitForChild("InventoryUI"))
local CosmeticShopUI = require(UI:WaitForChild("CosmeticShopUI"))
local IndexUI = require(UI:WaitForChild("IndexUI"))
local RobuxUI = require(UI:WaitForChild("RobuxUI"))
local SettingsUI = require(UI:WaitForChild("SettingsUI"))
local GuideLine = require(UI:WaitForChild("GuideLine"))
local Billboards = require(UI:WaitForChild("Billboards"))
local PromptUI = require(UI:WaitForChild("PromptUI"))
local Notify = require(UI:WaitForChild("Notify"))
local AdminUI = require(UI:WaitForChild("AdminUI"))
local Celebrate = require(UI:WaitForChild("Celebrate"))
local Fx = require(script.Parent.Fx)

local Lobby = {}

local player = Players.LocalPlayer
local chosenSize, friendsOnly, chosenRun = Config.PartyMax, false, ""
local inSetup = false

local function perkDef(id: string): any
	for _, p in Config.Perks do
		if p.id == id then return p end
	end
	return nil
end

-- Task C (an 8-year-old with no help): percents and "mutation" are hard words, so each perk says what it does in plain words.
local PERK_WORDS: { [string]: { string } } = {
	SellValue = { "Sell Value", "More coins for wool" },
	BiggerBasket = { "Bigger Basket", "Carry more wool" },
	MutationLuck = { "Rare Wool Luck", "Find rare wool more" },
	GemFinder = { "Gem Finder", "Get more gems" },
	HeadStart = { "Head Start", "Start with coins" },
}

local function drawPerks()
	local w = (Kit.Canvas("GemPerks") :: any).Window
	local p = Store.Profile
	Kit.Set(w.TitleBar.GemBox.ValueLabel, Kit.Num(p.gems or 0))
	for _, def in Config.Perks do
		local row = w:FindFirstChild(string.gsub(def.name, "[^%w]", "") .. "Row")
		if row then
			local words = PERK_WORDS[def.id]
			if words then
				Kit.Set(row.NameLabel, words[1])
				Kit.Set(row.EffectLabel, words[2])
			end
			local level = (p.perks and p.perks[def.id]) or 0
			Kit.Set(row.LevelLabel, "Level " .. level .. "/" .. def.max)
			for i = 1, def.max do
				local pip = row.LevelPips:FindFirstChild("Pip" .. i)
				if pip then pip.BackgroundColor3 = if i <= level then Color3.fromRGB(120, 90, 255) else Color3.fromRGB(10, 10, 12) end
			end
			if level >= def.max then
				Kit.Restyle(row.BuyButton, "gray", "MAX")
			else
				Kit.Restyle(row.BuyButton, "purple", Kit.Num(Config.PerkCost(def, level)), "Gem")
			end
		end
	end
end

local function drawDaily()
	local w = (Kit.Canvas("DailyReward") :: any).Window
	local p = Store.Profile
	Kit.Set(w.TitleBar.GemBox.ValueLabel, Kit.Num(p.gems or 0))
	local d = p.daily or { day = 0, last = 0 }
	local today = p.dayNow or 0
	local claimed = d.last == today
	-- the same gentle rule as the server: a missed day steps back one
	local day = d.day
	if d.last ~= 0 and not claimed and today - d.last > 1 then day = math.max(day - 1, 0) end
	local nextDay = if claimed then day else day % #Config.Daily + 1
	for i = 1, #Config.Daily do
		local c = w:FindFirstChild("Day" .. i)
		local done = i <= day and (claimed or i < nextDay) and nextDay ~= 1 or (claimed and i <= day)
		c.ClaimedOverlay.Visible = done
		c.CheckIcon.Visible = done
		c.TodayFrame.Visible = i == nextDay and not claimed
	end
	if claimed then
		Kit.Restyle(w.ClaimButton, "gray", "CLAIMED")
	else
		Kit.Restyle(w.ClaimButton, "green", "CLAIM", "Gem")
	end
	Kit.Show(w.NextLabel, claimed)
end

-- ---- the party. The first player on a free pad gets Create Party: size, friends only, a past run if they want one, Start. Once the party is made, and for
-- everyone who joins it, the window and the lobby HUD go away and only EXIT stays. The pad shows the players and the countdown.
local function padModel(): Model?
	local name = player:GetAttribute("PartyPad")
	if type(name) ~= "string" or name == "" then return nil end
	return workspace.Lobby.Stations:FindFirstChild(name) :: Model?
end

local function runById(id: string): any
	for _, r in Store.Profile.runs or {} do
		if r.id == id then return r end
	end
	return nil
end

local function runText(r: any): string
	return "Field " .. r.field .. "/8, " .. r.pct .. "%"
end

local function paintChoices()
	local w = (Kit.Canvas("PartyPanel") :: any).Window
	for i = 1, Config.PartyMax do
		Kit.Restyle(w:FindFirstChild("Size" .. i .. "Button"), if i == chosenSize then "green" else "gray", i)
	end
	Kit.Restyle(w.FriendsRow.FriendsButton, if friendsOnly then "green" else "gray", if friendsOnly then "ON" else "OFF")
	local run = runById(chosenRun)
	if not run then chosenRun = "" end
	Kit.Set(w.RunRow.RunLabel, if run then "Going on with: " .. runText(run) else "New run")
	w.RunRow.ClearButton.Visible = run ~= nil
end

-- Past Runs: one row a run. Tap one, it goes back to Create Party, then Start.
local function drawRuns()
	local w = (Kit.Canvas("PastRuns") :: any).Window
	local runs = Store.Profile.runs or {}
	Kit.Show(w.EmptyLabel, #runs == 0)
	for i = 1, Config.PastRunsMax do
		local row = w:FindFirstChild("Run" .. i .. "Button")
		local r = runs[i]
		row.Visible = r ~= nil
		if r then
			Kit.Set(row.FieldLabel, Config.Pastures[r.field].name .. " " .. r.field .. "/8")
			Kit.Set(row.DateLabel, (string.gsub(os.date("%b %d", r.at), " 0", " ")))
			Kit.Set(row.ProgressBar.ValueLabel, r.pct .. "%")
			row.ProgressBar.Fill.Size = UDim2.fromScale(math.max(r.pct / 100, 0.012), 1)
			row.SelectedFrame.Visible = r.id == chosenRun
		end
	end
end

local function refreshParty()
	local hud = Kit.Gui("LobbyHUD")
	local exit = Kit.Gui("PartyExit")
	local pad = padModel()
	if not pad then
		inSetup = false
		if Kit.IsOpen("PartyPanel") then Kit.Close("PartyPanel") end
		if Kit.IsOpen("PastRuns") then Kit.Close("PastRuns") end
		exit.Enabled = false
		hud.Enabled = true
		return
	end
	if pad:GetAttribute("Setup") == true and pad:GetAttribute("Leader") == player.UserId then
		-- you are making this party: choose, then START
		exit.Enabled = false
		hud.Enabled = false
		if not inSetup then
			inSetup = true
			chosenSize, friendsOnly, chosenRun = 1, false, ""
			Kit.Open("PartyPanel")
		end
		if Kit.IsOpen("PartyPanel") then paintChoices() end
	else
		-- the party is made, yours or one you joined: only EXIT stays
		inSetup = false
		Kit.Close()
		hud.Enabled = false
		exit.Enabled = true
		local ends = (pad:GetAttribute("EndsAt") or 0) :: number
		local mem = (pad:GetAttribute("Members") or "") :: string
		local n = if mem == "" then 0 else #string.split(mem, ",")
		local c = exit.Canvas :: any
		Kit.Set(c.PartyStatusLabel, if pad:GetAttribute("Starting") then "Starting!" else n .. "/" .. tostring(pad:GetAttribute("MaxSize")) .. " players  " .. math.max(0, math.ceil(ends - workspace:GetServerTimeNow())) .. "s")
	end
end

local function nearestFreePad(from: Vector3): Vector3?
	local best, bd = nil, math.huge
	for i = 1, 4 do
		local pad = workspace.Lobby.Stations:FindFirstChild("QueuePad" .. i)
		local at = pad and pad:GetAttribute("At") :: Vector3?
		local mem = pad and pad:GetAttribute("Members")
		if at and (mem == nil or mem == "") then
			local d = (at - from).Magnitude
			if d < bd then best, bd = at, d end
		end
	end
	return best
end

local function goToPad()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not r then return end
	local at = nearestFreePad(r.Position)
	if at then hum:MoveTo(at) end
end

-- The VIP corner's rope only stops players without the pass. Characters are moved by their own client, so a local switch is enough, and it is looks only.
local function vipGate()
	local gate = workspace.Lobby:FindFirstChild("VIPCorner") and workspace.Lobby.VIPCorner:FindFirstChild("VIPGate")
	if not gate then return end
	local vip = Store.Profile.passes ~= nil and Store.Profile.passes.VIP == true
	local block = gate:FindFirstChild("GateBlock") :: BasePart?
	if block then block.CanCollide = not vip end
	-- owner, Update 3: the Get VIP prompt is on the golden sheep
	local statue = workspace.Lobby.VIPCorner:FindFirstChild("VIPStatue")
	local spot = statue and statue:FindFirstChild("PromptSpot")
	local prompt = spot and spot:FindFirstChildOfClass("ProximityPrompt")
	if prompt then prompt.Enabled = not vip end
end

-- Lobby redesign (owner, 2026-11-09): a station opens when you step on its glowing pad and closes when you step off. No prompts, no labels.
local padZones: { [BasePart]: boolean } = {}
local onPad: BasePart? = nil
local padWindow: string? = nil

local function insidePad(z: BasePart, pos: Vector3): boolean
	local l = z.CFrame:PointToObjectSpace(pos)
	if math.abs(l.Y) > z.Size.Y / 2 then return false end
	local r = z:GetAttribute("Radius")
	if type(r) == "number" then return l.X * l.X + l.Z * l.Z <= r * r end
	return math.abs(l.X) <= z.Size.X / 2 and math.abs(l.Z) <= z.Size.Z / 2
end

local function stepOn(opens: string)
	if opens == "FreeGems" then
		Remotes.Get("ClaimGroup"):FireServer()
		return
	end
	if opens == "VIP" then
		if Store.Profile.passes ~= nil and Store.Profile.passes.VIP == true then return end -- VIPs just walk in
		padWindow = "RobuxStore"
	elseif opens == "Cosmetics" then
		CosmeticShopUI.Open() -- swishes to the shop's own stage; its Close button brings you back
		return
	elseif opens == "Classes" then
		ClassesUI.Open() -- swishes to the podium stage; BACK brings you back
		return
	else
		padWindow = opens
	end
	if padWindow then Kit.Open(padWindow) end
end

local function padStep()
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local found: BasePart? = nil
	if r and not padModel() then
		for z in padZones do
			if z.Parent and insidePad(z, r.Position) then
				found = z
				break
			end
		end
	end
	if found == onPad then return end
	if padWindow and Kit.IsOpen(padWindow) then Kit.Close(padWindow) end
	padWindow = nil
	onPad = found
	local opens = found and found:GetAttribute("Opens")
	if type(opens) == "string" then stepOn(opens) end
end

function Lobby.Init() end

function Lobby.Start()
	local hud = Kit.Canvas("LobbyHUD") :: any
	ClassesUI.Start(Fx.Sound)
	InventoryUI.Start()
	CosmeticShopUI.Start(Fx.Sound)
	IndexUI.Start()
	RobuxUI.Start("lobby")
	SettingsUI.Start()
	Billboards.Start()
	PromptUI.Start()
	Celebrate.Start("lobby", function(name) Fx.Sound(name) end) -- Task B: perks, badges, daily and group rewards, Robux purchases
	Notify.Shown:Connect(function(kind) Fx.Sound(if kind == "gem" then "Coin" elseif kind == "warn" then "Error" else "Notify") end)
	Notify.Start()
	Kit.Click:Connect(function() Fx.Sound("UIClick") end)
	SettingsUI.Changed:Connect(function(key, value)
		if key == "music" then Fx.Volume("Music", value)
		elseif key == "sfx" then
			Fx.Volume("SFX", value)
			Fx.Volume("UI", value)
		end
	end)
	Fx.Music("MusicLobby")
	AdminUI.Start("lobby", hud)
	Kit.Closer("GemPerks")
	Kit.Closer("DailyReward")
	GuideLine.Start({ workspace.Lobby })
	-- lobby redesign (2026-11-09): the gem counter sits top middle, as in past games, clear of Roblox's own buttons
	local function gems()
		Kit.Roll(hud.GemBar.GemBox.ValueLabel, player:GetAttribute("Gems") or 0)
	end
	player:GetAttributeChangedSignal("Gems"):Connect(gems)
	gems()
	-- an open window has the screen: Play and its hint step back. A phone prompt button sits where the hint is, so the hint waits.
	local function playRoom()
		local open = Kit.AnyOpen()
		hud.PlayButton.Visible = not open
		Kit.Show(hud.PlayHintLabel, not open and not PromptUI.TouchShown())
	end
	Kit.Changed:Connect(playRoom)
	PromptUI.Changed:Connect(playRoom)
	Kit.Press(hud.DailyRewardButton, function() Kit.Open("DailyReward") end)
	Kit.Press(hud.ShopButton, function() Kit.Open("RobuxStore") end)
	Kit.Press(hud.GemBar.AddButton, function() Kit.Open("RobuxStore") end)
	Kit.Press(hud.InventoryButton, function() InventoryUI.Open() end) -- Gem Perks and Index are stalls only now (owner, 2026-11-09)
	Kit.Press(hud.GroupRewardButton, function() Remotes.Get("ClaimGroup"):FireServer() end)
	Kit.Press(hud.SettingsButton, function() Kit.Toggle("Settings") end)
	Kit.Press(hud.PlayButton, goToPad)
	local daily = (Kit.Canvas("DailyReward") :: any).Window
	Kit.Press(daily.ClaimButton, function() Remotes.Get("ClaimDaily"):FireServer() end)
	-- Task C: after a claim the window closes by itself (the reward pops up big), so a kid is never left hunting for the small X
	Remotes.Get("Reward").OnClientEvent:Connect(function(kind)
		if kind == "daily" then task.delay(1.2, function() if Kit.IsOpen("DailyReward") then Kit.Close("DailyReward") end end) end
	end)
	-- Task C: "Group" means nothing to a kid; the button gives free gems for joining
	Kit.Set(hud.GroupRewardButton.Label, "Free Gems")
	local perks = (Kit.Canvas("GemPerks") :: any).Window
	for _, def in Config.Perks do
		local row = perks:FindFirstChild(string.gsub(def.name, "[^%w]", "") .. "Row")
		if row then
			Kit.Press(row.BuyButton, function()
				-- say why a buy cannot happen instead of doing nothing (Task B); the server checks again
				local level = (Store.Profile.perks or {})[def.id] or 0
				local gems = (player:GetAttribute("Gems") or 0) :: number
				if level >= def.max then
					Fx.Sound("Error")
					Notify.Show(def.name .. " is maxed out!", "info")
				elseif gems < Config.PerkCost(def, level) then
					Fx.Sound("Error")
					Kit.Pop(row.BuyButton, 1.12)
					Notify.Show("You need " .. Kit.Num(Config.PerkCost(def, level) - gems) .. " more gems!", "warn")
				else
					Remotes.Get("BuyPerk"):FireServer(def.id)
				end
			end)
		end
	end
	local p = (Kit.Canvas("PartyPanel") :: any).Window
	for i = 1, Config.PartyMax do
		Kit.Press(p:FindFirstChild("Size" .. i .. "Button"), function()
			chosenSize = i
			paintChoices()
		end)
	end
	Kit.Press(p.FriendsRow.FriendsButton, function()
		friendsOnly = not friendsOnly
		paintChoices()
	end)
	Kit.Press(p.PastRunsButton, function() Kit.Open("PastRuns") end)
	Kit.Press(p.RunRow.ClearButton, function()
		chosenRun = ""
		paintChoices()
	end)
	local runs = (Kit.Canvas("PastRuns") :: any).Window
	for i = 1, Config.PastRunsMax do
		Kit.Press(runs:FindFirstChild("Run" .. i .. "Button"), function()
			local r = (Store.Profile.runs or {})[i]
			if r then
				chosenRun = r.id
				Kit.Open("PartyPanel")
				paintChoices()
			end
		end)
	end
	Kit.Press(runs.BackButton, function()
		Kit.Open("PartyPanel")
		paintChoices()
	end)
	Kit.Press(runs.TitleBar.CloseButton, function()
		Kit.Open("PartyPanel")
		paintChoices()
	end)
	Kit.Press(p.InviteButton, function()
		local ok, can = pcall(function() return SocialService:CanSendGameInviteAsync(player) end)
		if ok and can then pcall(function() SocialService:PromptGameInvite(player) end) end
	end)
	Kit.Press(p.StartButton, function()
		local pad = padModel()
		if pad and pad:GetAttribute("Setup") == true and pad:GetAttribute("Leader") == player.UserId then
			Remotes.Get("PartyCreate"):FireServer(chosenSize, friendsOnly, chosenRun)
		end
	end)
	Kit.Press(p.TitleBar.CloseButton, function() Remotes.Get("PartyLeave"):FireServer() end)
	Kit.Press((Kit.Canvas("PartyExit") :: any).ExitButton, function() Remotes.Get("PartyLeave"):FireServer() end)
	player:GetAttributeChangedSignal("PartyPad"):Connect(refreshParty)
	-- owner, 2026-11-10: in a party you walk around inside the pad's square, but its edges hold you in. The walls are solid only on your own
	-- screen, so they never block anyone else; EXIT takes you out.
	player:GetAttributeChangedSignal("PartyPad"):Connect(function()
		local mine = padModel()
		for i = 1, 4 do
			local m = workspace.Lobby.Stations:FindFirstChild("QueuePad" .. i)
			for _, w in (if m then m:GetChildren() else {}) do
				if w.Name == "PadWall" and w:IsA("BasePart") then w.CanCollide = m == mine end
			end
		end
	end)
	for i = 1, 4 do
		workspace.Lobby.Stations:WaitForChild("QueuePad" .. i).AttributeChanged:Connect(function()
			if padModel() then refreshParty() end
		end)
	end
	Remotes.Get("Countdown").OnClientEvent:Connect(function(n)
		Fx.Sound("Notify", { pitch = 1 + (3 - n) * 0.12 })
		Kit.Pop((Kit.Canvas("PartyExit") :: any).ExitButton, 1.1)
	end)

	task.spawn(function()
		while true do
			task.wait(0.25)
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local pad = padModel()
			if pad then refreshParty() end
			-- the dots and the pin lead a brand-new player to the nearest free pad (owner: only on the first visit, before any run)
			local at = if r and not pad and Store.Profile.introStarted ~= true then nearestFreePad(r.Position) else nil
			GuideLine.Set(at, 10)
		end
	end)
	refreshParty()
	-- today's reward opens by itself, once, for anyone who has not claimed it
	local askedDaily = false
	local function dailyOnJoin()
		local p = Store.Profile
		if askedDaily or not p.dayNow or p.dayNow == 0 then return end
		askedDaily = true
		if not p.daily or p.daily.last ~= p.dayNow then
			task.delay(1.2, function()
				if not padModel() and not Kit.AnyOpen() then Kit.Open("DailyReward") end
			end)
		end
	end
	Store.Changed:Connect(dailyOnJoin)
	dailyOnJoin()
	Store.Changed:Connect(function()
		if Kit.IsOpen("GemPerks") then drawPerks() end
		if Kit.IsOpen("DailyReward") then drawDaily() end
		if Kit.IsOpen("PastRuns") then drawRuns() end
		vipGate()
	end)
	vipGate()
	Kit.Opened:Connect(function(n)
		if n == "GemPerks" then drawPerks() end
		if n == "DailyReward" then drawDaily() end
		if n == "PastRuns" then drawRuns() end
	end)
	for _, z in CollectionService:GetTagged("PadZone") do
		if z:IsA("BasePart") then padZones[z] = true end
	end
	CollectionService:GetInstanceAddedSignal("PadZone"):Connect(function(z)
		if z:IsA("BasePart") then padZones[z] = true end
	end)
	CollectionService:GetInstanceRemovedSignal("PadZone"):Connect(function(z)
		padZones[z :: BasePart] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.15)
			padStep()
		end
	end)
	Remotes.Get("Boards").OnClientEvent:Connect(function(rows)
		local md = workspace.Lobby.Stations:FindFirstChild("BoardFastest")
		local face = md and md:WaitForChild("Rows", 10)
		local g = face and face:FindFirstChildOfClass("SurfaceGui")
		local w = g and g:FindFirstChild("Window") :: any
		if not w then return end
		for i = 1, 10 do
			local r = w:FindFirstChild(string.format("Row%02d", i))
			local row = rows[i]
			Kit.Set(r.NameLabel, if row then row[1] else "---")
			Kit.Set(r.ValueLabel, if row then row[2] else "---")
		end
	end)
end

return Lobby
