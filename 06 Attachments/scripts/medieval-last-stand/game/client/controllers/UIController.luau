--!strict
-- UIController (CLIENT, Controllers): runs the Medieval Last Stand UI built from the Figma import.
--   Lobby     player card, coins, menu buttons, "match starts in", AFK switch
--   Countdown big numbers on the spawn pads, then GO!
--   Match     fighters left, zone timer, knockout feed, event banner, health, weapon slots, phone buttons
--   Spectate  who you watch, their health, arrows, back to lobby
--   Results   place, kills, time, XP and coins counting up; level-up pop after
-- Reads the same data as the old placeholder HUD (ReplicatedStorage.Match attributes, player attributes, Notify).
-- Motion lives in UI/UIAnim, opening and closing in UI/Screens, window contents in UI/Menus.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local MapInfo = require(Shared:WaitForChild("MapInfo"))
local UI = script.Parent.Parent:WaitForChild("UI")
local UIAnim = require(UI:WaitForChild("UIAnim"))
local Screens = require(UI:WaitForChild("Screens"))
local Popups = require(UI:WaitForChild("Popups"))
local Menus = require(UI:WaitForChild("Menus"))
local SwordMenus = require(UI:WaitForChild("SwordMenus"))
local HudController = require(script.Parent:WaitForChild("HudController"))
local CameraController = require(script.Parent:WaitForChild("CameraController"))
local RigController = require(script.Parent:WaitForChild("RigController"))

local UIController = {}

local player = Players.LocalPlayer
local match: Instance
local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local hudName = if phone then "MatchHUDPhone" else "MatchHUD"
local spectating: string? = nil
local myKills = 0
local killsByName: { [string]: number } = {}
local matchStartedAt = 0
local pendingLevel: number? = nil
local masteryAtStart: { [string]: number } = {} -- each weapon's mastery XP when the match began
local gemsAtStart: number? = nil -- gems when the match began (the results show what this match gave)
local shownLevel = 0
local loadedAt = 0 -- when the saved profile arrived (attribute DataLoaded)

local RED = Color3.fromRGB(235, 87, 70)
local CREAM = Color3.fromRGB(246, 228, 190)

local function find(root: Instance, name: string): any
	return root:FindFirstChild(name, true)
end

local function attr(o: Instance, name: string): number
	return (o:GetAttribute(name) :: number?) or 0
end

local function clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- Level curve: Config.LevelFor (the server uses the same one for unlocks).
local function levelOf(xp: number): (number, number, number)
	return Config.LevelFor(xp)
end

local function isMe(name: string): boolean
	return name == player.Name or name == player.DisplayName
end

------------------------------------------------------------------------------------------------
-- Lobby
------------------------------------------------------------------------------------------------
local lobby: { [string]: any } = {}

local function lobbyIn()
	local c = Screens.Get("LobbyHUD").canvas
	UIAnim.SlideIn(c.PlayerCard, UDim2.fromScale(0, -0.2), 0, 0.55)
	UIAnim.SlideIn(c.Coins, UDim2.fromScale(0, -0.15), 0.06, 0.55)
	UIAnim.SlideIn(c.Gems, UDim2.fromScale(0, -0.15), 0.12, 0.55)
	for i, n in { "ShopButton", "LoadoutButton", "LockerButton", "MasteryButton", "SettingsButton" } do
		UIAnim.SlideIn(c[n], UDim2.fromScale(-0.15, 0), 0.05 * i, 0.55)
	end
	UIAnim.SlideIn(c.MatchBanner, UDim2.fromScale(0, 0.2), 0.15, 0.6)
	UIAnim.SlideIn(c.AfkCard, UDim2.fromScale(0.25, 0), 0.2, 0.6)
end

local function drawWallet(animate: boolean)
	local coins, gems = attr(player, "Coins"), attr(player, "Gems")
	-- the Lucky Spin holds the shown numbers until its wheel stops (Menus: WalletHold / WalletShown...)
	local hold = attr(player, "WalletHold")
	if hold > os.clock() then
		coins, gems = attr(player, "WalletShownCoins"), attr(player, "WalletShownGems")
		task.delay(hold - os.clock() + 0.05, function() drawWallet(true) end)
	end
	local fmt = function(n: number) return Popups.Comma(n) end
	local function shown(label: TextLabel, fallback: number): number
		return tonumber((string.gsub(label.Text, ",", ""))) or fallback
	end
	for _, label in { lobby.coins, lobby.shopCoins1, lobby.shopCoins2, lobby.shopCoins3 } do
		if animate then UIAnim.Count(label, shown(label, coins), coins, fmt, 0.7) else label.Text = fmt(coins) end
	end
	for _, label in { lobby.gems, lobby.shopGems1, lobby.shopGems2, lobby.shopGems3 } do
		if animate then UIAnim.Count(label, shown(label, gems), gems, fmt, 0.7) else label.Text = fmt(gems) end
	end
end

local function drawLevel(animate: boolean)
	local level, into, need = levelOf(attr(player, "XP"))
	lobby.level.Text = "LEVEL " .. level
	lobby.xp.Text = Popups.Comma(into) .. " / " .. Popups.Comma(need)
	UIAnim.Fill(lobby.xpFill, into / need, if animate then 0.6 else 0)
	-- only a level earned in play counts: the saved XP arriving at join is not a level-up
	if shownLevel > 0 and level > shownLevel and loadedAt > 0 and os.clock() - loadedAt > 2 then
		pendingLevel = level
	end
	shownLevel = level
end

local function drawAfk()
	local on = player:GetAttribute("AFK") == true
	lobby.afkLabel.Text = if on then "AFK ON" else "AFK"
	local stroke = lobby.afkButton:FindFirstChildOfClass("UIStroke")
	if stroke then UIAnim.StrokeTo(stroke, if on then 2 else 1, if on then Color3.fromRGB(246, 199, 90) else Color3.fromRGB(201, 164, 92)) end
	UIAnim.Tween(lobby.afkButton, 0.2, { BackgroundColor3 = if on then Color3.fromRGB(120, 34, 30) else Color3.fromRGB(42, 34, 28) }, Enum.EasingStyle.Quad)
	lobby.afkNote.Text = if on then "You stay here next match" else "Stay here to earn gems"
end

local function drawBanner()
	local state = (match:GetAttribute("State") :: string?) or "Lobby"
	local title, timer = "WAITING FOR", "PLAYERS"
	if player:GetAttribute("AFK") == true then
		title, timer = "AFK MODE IS ON", if state == "Intermission" then clock(attr(match, "Countdown")) else "-"
	elseif state == "Intermission" then
		title, timer = "MATCH STARTS IN", clock(attr(match, "Countdown"))
	elseif state == "Countdown" or state == "Playing" then
		title, timer = "MATCH IN PROGRESS", tostring(attr(match, "Alive")) .. " LEFT"
	elseif state == "Results" then
		title, timer = "MATCH OVER", "GG!"
	end
	if lobby.bannerTitle.Text ~= title then
		lobby.bannerTitle.Text = title
		UIAnim.Bump(lobby.banner, 1.05)
	end
	if lobby.bannerTimer.Text ~= timer then
		lobby.bannerTimer.Text = timer
		if state == "Intermission" and attr(match, "Countdown") <= 5 then UIAnim.Bump(lobby.bannerTimer, 1.25) end
	end
end

local function setupLobby()
	local c = Screens.Get("LobbyHUD").canvas
	lobby.level = find(c, "PlayerLevel")
	lobby.xp = find(c, "PlayerXp")
	lobby.xpFill = find(c, "PlayerXpBarFill")
	lobby.coins = find(c, "CoinsValue")
	lobby.gems = find(c, "GemsValue")
	lobby.banner = c.MatchBanner
	lobby.bannerTitle = find(c, "MatchTitle")
	lobby.bannerTimer = find(c, "MatchTimer")
	lobby.afkButton = find(c, "AfkToggleButton")
	lobby.afkLabel = find(c, "AfkToggleLabel")
	lobby.afkNote = find(c, "AfkNote")
	for i, n in { "ShopCrates", "ShopSpin", "ShopPasses" } do
		local w = Screens.Get(n).window :: GuiObject
		lobby["shopCoins" .. i] = find(w, "ShopCoinsValue")
		lobby["shopGems" .. i] = find(w, "ShopGemsValue")
	end
	-- AFK gems are not in the game yet: the card shows the AFK switch only
	for _, n in { "AfkBar", "AfkCount" } do
		local o = find(c, n)
		if o then o.Visible = false end
	end
	find(c, "AfkTitle").Text = "AFK MODE"

	find(c, "PlayerName").Text = player.DisplayName
	task.spawn(function()
		local ok, image = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		local portrait = find(c, "PlayerPortrait") :: GuiObject
		if ok and portrait then
			for _, d in portrait:GetChildren() do
				if d:IsA("ImageLabel") then d.Visible = false end
			end
			local img = Instance.new("ImageLabel")
			img.Name = "Headshot"
			img.BackgroundTransparency = 1
			img.Size = UDim2.fromScale(1, 1)
			img.Image = image
			img.ZIndex = portrait.ZIndex + 1
			img.Parent = portrait
			local corner = portrait:FindFirstChildOfClass("UICorner")
			if corner then corner:Clone().Parent = img end
		end
	end)

	local open = {
		ShopButton = "ShopCrates", LoadoutButton = "Loadout", LockerButton = "Locker",
		MasteryButton = "Mastery", SettingsButton = "Settings", GemsAddButton = "ShopPasses",
	}
	for buttonName, screen in open do
		UIAnim.Button(find(c, buttonName), function()
			if Screens.Current() == screen then Screens.Close() else Screens.Open(screen) end
		end)
	end
	UIAnim.Button(lobby.afkButton, function()
		Remotes.Get("Afk"):FireServer(player:GetAttribute("AFK") ~= true)
	end)

	player:GetAttributeChangedSignal("Coins"):Connect(function() drawWallet(true) end)
	player:GetAttributeChangedSignal("Gems"):Connect(function() drawWallet(true) end)
	player:GetAttributeChangedSignal("WalletHold"):Connect(function() drawWallet(true) end)
	player:GetAttributeChangedSignal("XP"):Connect(function() drawLevel(true) end)
	local function loaded()
		if player:GetAttribute("DataLoaded") == true and loadedAt == 0 then loadedAt = os.clock() end
	end
	player:GetAttributeChangedSignal("DataLoaded"):Connect(loaded)
	loaded()
	player:GetAttributeChangedSignal("AFK"):Connect(function()
		drawAfk()
		drawBanner()
	end)
	drawWallet(false)
	drawLevel(false)
	drawAfk()
end

------------------------------------------------------------------------------------------------
-- Countdown
------------------------------------------------------------------------------------------------
local countdown: { [string]: any } = {}

local function countdownIn()
	local c = Screens.Get("Countdown").canvas
	UIAnim.SlideIn(c.ReadyBanner, UDim2.fromScale(0, -0.3), 0, 0.6)
	UIAnim.SlideIn(c.GoalPlate, UDim2.fromScale(0, 0.3), 0.1, 0.6)
	UIAnim.SlideIn(c.PlayersText, UDim2.fromScale(0, 0.3), 0.15, 0.6)
end

local function countTick(textValue: string)
	local n = countdown.number :: TextLabel
	-- the digit and its dark red shadow copy (CountNumberShadow) move together
	local shadow = (n.Parent :: Instance):FindFirstChild("CountNumberShadow") :: TextLabel?
	for _, label in { n, shadow } do
		if not label then continue end
		label.Text = textValue
		label.Rotation = if textValue == "GO!" then 0 else (if (tonumber(textValue) or 0) % 2 == 0 then 6 else -6)
		UIAnim.SetScale(label, 2.2)
		UIAnim.ScaleTo(label, 1, 0.45, Enum.EasingStyle.Back)
		UIAnim.Tween(label, 0.45, { Rotation = 0 }, Enum.EasingStyle.Back)
	end
	n.TextTransparency = 0
	n.TextColor3 = if textValue == "GO!" then Color3.fromRGB(255, 214, 102) else CREAM
end

------------------------------------------------------------------------------------------------
-- Match HUD
------------------------------------------------------------------------------------------------
local hud: { [string]: any } = {}
local feedRows: { { frame: GuiObject, a: TextLabel, b: TextLabel, until_: number } } = {}
local eventToken = 0

local function hudIn()
	local c = Screens.Get(hudName).canvas
	UIAnim.SlideIn(c.StatusPlate, UDim2.fromScale(0, -0.15), 0, 0.55)
	for i, n in { "HealthIcon", "HealthBar", "HealthText", "Slot1Button", "Slot2Button" } do
		local o = c:FindFirstChild(n)
		if o then UIAnim.SlideIn(o, UDim2.fromScale(0, 0.25), 0.04 * i, 0.55) end
	end
	if phone then
		for i, n in { "AttackButton", "HeavyButton", "BlockButton", "SprintButton", "CrouchButton" } do
			local o = c:FindFirstChild(n)
			if o then UIAnim.SlideIn(o, UDim2.fromScale(0.25, 0), 0.04 * i, 0.55) end
		end
	end
	local help = c:FindFirstChild("KeyHelp")
	if help and help:IsA("GuiObject") then
		help.Visible = true
		UIAnim.FadeTree(help, true, 0)
		UIAnim.SlideIn(help, UDim2.fromScale(0, 0.2), 0.3, 0.55)
		-- new players (fewer than 5 matches) keep the keys on screen for the first minute, everyone else 14 s
		local played = player:GetAttribute("Matches")
		task.delay(if type(played) == "number" and played < 5 then 60 else 14, function() UIAnim.FadeTree(help, false, 0.8) end)
	end
end

local function event(text: string, danger: boolean?)
	local banner = hud.event :: GuiObject
	local label = hud.eventText :: TextLabel
	eventToken += 1
	local token = eventToken
	label.Text = text
	label.TextColor3 = if danger then Color3.fromRGB(255, 120, 100) else CREAM
	banner.Visible = true
	UIAnim.FadeTree(banner, true, 0.2)
	UIAnim.SlideIn(banner, UDim2.fromScale(0, -0.06), 0, 0.45)
	UIAnim.Pop(banner, 0, 0.85)
	task.delay(2.8, function()
		if eventToken ~= token then return end
		UIAnim.FadeTree(banner, false, 0.35)
		task.delay(0.36, function()
			if eventToken == token then banner.Visible = false end
		end)
	end)
end

local function drawFeed()
	for _, row in feedRows do
		local show = row.a.Text ~= "" or row.b.Text ~= ""
		if show ~= row.frame.Visible then
			row.frame.Visible = show
		end
	end
end

local function addFeed(killer: string, victim: string)
	-- move lines down, the new one slides in at the top
	for i = #feedRows, 2, -1 do
		feedRows[i].a.Text = feedRows[i - 1].a.Text
		feedRows[i].b.Text = feedRows[i - 1].b.Text
		feedRows[i].until_ = feedRows[i - 1].until_
	end
	local top = feedRows[1]
	top.a.Text = if killer ~= "" then killer else "ZONE"
	top.b.Text = victim
	top.until_ = os.clock() + 7
	drawFeed()
	UIAnim.SlideIn(top.frame, UDim2.fromScale(0.25, 0), 0, 0.45)
	if isMe(killer) then UIAnim.Bump(top.frame, 1.12) end
end

local function drawStatus()
	local alive = attr(match, "Alive")
	local text = alive .. " LEFT"
	if hud.alive.Text ~= text then
		hud.alive.Text = text
		UIAnim.Bump(hud.alive, 1.2)
	end
	local zone = (match:GetAttribute("NextZone") :: string?) or ""
	local remaining = attr(match, "NextZoneAt") - attr(match, "Elapsed")
	local zoneText
	if zone == "" or remaining < 0 then
		zoneText = "FIGHT!"
	elseif zone == "All" then
		zoneText = "DANGER " .. clock(remaining)
	elseif zone == "Center" then
		zoneText = "FINAL " .. clock(remaining)
	else
		zoneText = "ZONE " .. clock(remaining)
	end
	hud.zone.Text = zoneText
	hud.zone.TextColor3 = if zone ~= "" and remaining >= 0 and remaining <= Config.ZoneWarning then RED else CREAM
	hud.kills.Text = tostring(myKills)
end

local function bindHealth(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not (humanoid and humanoid:IsA("Humanoid")) then return end
	local last = humanoid.Health
	local function update()
		local ratio = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
		for _, name in { "MatchHUD", "MatchHUDPhone" } do
			local c = Screens.Get(name).canvas
			UIAnim.Fill(find(c, "HealthBarFill"), ratio, 0.3)
			find(c, "HealthText").Text = tostring(math.ceil(humanoid.Health))
		end
		if humanoid.Health < last - 0.5 then
			local c = Screens.Get(hudName).canvas
			UIAnim.Bump(find(c, "HealthBar"), 1.06)
			UIAnim.Bump(find(c, "HealthIcon"), 1.25)
		end
		last = humanoid.Health
	end
	humanoid.HealthChanged:Connect(update)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update)
	update()
end

local function slotIcon(slot: GuiObject): ImageLabel?
	for _, d in slot:GetDescendants() do
		if d:IsA("ImageLabel") and d.Name:match("Icon") then return d end
	end
	for _, d in slot:GetChildren() do
		if d:IsA("ImageLabel") and d.Name ~= "Art" then return d end
	end
	return nil
end

local function drawSlots()
	local primary = (player:GetAttribute("Primary") :: string?) or Config.DefaultPrimary
	local secondary = (player:GetAttribute("Secondary") :: string?) or Config.DefaultSecondary
	for _, name in { "MatchHUD", "MatchHUDPhone" } do
		local c = Screens.Get(name).canvas
		for i, key in { primary, secondary } do
			local slot = c:FindFirstChild("Slot" .. i .. "Button") :: GuiObject
			local icon = slotIcon(slot)
			-- sword types show the player's skin in 3D (SwordMenus), other weapons their picture
			if icon then SwordMenus.Icon(icon, key, Menus.WeaponIcons[key]) end
			local keyText = find(slot, "Slot" .. i .. "KeyText") :: TextLabel?
			if keyText then keyText.Text = if phone then key:upper() else tostring(i) end
		end
	end
end

-- Phones: Roblox's own jump button sat on top of the HUD's sprint and attack buttons; the HUD's drawn jump button
-- is used instead (owner 2026-11-21: no UI may overlap). Roblox rebuilds its touch controls now and then, so the
-- button is hidden again whenever it shows up.
local function hideRobloxJump()
	local playerGui = player:WaitForChild("PlayerGui")
	local function hide(o: Instance)
		if o.Name == "JumpButton" and o:IsA("GuiObject") and o:FindFirstAncestor("TouchGui") then
			o.Visible = false
			o:GetPropertyChangedSignal("Visible"):Connect(function()
				if o.Visible then o.Visible = false end
			end)
		end
	end
	for _, d in playerGui:GetDescendants() do hide(d) end
	playerGui.DescendantAdded:Connect(hide)
end

local function setupHud(name: string)
	local c = Screens.Get(name).canvas
	-- hidden until used: slot 3 and the pick-up prompt (LootController shows them), the third bag, the event
	-- banner; Roblox's own thumbstick replaces the drawn one (the drawn jump button is used: Roblox's own jump
	-- button sat on top of the sprint and attack buttons, owner 2026-11-21)
	for _, n in { "Slot3Button", "Bag3Button", "PickupPrompt", "EventBanner", "Thumbstick" } do
		local o = c:FindFirstChild(n)
		if o and o:IsA("GuiObject") then o.Visible = false end
	end
	local help = c:FindFirstChild("KeyHelp")
	if help then
		find(help, "KeyHelp1").Text = "CLICK attack · Q heavy · F block"
		find(help, "KeyHelp2").Text = "1 2 3 weapons · 4 5 heal · E pick up"
	end
	-- tap a slot to hold that weapon (the lit slot is drawn by LootController)
	for i = 1, 3 do
		local slot = c:FindFirstChild("Slot" .. i .. "Button")
		if slot and slot:IsA("GuiButton") then
			UIAnim.Button(slot, function() HudController.Action:Fire("Slot" .. i, true) end)
		end
	end
	if phone and name == "MatchHUDPhone" then
		local actions = { AttackButton = "Attack", HeavyButton = "Heavy", BlockButton = "Block", SprintButton = "SprintToggle", CrouchButton = "Crouch" }
		-- each action button (and its bigger touch pad) presses and lets go of its action
		local function hold(b: GuiButton, down: () -> (), up: () -> ())
			UIAnim.Button(b)
			local pad = UIAnim.TouchPad(b)
			for _, target in { b, pad } do
				if not target then continue end
				target.InputBegan:Connect(function(input: InputObject)
					if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then down() end
				end)
				target.InputEnded:Connect(function(input: InputObject)
					if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then up() end
				end)
			end
		end
		for buttonName, action in actions do
			local b = c:FindFirstChild(buttonName) :: GuiButton?
			if not b then continue end
			hold(b, function() HudController.Action:Fire(action, true) end, function() HudController.Action:Fire(action, false) end)
		end
		-- the drawn jump button: jumps while held, like Roblox's own (which is hidden, see hideRobloxJump)
		local jump = c:FindFirstChild("JumpButton") :: GuiButton?
		if jump then
			local held = false
			hold(jump, function()
				held = true
				task.spawn(function()
					while held do
						local ch = player.Character
						local hum = ch and ch:FindFirstChildOfClass("Humanoid")
						if hum then hum.Jump = true end
						task.wait()
					end
				end)
			end, function() held = false end)
		end
		-- shift lock on / off (owner 2026-11-21); the button's outline turns gold while it is on
		local lockButton = c:FindFirstChild("ShiftLockButton") :: GuiButton?
		if lockButton then
			local stroke = lockButton:FindFirstChildOfClass("UIStroke")
			local offColor = if stroke then stroke.Color else Color3.new(1, 1, 1)
			local icon = lockButton:FindFirstChild("ShiftLockButtonIcon") :: ImageLabel?
			local function paint(on: boolean)
				if stroke then stroke.Color = if on then Color3.fromRGB(255, 205, 90) else offColor end
				if icon then icon.ImageTransparency = if on then 0 else 0.35 end
			end
			UIAnim.Button(lockButton, function()
				CameraController.SetLocked(not CameraController.IsLocked(), true)
			end)
			CameraController.LockChanged.Event:Connect(paint)
			task.defer(function() paint(CameraController.IsLocked()) end)
		end
		UIAnim.Button(c:FindFirstChild("MenuButton") :: GuiButton, function() Screens.Open("Settings") end)
	end
end

------------------------------------------------------------------------------------------------
-- Spectate
------------------------------------------------------------------------------------------------
local spec: { [string]: any } = {}
local specHealthConn: RBXScriptConnection? = nil

local function watchHealth(name: string)
	if specHealthConn then specHealthConn:Disconnect() end
	specHealthConn = nil
	local model: Model? = nil
	for _, m in workspace:GetDescendants() do
		if m:IsA("Model") and (m:GetAttribute("FighterName") == name or m.Name == name) and m:FindFirstChildOfClass("Humanoid") then
			model = m
			break
		end
	end
	local humanoid = if model then model:FindFirstChildOfClass("Humanoid") else nil
	if not humanoid then return end
	local function update()
		UIAnim.Fill(spec.fill, humanoid.Health / math.max(1, humanoid.MaxHealth), 0.3)
	end
	specHealthConn = humanoid.HealthChanged:Connect(update)
	update()
end

local function setupSpectate()
	local c = Screens.Get("Spectate").canvas
	spec.name = find(c, "WatchName")
	spec.kills = find(c, "WatchKills")
	spec.fill = find(c, "WatchHealthFill")
	spec.alive = find(c, "AliveText")
	UIAnim.Button(find(c, "PrevButton"), function() HudController.SpectateAction:Fire("Prev") end)
	UIAnim.Button(find(c, "NextButton"), function() HudController.SpectateAction:Fire("Next") end)
	UIAnim.Button(find(c, "LeaveButton"), function() HudController.SpectateAction:Fire("Stop") end)
end

------------------------------------------------------------------------------------------------
-- Results
------------------------------------------------------------------------------------------------
local function showResults(place: number, total: number, xp: number, coins: number, won: boolean, kills: number)
	local name = if won then "ResultsVictory" else "ResultsEliminated"
	local w = Screens.Get(name).window :: GuiObject
	local survived = if won then attr(match, "Elapsed") else math.max(0, os.clock() - matchStartedAt)
	find(w, "PlaceText").Text = "#" .. place
	find(w, "PlaceOf").Text = if won then "LAST ONE STANDING" else "OF " .. total .. " PLAYERS"
	find(w, "SurvivedTagText").Text = "SURVIVED " .. clock(survived)
	find(w, "KillsCardValue").Text = "0"
	find(w, "TimeCardValue").Text = clock(survived)
	local damage = find(w, "DamageCardValue") :: TextLabel?
	if damage then damage.Text = "-" end
	local level, into, need = levelOf(attr(player, "XP"))
	local levelText = find(w, "LevelText") :: TextLabel
	levelText.Text = string.format('Level %d <font color="#f3c75a" size="11" weight="900">+%dXP</font>', level, xp)
	local fill = find(w, "LevelBarFill") :: GuiObject
	fill.Size = UDim2.new(math.clamp((into - xp) / need, 0, 1), 0, fill.Size.Y.Scale, fill.Size.Y.Offset)
	-- rewards: XP, coins and the gems this match gave (the gem attribute can land a moment after the results)
	local rewards: { { any } } = { { "XP", xp }, { "COINS", coins } }
	if gemsAtStart ~= nil then
		table.insert(rewards, { "GEMS", function() return math.max(0, attr(player, "Gems") - (gemsAtStart :: number)) end })
	end
	for i = 1, 5 do
		local card = w:FindFirstChild("Reward" .. i) :: GuiObject?
		if not card then continue end
		local r = rewards[i]
		card.Visible = r ~= nil
		if r then
			local amount = find(card, "Reward" .. i .. "Amount") :: TextLabel
			amount.Text = "+0"
		end
	end
	Screens.Open(name)
	-- count everything up one after another
	task.delay(0.35, function()
		UIAnim.Count(find(w, "KillsCardValue"), 0, kills, function(n) return tostring(math.floor(n + 0.5)) end, 0.5)
		UIAnim.Bump(find(w, "PlaceBanner"), 1.04)
		UIAnim.Pop(find(w, "PlaceText"), 0, 0.4)
	end)
	for i, r in rewards do
		task.delay(0.55 + i * 0.22, function()
			local card = w:FindFirstChild("Reward" .. i) :: GuiObject?
			if not card then return end
			UIAnim.Bump(card, 1.12)
			local amount = if type(r[2]) == "function" then r[2]() else r[2]
			UIAnim.Count(find(card, "Reward" .. i .. "Amount"), 0, amount, function(n) return "+" .. Popups.Comma(n) end, 0.6)
		end)
	end
	task.delay(1.1, function() UIAnim.Fill(fill, into / need, 0.8) end)
	-- weapon mastery: each row's weapon, its real level and the XP this match gave it
	for i = 1, 8 do
		local row = find(w, "Mastery" .. i) :: GuiObject?
		local nameLabel = row and find(row, "Mastery" .. i .. "Name") :: TextLabel?
		if not row or not nameLabel then continue end
		local weapon = (nameLabel.Text:lower():gsub("^%l", string.upper))
		local total = attr(player, "Mastery_" .. weapon)
		local gained = math.max(0, total - (masteryAtStart[weapon] or total))
		local lvl, inLevel, needed = Cosmetics.MasteryFor(total)
		local lvlLabel = find(row, "Mastery" .. i .. "Lvl") :: TextLabel?
		if lvlLabel then lvlLabel.Text = "Lvl. " .. lvl end
		local tag = find(row, "Mastery" .. i .. "TagText") :: TextLabel?
		if tag then tag.Text = "MASTERY " .. lvl end
		local gain = find(row, "Mastery" .. i .. "Gain") :: TextLabel?
		if gain then
			gain.Text = string.format('Mastery %d <font size="11" color="#f3c75a" weight="900">+%dXP</font>', lvl, gained)
		end
		local xpLabel = find(row, "Mastery" .. i .. "Xp") :: TextLabel?
		if xpLabel then xpLabel.Text = Popups.Comma(inLevel) .. " / " .. Popups.Comma(needed) end
		local barFill = find(row, "Mastery" .. i .. "BarFill") :: GuiObject?
		if barFill then task.delay(1.2, function() UIAnim.Fill(barFill, inLevel / needed, 0.6) end) end
	end
end

local function setupResults()
	for _, name in { "ResultsEliminated", "ResultsVictory" } do
		local w = Screens.Get(name).window :: GuiObject
		local function close()
			Screens.Close(name)
		end
		local b = find(w, "ContinueButton")
		if b then UIAnim.Button(b, close) end
		-- "Return to lobby" also stops watching the match, so the lobby HUD and stations come back
		local lobbyButton = find(w, "LobbyButton")
		if lobbyButton then
			UIAnim.Button(lobbyButton, function()
				close()
				HudController.SpectateAction:Fire("Stop")
			end)
		end
		local s = find(w, "SpectateButton")
		if s then
			UIAnim.Button(s, function()
				close()
				HudController.SpectateAction:Fire("Start")
			end)
		end
	end
	Screens.Closed:Connect(function(name: string)
		if (name == "ResultsEliminated" or name == "ResultsVictory") and pendingLevel then
			local level = pendingLevel
			pendingLevel = nil
			task.delay(0.3, function() Popups.LevelUp(level) end)
		end
	end)
end

------------------------------------------------------------------------------------------------
-- Which layers are on
------------------------------------------------------------------------------------------------
local layerOn: { [string]: boolean } = {}

local function layer(name: string, on: boolean, enter: (() -> ())?)
	if layerOn[name] == on then return end
	layerOn[name] = on
	Screens.Layer(name, on)
	if on and enter then enter() end
end

local function refresh()
	local state = (match:GetAttribute("State") :: string?) or "Lobby"
	local inMatch = player:GetAttribute("InMatch") == true
	layer("LobbyHUD", not inMatch and spectating == nil, lobbyIn)
	layer("Countdown", inMatch and state == "Countdown", countdownIn)
	layer(hudName, inMatch and state == "Playing", hudIn)
	layer("Spectate", spectating ~= nil and not inMatch)
	drawBanner()
	if layerOn[hudName] then drawStatus() end
	if spectating then
		spec.alive.Text = attr(match, "Alive") .. " PLAYERS LEFT"
	end
end

------------------------------------------------------------------------------------------------
function UIController.Init()
	match = ReplicatedStorage:WaitForChild("Match")
	Screens.Init()
	Popups.Init()
	Menus.Init()
	setupLobby()
	setupHud("MatchHUD")
	setupHud("MatchHUDPhone")
	if phone then hideRobloxJump() end
	setupSpectate()
	setupResults()
	local c = Screens.Get(hudName).canvas
	hud.alive = find(c, "AliveText")
	hud.zone = find(c, "ZoneText")
	hud.kills = find(c, "KillsText")
	hud.event = c:FindFirstChild("EventBanner")
	hud.eventText = find(c, "EventText")
	hud.inHand = "Primary"
	for i = 1, 3 do
		local frame = c:FindFirstChild("Feed" .. i) :: GuiObject
		table.insert(feedRows, { frame = frame, a = find(frame, "Feed" .. i .. "A"), b = find(frame, "Feed" .. i .. "B"), until_ = 0 })
		feedRows[i].a.Text, feedRows[i].b.Text = "", ""
	end
	drawFeed()
	countdown.number = Screens.Get("Countdown").canvas:FindFirstChild("CountNumber")
	countdown.players = Screens.Get("Countdown").canvas:FindFirstChild("PlayersText")
	drawSlots()
end

function UIController.Start()
	match.AttributeChanged:Connect(function(name: string)
		local state = match:GetAttribute("State")
		if name == "State" then
			if state == "Countdown" then
				Screens.Close()
				for _, weapon in Cosmetics.MasteryWeapons do masteryAtStart[weapon] = attr(player, "Mastery_" .. weapon) end
				gemsAtStart = attr(player, "Gems")
				myKills = 0
				table.clear(killsByName)
				countdown.players.Text = attr(match, "Total") .. " PLAYERS"
			elseif state == "Playing" then
				matchStartedAt = os.clock()
				if player:GetAttribute("InMatch") == true then
					-- GO! on the countdown screen, then the match HUD takes over
					layerOn.Countdown = false
					Screens.Layer("Countdown", true)
					countTick("GO!")
					task.delay(0.7, function()
						if not layerOn.Countdown then Screens.Layer("Countdown", false) end
					end)
				end
			end
		elseif name == "Countdown" and state == "Countdown" and attr(match, "Countdown") > 0 then
			countTick(tostring(attr(match, "Countdown")))
		end
		refresh()
	end)
	player.AttributeChanged:Connect(function(name: string)
		if name == "Primary" or name == "Secondary" then drawSlots() end
		refresh()
	end)
	HudController.SpectateChanged:Connect(function(name: string?)
		spectating = name
		if name then
			spec.name.Text = name
			spec.kills.Text = tostring(killsByName[name] or 0)
			UIAnim.Pop(spec.name, 0, 0.7)
			task.spawn(watchHealth, name)
		end
		refresh()
	end)
	Remotes.Get("Notify").OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any, e: any, f: any)
		if kind == "Eliminated" then
			local victim, killer = a :: string, b :: string
			if killer ~= "" then killsByName[killer] = (killsByName[killer] or 0) + 1 end
			if isMe(killer) then myKills += 1 end
			if spectating == killer then spec.kills.Text = tostring(killsByName[killer]) end
			addFeed(killer, victim)
		elseif kind == "Results" then
			task.delay(if e then 1.6 else 1.0, function()
				showResults(a :: number, b :: number, c :: number, d :: number, e == true, (f :: number?) or myKills)
			end)
		elseif kind == "ZoneWarning" then
			event((MapInfo.Names[a] or tostring(a)):upper() .. " CLOSES SOON!", true)
		elseif kind == "ZoneClosed" then
			event((MapInfo.Names[a] or tostring(a)):upper() .. " IS CLOSED", true)
		elseif kind == "FinalZone" then
			event("FINAL FIGHT! GO TO THE MIDDLE!", true)
		elseif kind == "SuddenDeath" then
			event("DANGER EVERYWHERE!", true)
		elseif kind == "SupplyIncoming" then
			event("SUPPLY DROP INCOMING!")
		elseif kind == "SupplyLanded" then
			event("SUPPLY DROP LANDED! FIND THE GOLD LIGHT!")
		elseif kind == "SupplyOpened" then
			event((if isMe(a :: string) then "YOU" else tostring(a):upper()) .. " OPENED THE SUPPLY DROP!")
		elseif kind == "BagFull" then
			event(if a == "Potion" then "POTIONS FULL! DRINK ONE FIRST" else "BANDAGES FULL! USE ONE FIRST")
		elseif kind == "PackOn" then
			-- a backpack found in the match: more bag slots (Config.PackSlots)
			event(if a == 2 then "BACKPACK II! MUCH MORE ROOM IN YOUR BAG" else "BACKPACK I! MORE ROOM IN YOUR BAG")
		elseif kind == "PackWorse" then
			event("YOUR BACKPACK IS ALREADY AS GOOD")
		elseif kind == "ZoneHurt" then
			if eventToken == 0 or not hud.event.Visible then event("LEAVE THE ZONE!", true) end
		end
		refresh()
	end)
	player.CharacterAdded:Connect(bindHealth)
	if player.Character then task.spawn(bindHealth, player.Character) end

	-- slow ticks: feed lines age out, the weapon in hand is lit
	task.spawn(function()
		while true do
			task.wait(0.25)
			local now = os.clock()
			for _, row in feedRows do
				if row.frame.Visible and row.until_ < now then
					row.a.Text, row.b.Text = "", ""
				end
			end
			drawFeed()
			if layerOn[hudName] then drawStatus() end
		end
	end)
	refresh()
end

return UIController
