--!strict
-- HudUI: the run HUD, laid out from the owner's reference: goal and field bar on top, objectives on the left, money and bag bottom left, hotbar in the middle,
-- gems and timer bottom right. A window or the Barn view hides what would sit behind it.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local Stats = require(Shared:WaitForChild("Stats"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local UI = Shared:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Cursor = require(UI:WaitForChild("Cursor"))
local Fx = require(script.Parent.Fx)
local BarnClient = require(script.Parent.BarnClient)
local LiftClient = require(script.Parent.LiftClient)

local Hud = {}

local player = Players.LocalPlayer
local c: any
local saleUntil = 0
local SALE_ROLL = 1.1
local RED = Color3.fromRGB(255, 70, 70)

local function onCarry()
	local n, max = player:GetAttribute("Carry") or 0, player:GetAttribute("CarryMax") or 10
	local box = c.CarryBox
	Kit.Set(box.ValueLabel, n .. "/" .. max)
	local full = n >= max
	box.ValueLabel.TextColor3 = if full then RED else Color3.new(1, 1, 1)
	if full and not box:GetAttribute("Shaking") then
		box:SetAttribute("Shaking", true)
		task.spawn(function()
			local base = box.Position
			for i = 1, 8 do
				box.Position = base + UDim2.fromScale(0.004 * (if i % 2 == 0 then 1 else -1), 0)
				task.wait(0.04)
			end
			box.Position = base
			task.wait(1.2)
			box:SetAttribute("Shaking", false)
		end)
	end
end

local function onField()
	local state = ReplicatedStorage:FindFirstChild("RunState")
	if not state then return end
	local p = state:GetAttribute("Pasture") or 1
	local total = (Config.Pastures[p] :: any).count
	local left = state:GetAttribute("Left" .. p) or total
	local pb = c.FieldButton
	Kit.Set(pb.Plaque.FieldLabel, "FIELD " .. p .. "/8")
	local pct = if total > 0 then math.clamp((total - left) / total, 0, 1) else 0
	Kit.Set(pb.ProgressBar.ValueLabel, (total - left) .. "/" .. total .. " sheep")
	-- the last field is the boss fight (Phase 4): the bar shows the Mega Ram's wool going down
	local flock = ReplicatedStorage:FindFirstChild("Flock")
	local mega = flock and flock:FindFirstChild(tostring(Config.MegaId))
	if p == 8 and mega and Config.Test.Boss and not state:GetAttribute("MegaDown") then
		local max = Config.Sheep[Config.SheepByName.MegaRam].tufts
		local w = (mega:GetAttribute("W") or max) :: number
		pct = math.clamp(w / max, 0, 1)
		Kit.Set(pb.ProgressBar.ValueLabel, "MEGA RAM " .. w .. "/" .. max .. " wool")
	end
	TweenService:Create(pb.ProgressBar.Fill, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(math.max(pct, 0.012), 1) }):Play()
	local t = (state:GetAttribute("Elapsed") or 0) :: number
	Kit.Set(c.TimerLabel, string.format("%02d:%02d:%02d", t // 3600, (t % 3600) // 60, t % 60))
end

local function hotbar()
	local run = Store.Run
	local bar = c.Hotbar
	local slot = player:GetAttribute("Slot") or 1
	for i = 1, 3 do
		local btn = bar:FindFirstChild("Slot" .. i .. "Button")
		local has = i == 1 or (i == 2 and run.helpers ~= nil and run.helpers.FluffBomb == true) or (i == 3 and (run.lift or "") ~= "")
		btn.Visible = has
		if has then
			btn.ItemIcon.Image = IconMap[if i == 1 then (run.tool or "RustyScissors") elseif i == 2 then "FluffBomb" else "ArrowUp"] or ""
			local on = if i == 3 then player:GetAttribute("LiftUp") == true else slot == i
			btn.Background.BackgroundColor3 = if on then Color3.fromRGB(120, 200, 255) else Color3.new(1, 1, 1)
			btn.Background.BackgroundTransparency = if on then 0.35 else 0.78
		end
	end
end

local function money()
	local label = c.CoinBox.ValueLabel
	local value = player:GetAttribute("Coins") or 0
	if os.clock() < saleUntil then
		-- a sale rolls slowly, its tick rising the whole way
		Kit.Roll(label, value, SALE_ROLL, 12, function(k) Fx.Sound("UIHover", { pitch = 0.9 + k * 0.8 }) end)
	else
		Kit.Roll(label, value)
	end
end

local function multiplier()
	local p = Store.Profile
	local m = Stats.SellMultiplier({ perks = p.perks or {}, class = p.class or "Farmhand", passes = p.passes or {}, boosts = p.boosts or {} }, os.time())
	Kit.Set(c.CoinBox.MultLabel, string.format("x%.2f", m))
	-- Task C: "x1.00" means nothing to a new player; it shows only once something makes wool sell for more
	Kit.Show(c.CoinBox.MultLabel, m > 1.001)
end

-- ---- objectives: two lines, ticked with a pop when done. The tutorial keeps them away until it ends.
local goals: { any } = {}
local holdUntil = 0 -- a finished goal stays up a moment before the next one takes its place
local function objectives(list: { any })
	goals = list
	if os.clock() < holdUntil then return end
	local learning = c:GetAttribute("Learning") == true
	for i = 1, 2 do
		local row = c:FindFirstChild("Obj" .. i .. "Row")
		local o = list[i]
		row.Visible = o ~= nil and not learning
		if o then
			Kit.Set(row.Label, if o.kind == "sheep" or o.kind == "sold" then o.text .. "  " .. Kit.Num(o.have) .. "/" .. Kit.Num(o.need) else o.text)
			row.Box.Check.Visible = false
		end
	end
	Kit.Show(c.ObjectivesLabel, #list > 0 and not learning)
end

-- a goal finished during the tutorial, while the goals are hidden: its tick waits for the tutorial to end, so the player still sees it
local waiting: { { text: string, gems: number } } = {}

local function objectiveDone(text: string, gems: number)
	if c:GetAttribute("Learning") == true then
		table.insert(waiting, { text = text, gems = gems })
		return
	end
	-- two goals done at once: the second waits for the first one's moment to end
	if os.clock() < holdUntil then
		task.delay(holdUntil - os.clock() + 0.25, objectiveDone, text, gems)
		return
	end
	local row = c.Obj1Row
	row.Visible = true
	Kit.Set(row.Label, text .. "  +" .. gems)
	row.Box.Check.Visible = true
	row.Label.TextColor3 = Color3.fromRGB(120, 255, 120)
	Kit.Pop(row, 1.3)
	Fx.Sound("Milestone")
	holdUntil = os.clock() + 1.6
	task.delay(1.65, function()
		row.Label.TextColor3 = Color3.new(1, 1, 1)
		objectives(goals)
		Kit.Pop(row, 1.1)
	end)
end

-- Owner, Update 4: a small line above the gems tells computer players how to free the mouse. Phones have no Alt key, so it is not shown there.
local function altHint()
	local box = c.GemBox :: GuiObject
	local l = Instance.new("TextLabel")
	l.Name = "AltHint"
	l.AnchorPoint = Vector2.new(0.5, 1)
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(box.Size.X.Scale * 1.15, box.Size.Y.Scale * 0.3)
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Text = "Press ALT to use your mouse" -- Task C: kid words, not "cursor"
	l.ZIndex = box.ZIndex
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.new(0, 0, 0)
	s.Parent = l
	l.Parent = box.Parent
	local function place()
		local touch = Kit.IsPhone()
		l.Visible = not touch and box.Visible -- it belongs to the gems: the tutorial hides them, and it goes with them
		l.Position = UDim2.new(box.Position.X.Scale, 0, box.Position.Y.Scale - box.Size.Y.Scale * 0.5 - 0.004, 0)
	end
	place()
	box:GetPropertyChangedSignal("Position"):Connect(place)
	box:GetPropertyChangedSignal("Visible"):Connect(place)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(place)
	-- once the mouse is free the line says how to lock it again
	Cursor.Changed:Connect(function()
		l.Text = if Cursor.AltFree then "Press ALT to aim again" else "Press ALT to use your mouse"
	end)
end

function Hud.Init() end

function Hud.Start()
	c = Kit.Canvas("RunHUD")
	-- Owner, Update 4: Tab opens the Index. Roblox's own player list also takes Tab, so it is off in a run.
	task.spawn(function()
		for _ = 1, 20 do
			if pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end) then break end
			task.wait(0.5)
		end
	end)
	for _, bg in { c.Hotbar.Slot1Button.Background, c.Hotbar.Slot2Button.Background, c.Hotbar.Slot3Button.Background } do bg.Rotation = 45 end
	Kit.Show(c.CursorHint, false)
	Kit.Set(c.CursorHint, "Mouse free! Press ALT to aim again")
	c.Crosshair.Rotation = 45
	-- the thumbstick and the jump button live in the bottom corners, so money and the timer step out of their way.
	-- Laid out again whenever the device's input changes: a device can report touch a moment after the HUD starts.
	local base: { [string]: UDim2 } = {}
	for _, name in { "CoinBox", "CarryBox", "GemBox", "TimerLabel", "TimerLabelShadow" } do
		local g = c:FindFirstChild(name) :: GuiObject?
		if g then base[name] = g.Position end
	end
	local function layout()
		local touch = Kit.IsPhone()
		c.ShopButton.KeyCap.Visible = not touch
		c.IndexButton.KeyCap.Visible = not touch
		for name, pos in base do
			local g = c:FindFirstChild(name) :: GuiObject?
			if g then
				if not touch then
					g.Position = pos
				elseif name == "CoinBox" or name == "CarryBox" then
					g.Position = pos - UDim2.fromScale(0, 0.29)
				else
					g.Position = pos - UDim2.fromScale(0.13, 0)
				end
			end
		end
	end
	layout()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	altHint()
	Remotes.Get("SellFx").OnClientEvent:Connect(function() saleUntil = os.clock() + 0.5 end)
	player:GetAttributeChangedSignal("Coins"):Connect(money)
	player:GetAttributeChangedSignal("Gems"):Connect(function() Kit.Roll(c.GemBox.ValueLabel, player:GetAttribute("Gems") or 0) end)
	player:GetAttributeChangedSignal("Carry"):Connect(onCarry)
	player:GetAttributeChangedSignal("CarryMax"):Connect(onCarry)
	player:GetAttributeChangedSignal("Slot"):Connect(hotbar)
	player:GetAttributeChangedSignal("LiftUp"):Connect(hotbar)
	Store.Changed:Connect(function()
		hotbar()
		multiplier()
	end)
	local state = ReplicatedStorage:WaitForChild("RunState")
	state.AttributeChanged:Connect(onField)
	task.spawn(function()
		local mega = ReplicatedStorage:WaitForChild("Flock"):WaitForChild(tostring(Config.MegaId), 60)
		if mega then mega:GetAttributeChangedSignal("W"):Connect(onField) end
	end)
	-- the Studio-only No Rewards test (Task A): no coins or gems on screen
	local function hideRewards()
		if state:GetAttribute("NoRewards") ~= true then return end
		for _, name in { "CoinBox", "GemBox" } do
			local g = c:FindFirstChild(name) :: GuiObject?
			if g then
				g.Visible = false
				g:GetPropertyChangedSignal("Visible"):Connect(function()
					if g.Visible then g.Visible = false end
				end)
			end
		end
	end
	hideRewards()
	state:GetAttributeChangedSignal("NoRewards"):Connect(hideRewards)
	onField()
	onCarry()
	money()
	hotbar()
	multiplier()
	Kit.Roll(c.GemBox.ValueLabel, player:GetAttribute("Gems") or 0)
	objectives({})
	c:GetAttributeChangedSignal("Learning"):Connect(function()
		objectives(goals)
		if c:GetAttribute("Learning") ~= true and #waiting > 0 then
			local list = waiting
			waiting = {}
			for i, d in list do task.delay(0.8 + (i - 1) * 2, objectiveDone, d.text, d.gems) end
		end
	end)
	Remotes.Get("Objectives").OnClientEvent:Connect(objectives)
	Remotes.Get("ObjectiveDone").OnClientEvent:Connect(objectiveDone)
	Kit.Press(c.FieldButton, function() Remotes.Get("FindSheep"):FireServer() end)
	Kit.Press(c.ShopButton, function() Kit.Toggle("RobuxStore") end)
	Kit.Press(c.IndexButton, function() Kit.Toggle("Index") end)
	Kit.Press(c.SettingsButton, function() Kit.Toggle("Settings") end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if c:GetAttribute("Learning") == true then return end -- the tutorial hides the Shop and Index, and their keys wait too
		if input.KeyCode == Enum.KeyCode.R then Kit.Toggle("RobuxStore") end
		if input.KeyCode == Enum.KeyCode.Tab then Kit.Toggle("Index") end
	end)
	-- a window takes the top of the screen, and the Barn view takes all of it
	Kit.Changed:Connect(function()
		local open = Kit.AnyOpen()
		c.FieldButton.Visible = not open and c:GetAttribute("Learning") ~= true -- the tutorial's badge has its place
		c.GoalPill.Visible = not open
		c.Crosshair.Visible = not open
	end)
	Cursor.Changed:Connect(function(free)
		Kit.Show(c.CursorHint, free and Cursor.AltFree)
		c.Crosshair.Visible = not free
	end)
	BarnClient.Changed:Connect(function(on) Kit.Gui("RunHUD").Enabled = not on end)
	local bar = c.Hotbar
	for i = 1, 2 do
		Kit.Press(bar:FindFirstChild("Slot" .. i .. "Button"), function() Remotes.Get("Equip"):FireServer(i) end)
	end
	Kit.Press(bar.Slot3Button, LiftClient.Use)
	-- Task B: the Fluff Bomb slot is dim while it recharges, and pops with a sound the moment it is ready again
	local bombWasReady = true
	task.spawn(function()
		while true do
			task.wait(0.1)
			local btn = bar.Slot2Button
			local ready = os.clock() >= ((player:GetAttribute("BombReady") or 0) :: number)
			btn.ItemIcon.ImageTransparency = if ready then 0 else 0.65
			if ready and not bombWasReady and btn.Visible then
				Kit.Pop(btn, 1.25)
				Fx.Sound("Pop", { pitch = 1.2 })
			end
			bombWasReady = ready
		end
	end)
	player:GetAttributeChangedSignal("BombNotYet"):Connect(function() Kit.Pop(bar.Slot2Button, 1.15) end)
end

return Hud
