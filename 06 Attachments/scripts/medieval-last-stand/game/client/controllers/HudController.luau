--!strict
-- HudController (CLIENT): PLACEHOLDER HUD for the grey-box, now switched OFF: the real UI is UIController
-- (Figma import, 2026-11-18). This module stays for its signals, which UIController and the other controllers use.
--   top: match state, timer, fighters left, next zone      centre: big countdown, result card
--   bottom: health bar      right: knockout feed      bottom-left (lobby only): weapon and AFK buttons
--   touch screens: Attack, Heavy, Block, Run and Crouch buttons
-- Other controllers listen to HudController.Action (name, down) and HudController.SpectateAction (name).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local MapInfo = require(Shared:WaitForChild("MapInfo"))
local Signal = require(Shared:WaitForChild("Signal"))

local HudController = {}

HudController.Action = Signal.new() -- (name: "Attack" | "Heavy" | "Block" | "SprintToggle" | "Crouch", down: boolean)
HudController.SpectateAction = Signal.new() -- (name: "Start" | "Next" | "Prev" | "Stop")
HudController.SpectateChanged = Signal.new() -- (name: string?) who is being watched; nil = nobody

local player = Players.LocalPlayer
local FONT = Enum.Font.FredokaOne
local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(28, 32, 52)
local GREEN = Color3.fromRGB(90, 210, 110)
local YELLOW = Color3.fromRGB(255, 205, 70)
local RED = Color3.fromRGB(240, 80, 80)
local ORANGE = Color3.fromRGB(255, 160, 60)
local BLUE = Color3.fromRGB(70, 150, 255)

local match: Instance
local top: TextLabel
local sub: TextLabel
local big: TextLabel
local zoneWarning: TextLabel
local healthFill: Frame
local healthText: TextLabel
local feed: Frame
local card: Frame
local cardTitle: TextLabel
local cardLine: TextLabel
local lobbyPanel: Frame
local weaponButton: TextButton
local offhandButton: TextButton
local afkButton: TextButton
local watchButton: TextButton
local spectateBar: Frame
local spectateName: TextLabel
local warnUntil = 0
local cardUntil = 0

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class) :: any
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end

local function round(o: Instance, radius: number)
	new("UICorner", { CornerRadius = UDim.new(0, radius) }, o)
end

local function text(parent: Instance, props: { [string]: any }): TextLabel
	local l = new("TextLabel", {
		BackgroundTransparency = 1, Font = FONT, TextColor3 = WHITE, TextSize = 24, Text = "",
		TextStrokeTransparency = 0.35, TextStrokeColor3 = DARK,
	}, nil)
	for k, v in props do (l :: any)[k] = v end
	l.Parent = parent
	return l
end

local function button(parent: Instance, label: string, color: Color3, size: UDim2): TextButton
	local b = new("TextButton", {
		Size = size, BackgroundColor3 = color, Font = FONT, TextColor3 = WHITE, TextSize = 22, Text = label,
		AutoButtonColor = true, TextStrokeTransparency = 0.5, TextStrokeColor3 = DARK,
	}, parent)
	round(b, 14)
	return b
end

local function clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

local function number(name: string): number
	return (match:GetAttribute(name) :: number?) or 0
end

------------------------------------------------------------------------------------------------
-- Build
------------------------------------------------------------------------------------------------
local function build()
	local playerGui = player:WaitForChild("PlayerGui")
	local gui = new("ScreenGui", { Name = "HUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, Enabled = false }, playerGui)
	local scale = new("UIScale", {}, gui)
	local camera = workspace.CurrentCamera
	local function rescale()
		scale.Scale = math.clamp(camera.ViewportSize.Y / 720, 0.6, 1.25)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()

	top = text(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(640, 40), TextSize = 34 })
	sub = text(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 86), Size = UDim2.fromOffset(640, 28), TextSize = 22 })
	zoneWarning = text(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 122), Size = UDim2.fromOffset(640, 34), TextSize = 30, TextColor3 = RED, Text = "Leave the zone!", Visible = false })
	big = text(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(500, 160), TextSize = 130, Visible = false })

	local health = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(320, 30), BackgroundColor3 = DARK, BackgroundTransparency = 0.25 }, gui)
	round(health, 15)
	healthFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = GREEN, BorderSizePixel = 0 }, health)
	round(healthFill, 15)
	healthText = text(health, { Size = UDim2.fromScale(1, 1), TextSize = 22, Text = "100" })

	feed = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 60), Size = UDim2.fromOffset(360, 140), BackgroundTransparency = 1 }, gui)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 4) }, feed)

	card = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(440, 150), BackgroundColor3 = DARK, BackgroundTransparency = 0.15, Visible = false }, gui)
	round(card, 22)
	cardTitle = text(card, { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 54), TextSize = 46 })
	cardLine = text(card, { Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 34), TextSize = 26, TextColor3 = YELLOW })

	lobbyPanel = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16), Size = UDim2.fromOffset(270, 222), BackgroundTransparency = 1 }, gui)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom }, lobbyPanel)
	local wide = UDim2.new(1, 0, 0, 48)
	watchButton = button(lobbyPanel, "Watch the fight", YELLOW, wide)
	weaponButton = button(lobbyPanel, "", BLUE, wide)
	offhandButton = button(lobbyPanel, "", BLUE, wide)
	afkButton = button(lobbyPanel, "", DARK, wide)
	watchButton.LayoutOrder, weaponButton.LayoutOrder, offhandButton.LayoutOrder, afkButton.LayoutOrder = 1, 2, 3, 4

	spectateBar = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -70), Size = UDim2.fromOffset(520, 48), BackgroundTransparency = 1, Visible = false }, gui)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, spectateBar)
	local prev = button(spectateBar, "<", BLUE, UDim2.fromOffset(52, 48))
	spectateName = text(spectateBar, { Size = UDim2.fromOffset(250, 48), TextSize = 24, LayoutOrder = 2 })
	local nextButton = button(spectateBar, ">", BLUE, UDim2.fromOffset(52, 48))
	local stop = button(spectateBar, "Stop", DARK, UDim2.fromOffset(96, 48))
	prev.LayoutOrder, nextButton.LayoutOrder, stop.LayoutOrder = 1, 3, 4
	prev.Activated:Connect(function() HudController.SpectateAction:Fire("Prev") end)
	nextButton.Activated:Connect(function() HudController.SpectateAction:Fire("Next") end)
	stop.Activated:Connect(function() HudController.SpectateAction:Fire("Stop") end)
	watchButton.Activated:Connect(function() HudController.SpectateAction:Fire("Start") end)

	-- touch buttons keep their finger size, so they live outside the scaled HUD
	if UserInputService.TouchEnabled then
		local touch = new("ScreenGui", { Name = "TouchButtons", ResetOnSpawn = false, DisplayOrder = 6, Enabled = false }, playerGui)
		local function touchButton(label: string, action: string, size: number, x: number, y: number, color: Color3)
			local b = new("TextButton", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, x, 1, y), Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = color, BackgroundTransparency = 0.25, Font = FONT, TextColor3 = WHITE, TextSize = math.floor(size * 0.24), Text = label,
			}, touch)
			round(b, size)
			b.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					HudController.Action:Fire(action, true)
				end
			end)
			b.InputEnded:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					HudController.Action:Fire(action, false)
				end
			end)
		end
		touchButton("Attack", "Attack", 88, -156, -66, RED)
		touchButton("Heavy", "Heavy", 64, -140, -152, ORANGE)
		touchButton("Block", "Block", 64, -58, -156, BLUE)
		touchButton("Run", "SprintToggle", 58, -234, -44, GREEN)
		touchButton("Crouch", "Crouch", 58, -236, -116, DARK)
	end
end

------------------------------------------------------------------------------------------------
-- Updates
------------------------------------------------------------------------------------------------
local function refreshLobbyButtons()
	weaponButton.Text = "Weapon: " .. ((player:GetAttribute("Primary") :: string?) or Config.DefaultPrimary)
	offhandButton.Text = "Other hand: " .. ((player:GetAttribute("Secondary") :: string?) or Config.DefaultSecondary)
	local afk = player:GetAttribute("AFK") == true
	afkButton.Text = if afk then "AFK: On" else "AFK: Off"
	afkButton.BackgroundColor3 = if afk then ORANGE else DARK
end

local function zoneLine(elapsed: number): (string, Color3)
	local zone = (match:GetAttribute("NextZone") :: string?) or ""
	local remaining = number("NextZoneAt") - elapsed
	local color = if remaining <= Config.ZoneWarning then ORANGE else WHITE
	if zone == "" then return "Last one standing wins!", ORANGE end
	if zone == "Center" then return "Final fight in " .. clock(remaining), color end
	if zone == "All" then return "Danger everywhere in " .. clock(remaining), ORANGE end
	return (MapInfo.Names[zone] or zone) .. " closes in " .. clock(remaining), color
end

local function refresh()
	local state = (match:GetAttribute("State") :: string?) or "Lobby"
	local inMatch = player:GetAttribute("InMatch") == true
	lobbyPanel.Visible = not inMatch
	watchButton.Visible = state == "Playing" and not spectateBar.Visible
	sub.TextColor3 = WHITE
	if state == "Lobby" then
		top.Text = "Waiting for players"
		sub.Text = string.format("%d ready", number("Ready"))
	elseif state == "Intermission" then
		top.Text = "Match starts in " .. number("Countdown")
		sub.Text = if player:GetAttribute("AFK") == true then "AFK is on: you stay here" else "Get ready!"
	elseif state == "Countdown" then
		top.Text = "Get ready!"
		sub.Text = "Last one standing wins!"
	elseif state == "Playing" then
		local elapsed = number("Elapsed")
		top.Text = string.format("%s    %d left", clock(elapsed), number("Alive"))
		sub.Text, sub.TextColor3 = zoneLine(elapsed)
	else
		local winner = (match:GetAttribute("Winner") :: string?) or ""
		top.Text = if winner ~= "" then winner .. " wins!" else "Nobody wins"
		sub.Text = "Back to the lobby soon"
	end
end

local function pop(label: TextLabel, textValue: string, hold: number)
	label.Text = textValue
	label.Visible = true
	label.TextSize = 170
	TweenService:Create(label, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { TextSize = 130 }):Play()
	task.delay(hold, function()
		if label.Text == textValue then label.Visible = false end
	end)
end

local function addFeed(line: string, color: Color3?)
	local l = text(feed, { Size = UDim2.new(1, 0, 0, 24), TextSize = 20, Text = line, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = color or WHITE, LayoutOrder = math.floor(os.clock() * 10) })
	local lines = feed:GetChildren()
	if #lines > 6 then
		for _, child in lines do
			if child:IsA("TextLabel") then child:Destroy(); break end
		end
	end
	task.delay(6, function()
		if l.Parent then l:Destroy() end
	end)
end

local function showCard(title: string, line: string, seconds: number)
	cardTitle.Text = title
	cardLine.Text = line
	card.Visible = true
	cardUntil = os.clock() + seconds
	task.delay(seconds + 0.05, function()
		if os.clock() >= cardUntil then card.Visible = false end
	end)
end

local function bindHealth(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then return end
	local function update()
		local ratio = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
		TweenService:Create(healthFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(ratio, 1) }):Play()
		healthFill.BackgroundColor3 = if ratio > 0.5 then GREEN elseif ratio > 0.25 then YELLOW else RED
		healthText.Text = tostring(math.ceil(humanoid.Health))
	end
	humanoid.HealthChanged:Connect(update)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update)
	update()
end

local function cycle(list: { string }, current: string, skip: string): string
	local index = table.find(list, current) or 0
	for _ = 1, #list do
		index = index % #list + 1
		if list[index] ~= skip then return list[index] end
	end
	return current
end

local function onNotify(kind: string, a: any, b: any, c: any, d: any, e: any)
	if kind == "Eliminated" then
		addFeed(if b ~= "" then string.format("%s knocked out %s", b, a) else string.format("%s is out", a))
	elseif kind == "Results" then
		-- place, total, xp, coins, won
		local title = if e then "You win!" else string.format("You placed #%d of %d", a, b)
		showCard(title, string.format("+%d XP    +%d coins", c, d), 7)
	elseif kind == "ZoneWarning" then
		addFeed((MapInfo.Names[a] or a) .. " is closing!", ORANGE)
	elseif kind == "ZoneClosed" then
		addFeed((MapInfo.Names[a] or a) .. " closed", ORANGE)
	elseif kind == "FinalZone" then
		addFeed("Final fight! Go to the middle", ORANGE)
	elseif kind == "SuddenDeath" then
		addFeed("Danger everywhere!", RED)
	elseif kind == "ZoneHurt" then
		warnUntil = os.clock() + 1.6
		zoneWarning.Visible = true
		task.delay(1.7, function()
			if os.clock() >= warnUntil then zoneWarning.Visible = false end
		end)
	end
end

-- Show who is being watched (nil hides the bar).
function HudController.SetSpectate(name: string?)
	spectateBar.Visible = name ~= nil
	spectateName.Text = if name then "Watching " .. name else ""
	refresh()
	HudController.SpectateChanged:Fire(name)
end

function HudController.Init()
	match = ReplicatedStorage:WaitForChild("Match")
	build()
end

function HudController.Start()
	match.AttributeChanged:Connect(function(attribute: string)
		local state = match:GetAttribute("State")
		local inMatch = player:GetAttribute("InMatch") == true
		if attribute == "Countdown" and state == "Countdown" and inMatch and number("Countdown") > 0 then
			pop(big, tostring(number("Countdown")), 0.9)
		elseif attribute == "State" and state == "Playing" and inMatch then
			pop(big, "GO!", 0.9)
		end
		refresh()
	end)
	player.AttributeChanged:Connect(function()
		refreshLobbyButtons()
		refresh()
	end)
	Remotes.Get("Notify").OnClientEvent:Connect(onNotify)
	player.CharacterAdded:Connect(bindHealth)
	if player.Character then task.spawn(bindHealth, player.Character) end

	local loadout = Remotes.Get("Loadout")
	local afk = Remotes.Get("Afk")
	local function current(): (string, string)
		return (player:GetAttribute("Primary") :: string?) or Config.DefaultPrimary, (player:GetAttribute("Secondary") :: string?) or Config.DefaultSecondary
	end
	weaponButton.Activated:Connect(function()
		local primary, secondary = current()
		loadout:FireServer(cycle(Config.Primaries, primary, secondary), secondary)
	end)
	offhandButton.Activated:Connect(function()
		local primary, secondary = current()
		loadout:FireServer(primary, cycle(Config.Secondaries, secondary, primary))
	end)
	afkButton.Activated:Connect(function()
		afk:FireServer(player:GetAttribute("AFK") ~= true)
	end)
	refreshLobbyButtons()
	refresh()
end

return HudController
