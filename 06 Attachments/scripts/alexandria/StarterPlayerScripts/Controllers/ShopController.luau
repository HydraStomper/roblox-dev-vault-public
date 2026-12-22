--!strict
-- ShopController (client): the showroom, in a TEMPORARY look (the owner OK'd it until the Figma design is approved).
-- A TAXIS button under the coins opens a panel: the taxi turning on a round platform (drag to spin it), its name,
-- class, fare bonus, six stat bars and price, one big button (BUY / DRIVE / DRIVING / NEED n MORE), arrows to browse
-- the taxis, and a TURBO card (level n/5, UPGRADE). The server decides everything (Services.ShopService, "Shop"
-- remote); this only shows it. Every press clicks and squashes; a purchase gets a sound, a pop and confetti.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local TaxiConfig = require(Shared:WaitForChild("TaxiConfig"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local SoundKit = require(Shared:WaitForChild("SoundKit"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))
local VehicleConfig = require(Shared:WaitForChild("VehicleConfig"))

local ShopController = {}
local player = Players.LocalPlayer
local sounds = SoundKit.new(SoundIds)

local YEL = UITheme.c.yellow
local TEAL = UITheme.c.teal
local BLK = UITheme.c.ink
local NAVY = UITheme.c.navy
local NAVY2 = UITheme.c.navy2
local NAVY3 = UITheme.c.navy3
local GREEN = UITheme.c.green
local GREY = UITheme.c.grey
local ORANGE = UITheme.c.orange
local STATS = { { "speed", "SPEED" }, { "accel", "ACCEL" }, { "handling", "HANDLING" }, { "brakes", "BRAKES" }, { "tough", "TOUGH" }, { "seats", "SEATS" } }

local remote: RemoteEvent
local ui: { [string]: any } = {}
local index = 1
local yaw = 0.6
local dragging = false
local lastX = 0
local idleSpin = true
local busy = false
local shownId = ""
local centre = Vector3.zero
local before: { [string]: any } = {} -- what you had when you pressed BUY or UPGRADE, to show what changed
local radius = 12
local tab = "Cars" -- "Cars" | "Bikes": which ladder the list shows

-- small builders (same look as TaxiController's temporary HUD) ------------------------------------------------------
local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do (o :: any)[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function round(o: GuiObject, r: number?)
	UITheme.corner(o, if r and r >= 0.4 then 999 else UITheme.R.card)
end

local function stroke(o: GuiObject, color: Color3?, t: number?)
	UITheme.stroke(o, if color == nil or color == BLK then UITheme.c.line else color, t or 2, if color == nil or color == BLK then 0.4 else 0.1)
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	return UITheme.label(parent, props)
end

local function box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, props: { [string]: any }?): Frame
	local f = new("Frame", { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = color }, parent)
	if props then for k, v in props do (f :: any)[k] = v end end
	return f
end

local function button(parent: Instance, text: string, x: number, y: number, w: number, h: number, color: Color3, onClick: () -> ()): TextButton
	local b = UITheme.button(parent, text, color, onClick)
	b.Position = UDim2.fromScale(x, y)
	b.Size = UDim2.fromScale(w, h)
	return b
end

local setButton = UITheme.setButton

-- a short side-to-side shake: "you can't do that yet"
local function shake(o: GuiObject)
	local p = o.Position
	for i, dx in { -0.012, 0.012, -0.008, 0.008, 0 } do
		task.delay(i * 0.05, function() o.Position = p + UDim2.fromScale(dx, 0) end)
	end
end

-- player state ---------------------------------------------------------------------------------------------------------
local function coins(): number
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("Coins")
	return if c and c:IsA("IntValue") then c.Value else 0
end

local function owns(id: string): boolean
	local t = TaxiConfig.taxi(id)
	if t and t.pass then return player:GetAttribute("Pass_" .. t.pass) == true end -- pass taxis: set by the store
	local list = player:GetAttribute("Taxis")
	if typeof(list) ~= "string" then return id == "ClassicSaloon" end
	for _, v in string.split(list, ",") do
		if v == id then return true end
	end
	return false
end

-- the taxi actually parked for this player (the server's PlayerTaxis copy), or nil
local function outId(): string?
	local f = Workspace:FindFirstChild("PlayerTaxis")
	local m = f and f:FindFirstChild(player.Name .. "_Taxi")
	local c = m and m:GetAttribute("TaxiId")
	return if typeof(c) == "string" then c else nil
end

local function turboLevel(): number
	local l = player:GetAttribute("TurboLevel")
	return if typeof(l) == "number" then l else 0
end

-- the turning taxi --------------------------------------------------------------------------------------------------------
local function showModel(id: string)
	if id == shownId then return end
	shownId = id
	local vp = ui.viewport :: ViewportFrame
	for _, c in vp:GetChildren() do
		if c:IsA("Model") or c:IsA("BasePart") then c:Destroy() end
	end
	local folder = ReplicatedStorage:FindFirstChild("TaxiModels")
	local src = folder and folder:FindFirstChild(id)
	if not src or not src:IsA("Model") then return end
	local m = src:Clone()
	m.Parent = vp
	local cf, size = m:GetBoundingBox()
	centre = cf.Position
	radius = math.max(size.X, size.Z) * 1.3 + size.Y * 0.5
	-- the round platform it stands on: a dark disc with a taxi-yellow rim
	local floor = cf.Position.Y - size.Y / 2
	local d = math.max(size.X, size.Z) * 1.1
	new("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, d + 1.2, d + 1.2), Color = YEL, Material = Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(centre.X, floor - 0.42, centre.Z) * CFrame.Angles(0, 0, math.pi / 2), Anchored = true }, vp)
	new("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, d, d), Color = Color3.fromRGB(40, 44, 56), Material = Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(centre.X, floor - 0.3, centre.Z) * CFrame.Angles(0, 0, math.pi / 2), Anchored = true }, vp)
end

local function updateCamera(dt: number)
	if not (ui.panel :: Frame).Visible then return end
	if idleSpin and not dragging then yaw += dt * 0.6 end
	local cam = ui.viewCam :: Camera
	local p = centre + Vector3.new(math.sin(yaw) * radius, radius * 0.3, math.cos(yaw) * radius)
	cam.CFrame = CFrame.lookAt(p, centre + Vector3.new(0, -0.3, 0))
end

-- small celebrations on the panel -------------------------------------------------------------------------------------------
local function confetti(parent: GuiObject)
	local colors = { YEL, TEAL, ORANGE, GREEN, Color3.fromRGB(255, 90, 120), Color3.new(1, 1, 1) }
	for i = 1, 28 do
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.014, 0.03),
			BackgroundColor3 = colors[(i % #colors) + 1], BorderSizePixel = 0, ZIndex = 20, Rotation = math.random(0, 360) }, parent)
		local a = math.random() * 2 * math.pi
		local r = 0.25 + math.random() * 0.3
		local to = UDim2.fromScale(0.5 + math.cos(a) * r, 0.45 + math.sin(a) * r * 0.9 + 0.15)
		TweenService:Create(f, TweenInfo.new(0.9 + math.random() * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = to, Rotation = f.Rotation + math.random(-360, 360), BackgroundTransparency = 1 }):Play()
		task.delay(1.5, function() f:Destroy() end)
	end
end

-- how long a full turbo meter lasts and how long an empty one takes to fill, in seconds, at a turbo level
local function turboSpec(level: number): (number, number)
	return 1 / (TaxiConfig.TURBO_DRAIN * (1 - TaxiConfig.TURBO_LAST_PER_LEVEL * level)),
		1 / (TaxiConfig.TURBO_REFILL * (1 + TaxiConfig.TURBO_REFILL_PER_LEVEL * level))
end

local function kmh(id: string): number
	local t = TaxiConfig.taxi(id)
	return math.floor(VehicleConfig.get(if t then t.config else id).topSpeed * 0.9 + 0.5) -- 4 studs a metre
end

-- `hold`: seconds on screen (a list of what changed needs longer to read than one word)
local function cheer(text: string, color: Color3, hold: number?)
	local pop = ui.cheer :: TextLabel
	pop.Text = text; pop.TextColor3 = color; pop.Visible = true; pop.TextTransparency = 0
	pop.Size = UDim2.fromScale(0.7, 0.14 * #string.split(text, "\n"))
	local s = ui.cheerScale :: UIScale
	s.Scale = 0.3
	TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(hold or 1.1, function()
		if pop.Text ~= text then return end
		TweenService:Create(pop, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		task.delay(0.4, function() if pop.TextTransparency >= 1 then pop.Visible = false end end)
	end)
end

-- the two ladders: TAXIS indexes of the shown tab, in showroom order
local function tabOf(t: TaxiConfig.Taxi): string
	return if t.class == "Bikes" then "Bikes" else "Cars"
end

local function tabList(): { number }
	local list = {}
	for i, t in TaxiConfig.TAXIS do if tabOf(t) == tab then table.insert(list, i) end end
	return list
end

-- the scrolling list on the left: one row per vehicle in the tab (name + price / OWNED / DRIVING / lock)
local function updateRows()
	local sf = ui.list :: ScrollingFrame
	for i, row in ui.rows :: { [number]: { [string]: any } } do
		local t = TaxiConfig.TAXIS[i]
		local status = row.status :: TextLabel
		if outId() == t.id then status.Text = "DRIVING"; status.TextColor3 = GREEN
		elseif owns(t.id) then status.Text = "OWNED"; status.TextColor3 = GREEN
		elseif t.pass then status.Text = "🔒 VIP PASS"; status.TextColor3 = YEL
		else status.Text = tostring(t.price); status.TextColor3 = if coins() >= t.price then YEL else Color3.fromRGB(190, 200, 230) end
		local sel = i == index;
		(row.stroke :: UIStroke).Color = if sel then YEL else BLK;
		(row.stroke :: UIStroke).Thickness = if sel then 3 else 2;
		(row.button :: TextButton).BackgroundColor3 = if sel then NAVY3 else NAVY2
		if sel then
			-- keep the chosen row in view
			local b = row.button :: TextButton
			local top = b.AbsolutePosition.Y - sf.AbsolutePosition.Y + sf.CanvasPosition.Y
			local h = sf.AbsoluteSize.Y
			if top < sf.CanvasPosition.Y then sf.CanvasPosition = Vector2.new(0, top)
			elseif top + b.AbsoluteSize.Y > sf.CanvasPosition.Y + h then sf.CanvasPosition = Vector2.new(0, top + b.AbsoluteSize.Y - h) end
		end
	end
end

-- the panel ----------------------------------------------------------------------------------------------------------------
local refresh: () -> ()

-- rows get a pixel height from the list's width (AutomaticCanvasSize ignores aspect-ratio constraints, so the list
-- would not scroll)
local function rowSize(): UDim2
	return UDim2.new(1, -10, 0, math.max(28, math.floor(((ui.list :: ScrollingFrame).AbsoluteSize.X - 10) / 2.1)))
end

local function buildRows()
	local sf = ui.list :: ScrollingFrame
	for _, c in sf:GetChildren() do if c:IsA("GuiButton") then c:Destroy() end end
	ui.rows = {}
	for order, i in tabList() do
		local t = TaxiConfig.TAXIS[i]
		local b = new("TextButton", { Size = rowSize(), BackgroundColor3 = NAVY2, Text = "", AutoButtonColor = false, LayoutOrder = order }, sf)
		round(b, 0.25)
		local s = new("UIStroke", { Color = BLK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		label(b, { Text = string.upper(t.name), Position = UDim2.fromScale(0.06, 0.04), Size = UDim2.fromScale(0.88, 0.54), TextScaled = false, TextSize = 15, TextWrapped = true })
		local status = label(b, { Text = "", Position = UDim2.fromScale(0.06, 0.6), Size = UDim2.fromScale(0.88, 0.32), TextScaled = false, TextSize = 14 })
		b.Activated:Connect(function()
			if index == i then return end
			index = i
			sounds:Play("UIHover")
			refresh()
		end)
		ui.rows[i] = { button = b, status = status, stroke = s }
	end
end

-- show a tab; keep the chosen vehicle if it is in it, else the one you drive there, else the first
local function setTab(name: string)
	if tab ~= name or not ui.rows then
		tab = name
		buildRows()
	end
	for _, b in { "Cars", "Bikes" } do
		local on = b == tab
		local tb = ui["tab" .. b] :: TextButton
		UITheme.setButton(tb, string.upper(b), if on then (if b == "Cars" then YEL else TEAL) else NAVY3)
	end
	if tabOf(TaxiConfig.TAXIS[index]) ~= tab then
		local list = tabList()
		index = list[1]
		local cur = outId() or player:GetAttribute("Taxi")
		for _, i in list do if TaxiConfig.TAXIS[i].id == cur then index = i end end
	end
end

function refresh()
	if not ui.panel then return end
	local t = TaxiConfig.TAXIS[index]
	local have = coins()
	showModel(t.id);
	(ui.coinText :: TextLabel).Text = tostring(have);
	(ui.name :: TextLabel).Text = string.upper(t.name);
	(ui.class :: TextLabel).Text = string.upper(t.class);
	(ui.fareText :: TextLabel).Text = "FARES x" .. tostring(t.fare);
	(ui.fareBadge :: Frame).BackgroundColor3 = if t.fare > 1 then TEAL else GREY;
	local list = tabList()
	local pos = table.find(list, index) or 1;
	(ui.page :: TextLabel).Text = tostring(pos) .. " / " .. tostring(#list)
	if ui.rows then updateRows() end
	for _, s in STATS do
		local v = (t.stats :: any)[s[1]] :: number
		TweenService:Create(ui.stat[s[1]] :: Frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(math.clamp(v, 0.04, 1), 1) }):Play()
	end
	local owned = owns(t.id)
	local priceText = ui.priceText :: TextLabel
	priceText.Text = if owned then "OWNED" elseif t.pass then "VIP PASS" elseif t.price == 0 then "FREE" else tostring(t.price);
	(ui.priceCoin :: Frame).Visible = not owned and not t.pass and t.price > 0
	local main = ui.main :: TextButton
	if outId() == t.id then
		setButton(main, "DRIVING", GREY)
	elseif owned then
		setButton(main, "DRIVE", YEL)
	elseif t.pass then
		setButton(main, "🔒 VIP PASS", GREY)
	elseif have >= t.price then
		setButton(main, "BUY", GREEN)
	else
		setButton(main, "NEED " .. tostring(t.price - have) .. " MORE", GREY)
	end
	-- turbo card
	local level = turboLevel()
	for i, pip in ui.pips :: { Frame } do pip.BackgroundColor3 = if i <= level then ORANGE else NAVY end;
	(ui.turboText :: TextLabel).Text = "TURBO " .. tostring(level) .. "/" .. tostring(#TaxiConfig.TURBO_PRICES)
	local price = TaxiConfig.TURBO_PRICES[level + 1]
	-- what the turbo does now, and what the next level makes it
	local lasts, fills = turboSpec(level)
	local spec = string.format("LASTS %.1fs  FILLS IN %.0fs", lasts, fills)
	if price then
		local l2, f2 = turboSpec(level + 1)
		spec = string.format("LASTS %.1fs > %.1fs   FILLS IN %.0fs > %.0fs", lasts, l2, fills, f2)
	end;
	(ui.turboSpec :: TextLabel).Text = spec
	local up = ui.upgrade :: TextButton
	if not price then
		setButton(up, "MAX", GREY)
	elseif have >= price then
		setButton(up, "UPGRADE  " .. tostring(price), GREEN)
	else
		setButton(up, "NEED " .. tostring(price - have), GREY)
	end
end

local function send(msg: { [string]: any })
	if busy then return end
	busy = true
	before = { taxi = player:GetAttribute("Taxi"), turbo = turboLevel() }
	remote:FireServer(msg)
	task.delay(2, function() busy = false end) -- never stuck if a reply is lost
end

local function onMain()
	local t = TaxiConfig.TAXIS[index]
	if outId() == t.id then
		shake(ui.main)
	elseif owns(t.id) then
		send({ action = "drive", id = t.id })
	elseif t.pass then
		-- no purchase prompt here: the pass is sold in the store
		sounds:Play("Error")
		shake(ui.main)
		cheer("Get the VIP PASS\nin the store!", YEL, 2)
	elseif coins() >= t.price then
		send({ action = "buy", id = t.id })
	else
		sounds:Play("Error")
		shake(ui.main)
	end
end

local function onUpgrade()
	local price = TaxiConfig.TURBO_PRICES[turboLevel() + 1]
	if price and coins() >= price then
		send({ action = "turbo" })
	else
		sounds:Play("Error")
		shake(ui.upgrade)
	end
end

local function browse(step: number)
	local list = tabList()
	local pos = table.find(list, index) or 1
	index = list[(pos - 1 + step) % #list + 1]
	sounds:Play("UIHover")
	refresh()
end

-- `which`: the tab to open on (the TAXIS / BIKES buttons); nil = the tab of what you drive now
local function open(show: boolean, which: string?)
	local panel = ui.panel :: Frame
	local s = ui.panelScale :: UIScale
	if show then
		-- start on the taxi you are driving now
		local cur = outId() or player:GetAttribute("Taxi")
		for i, t in TaxiConfig.TAXIS do if t.id == cur then index = i end end
		setTab(which or tabOf(TaxiConfig.TAXIS[index]))
		refresh()
		panel.Visible = true
		UITheme.pop(s, true)
		sounds:Play("UIOpen")
	elseif panel.Visible then
		sounds:Play("UIClose")
		UITheme.pop(s, false)
		task.delay(0.15, function() if s.Scale < 1 then panel.Visible = false end end)
	end
end

local function onResult(msg: { [string]: any })
	if msg.type ~= "Result" then return end
	busy = false
	if msg.ok then
		if msg.action == "buy" then
			sounds:Play("Purchase")
			-- what changed against the one you drove before
			local old, new_ = TaxiConfig.taxi(if typeof(before.taxi) == "string" then before.taxi else "ClassicSaloon"), TaxiConfig.taxi(msg.id)
			local text = if new_ and new_.class == "Bikes" then "NEW BIKE!" else "NEW TAXI!"
			if old and new_ then
				text ..= string.format("\nTOP SPEED %d > %d km/h\nFARES x%s > x%s", kmh(old.id), kmh(new_.id), tostring(old.fare), tostring(new_.fare))
			end
			cheer(text, YEL, 3.5)
			confetti(ui.panel)
		elseif msg.action == "turbo" then
			sounds:Play("Upgrade")
			local l1, f1 = turboSpec(if typeof(before.turbo) == "number" then before.turbo else msg.level - 1)
			local l2, f2 = turboSpec(msg.level)
			cheer(string.format("TURBO %d!\nLASTS %.1fs > %.1fs\nFILLS IN %.0fs > %.0fs", msg.level, l1, l2, f1, f2), ORANGE, 3.5)
			confetti(ui.panel)
		elseif msg.action == "drive" then
			sounds:Play("Pop")
			open(false)
		end
	else
		sounds:Play("Error")
		cheer(if msg.why == "coins" then "Need more coins" elseif msg.why == "max" then "Turbo is full!" else "Already yours!", Color3.new(1, 1, 1))
	end
	task.delay(0.1, refresh) -- attributes arrive with the reply
end

local function build()
	local gui = new("ScreenGui", { Name = "Showroom", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	-- TAXIS and BIKES are tiles in the HUD rail (UITheme): the same showroom, opened on the cars or the bikes
	UITheme.rail("\u{1F695}", "TAXIS", UITheme.c.yellow, 1, function() open(not (ui.panel :: Frame).Visible, "Cars") end)
	UITheme.rail("\u{1F3CD}", "BIKES", UITheme.c.teal, 2, function() open(not (ui.panel :: Frame).Visible, "Bikes") end)

	local shell = UITheme.panel(gui, "", 0.97, 0.97, 2.0)
	local panel = shell.frame
	ui.panelScale = shell.scale
	ui.panel = panel
	-- tabs: the two ladders
	ui.tabCars = button(panel, "CARS", 0.03, 0.045, 0.2, 0.095, YEL, function() if tab ~= "Cars" then setTab("Cars"); refresh() end end)
	ui.tabBikes = button(panel, "BIKES", 0.245, 0.045, 0.2, 0.095, TEAL, function() if tab ~= "Bikes" then setTab("Bikes"); refresh() end end)
	-- left: every vehicle of the tab in a list that scrolls (20+ entries on a phone)
	local sf = new("ScrollingFrame", { Position = UDim2.fromScale(0.03, 0.17), Size = UDim2.fromScale(0.2, 0.7), BackgroundTransparency = 1,
		BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 6, ScrollBarImageColor3 = YEL, ElasticBehavior = Enum.ElasticBehavior.Always }, panel)
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
	new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 2), PaddingBottom = UDim.new(0, 3) }, sf)
	ui.list = sf
	sf:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		for _, c in sf:GetChildren() do if c:IsA("GuiButton") then c.Size = rowSize() end end
	end)
	-- your coins, top right
	local coinBox = box(panel, 0.6, 0.045, 0.22, 0.095, NAVY2)
	round(coinBox, 0.5)
	stroke(coinBox, YEL, 2)
	local coin = box(coinBox, 0.06, 0.15, 0.7, 0.7, YEL)
	new("UIAspectRatioConstraint", { AspectRatio = 1 }, coin)
	round(coin, 0.5)
	stroke(coin, BLK, 2)
	ui.coinText = label(coinBox, { Text = "0", Position = UDim2.fromScale(0.3, 0.15), Size = UDim2.fromScale(0.64, 0.7), TextXAlignment = Enum.TextXAlignment.Left })
	-- close

	-- left: the turning taxi
	local vpBack = box(panel, 0.245, 0.17, 0.285, 0.58, NAVY2)
	round(vpBack, 0.08)
	stroke(vpBack, BLK, 2)
	local vp = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 170, 180),
		LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -2, -1.5) }, vpBack)
	local cam = new("Camera", { FieldOfView = 40 }, vp)
	vp.CurrentCamera = cam
	ui.viewport = vp
	ui.viewCam = cam
	label(vpBack, { Text = "drag to spin", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.97), Size = UDim2.fromScale(0.7, 0.09),
		TextColor3 = Color3.fromRGB(190, 200, 230) })
	vp.InputBegan:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = true; idleSpin = false; lastX = io.Position.X
		end
	end)
	UserInputService.InputChanged:Connect(function(io: InputObject)
		if dragging and (io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch) then
			yaw -= (io.Position.X - lastX) * 0.012
			lastX = io.Position.X
		end
	end)
	UserInputService.InputEnded:Connect(function(io: InputObject)
		if dragging and (io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			task.delay(2, function() if not dragging then idleSpin = true end end)
		end
	end)
	-- arrows to browse, and which one of how many
	button(panel, "<", 0.245, 0.78, 0.07, 0.09, YEL, function() browse(-1) end)
	button(panel, ">", 0.46, 0.78, 0.07, 0.09, YEL, function() browse(1) end)
	ui.page = label(panel, { Text = "1 / 3", Position = UDim2.fromScale(0.325, 0.785), Size = UDim2.fromScale(0.125, 0.08) })

	-- right: name, class, fare bonus, stats, price, the big button
	ui.name = label(panel, { Text = "", Position = UDim2.fromScale(0.56, 0.17), Size = UDim2.fromScale(0.41, 0.09), TextXAlignment = Enum.TextXAlignment.Left })
	ui.class = label(panel, { Text = "", Position = UDim2.fromScale(0.56, 0.26), Size = UDim2.fromScale(0.25, 0.05), TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = YEL })
	local badge = box(panel, 0.78, 0.25, 0.19, 0.07, TEAL)
	round(badge, 0.5)
	stroke(badge, BLK, 2)
	ui.fareText = label(badge, { Text = "FARES x1", Position = UDim2.fromScale(0.08, 0.12), Size = UDim2.fromScale(0.84, 0.76) })
	ui.fareBadge = badge
	ui.stat = {}
	for i, s in STATS do
		local y = 0.34 + (i - 1) * 0.058
		label(panel, { Text = s[2], Position = UDim2.fromScale(0.56, y), Size = UDim2.fromScale(0.15, 0.045), TextXAlignment = Enum.TextXAlignment.Left })
		local back = box(panel, 0.72, y + 0.006, 0.25, 0.034, NAVY2)
		round(back, 0.5)
		stroke(back, BLK, 2)
		local fill = box(back, 0, 0, 0.5, 1, YEL, { BorderSizePixel = 0 })
		round(fill, 0.5)
		ui.stat[s[1]] = fill
	end
	local priceCoin = box(panel, 0.56, 0.705, 0.05, 0.05, YEL)
	new("UIAspectRatioConstraint", { AspectRatio = 1 }, priceCoin)
	round(priceCoin, 0.5)
	stroke(priceCoin, BLK, 2)
	ui.priceCoin = priceCoin
	ui.priceText = label(panel, { Text = "", Position = UDim2.fromScale(0.6, 0.695), Size = UDim2.fromScale(0.36, 0.07), TextXAlignment = Enum.TextXAlignment.Left })
	ui.main = button(panel, "BUY", 0.56, 0.77, 0.41, 0.11, GREEN, onMain)

	-- turbo card, bottom left
	local card = box(panel, 0.03, 0.875, 0.94, 0.11, NAVY2)
	round(card, 0.4)
	stroke(card, ORANGE, 2)
	ui.turboText = label(card, { Text = "TURBO 0/5", Position = UDim2.fromScale(0.04, 0.06), Size = UDim2.fromScale(0.26, 0.5), TextXAlignment = Enum.TextXAlignment.Left })
	ui.turboSpec = label(card, { Text = "", Position = UDim2.fromScale(0.04, 0.55), Size = UDim2.fromScale(0.54, 0.42), TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(190, 200, 230) })
	ui.pips = {}
	for i = 1, #TaxiConfig.TURBO_PRICES do
		local pip = box(card, 0.33 + (i - 1) * 0.052, 0.12, 0.04, 0.4, NAVY)
		new("UIAspectRatioConstraint", { AspectRatio = 1 }, pip)
		round(pip, 0.5)
		stroke(pip, BLK, 2)
		table.insert(ui.pips, pip)
	end
	ui.upgrade = button(card, "UPGRADE", 0.6, 0.1, 0.38, 0.8, GREEN, onUpgrade)

	-- the pop for purchases
	ui.cheer = label(panel, { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.6, 0.14),
		TextColor3 = YEL, Visible = false, ZIndex = 21 })
	ui.cheerScale = new("UIScale", {}, ui.cheer)
end

function ShopController.Start()
	remote = Remotes.Get("Shop")
	build()
	remote.OnClientEvent:Connect(onResult)
	RunService.RenderStepped:Connect(updateCamera)
	-- keep the panel right when coins, taxis or the turbo level change
	for _, a in { "Taxis", "Taxi", "TurboLevel" } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	-- a pass bought while the showroom is open unlocks its taxi at once
	for _, t in TaxiConfig.TAXIS do
		if t.pass then player:GetAttributeChangedSignal("Pass_" .. t.pass):Connect(refresh) end
	end
	task.spawn(function()
		local ls = player:WaitForChild("leaderstats", 30)
		local c = ls and ls:WaitForChild("Coins", 10)
		if c and c:IsA("IntValue") then c.Changed:Connect(refresh) end
	end)
	local f = Workspace:WaitForChild("PlayerTaxis", 30)
	if f then
		f.ChildAdded:Connect(function() task.wait(0.2); refresh() end)
		f.ChildRemoved:Connect(refresh)
	end
end

return ShopController
