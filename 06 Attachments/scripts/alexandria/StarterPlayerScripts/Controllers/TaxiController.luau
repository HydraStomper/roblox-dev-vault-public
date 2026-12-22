--!strict
-- TaxiController (client): what the driver sees of the taxi job. World markers (pick-up ring and arrow, drop-off
-- ring and beam), and a TEMPORARY HUD (plain shapes, owner OK'd it until the Figma HUD is approved):
-- one goal line with an arrow, a minimap with the GPS route (GpsMap), coins, fare, speed, fuel and turbo bars, and big buttons on phones.
-- Payout is celebrated: big +fare pop, coin count-up, rising coin ticks, confetti. The server decides everything;
-- this only shows it ("Taxi" remote from TaxiService).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local TaxiConfig = require(Shared:WaitForChild("TaxiConfig"))
local SoundKit = require(Shared:WaitForChild("SoundKit"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))
local VFXKit = require(Shared:WaitForChild("VFXKit"))
local DriveInput = require(script.Parent:WaitForChild("DriveInput"))
local GpsMap = require(script.Parent:WaitForChild("GpsMap"))

local TaxiController = {}
local player = Players.LocalPlayer
local sounds = SoundKit.new(SoundIds)

local YEL = Color3.fromRGB(255, 205, 40)
local TEAL = Color3.fromRGB(0, 190, 200)
local BLK = Color3.fromRGB(20, 20, 24)
local NAVY = Color3.fromRGB(16, 24, 56)
local RED = Color3.fromRGB(230, 60, 50)

type Goal = { kind: string, pos: Vector3, name: string?, fare: number? }
local goal: Goal? = nil
local fuelPos: Vector3? = nil
local lastLowBeep = 0
local boarding = false
local ui: { [string]: any } = {}
local markers: Folder
local arrowAnchor: BasePart? = nil
local shownCoins = 0

-- small builders ---------------------------------------------------------------------------------------------------
local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do (o :: any)[k] = v end
	if parent then o.Parent = parent end
	return o
end

local UITheme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UITheme"))

local function round(o: GuiObject, r: number?)
	UITheme.corner(o, if r and r >= 0.4 then 999 else UITheme.R.card)
end

local function stroke(o: GuiObject, color: Color3?, t: number?)
	local plain = color == nil or color == BLK or color == YEL
	UITheme.stroke(o, if plain then UITheme.c.line else color, t or 2, if plain then 0.35 else 0.1)
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	return UITheme.label(parent, props)
end

-- a fat arrow pointing up, made of three rounded bars (rotate the holder to aim it)
local function arrowShape(parent: GuiObject, color: Color3)
	for _, b in { { 0.5, 0.62, 0.24, 0.6, 0 }, { 0.33, 0.33, 0.22, 0.5, 45 }, { 0.67, 0.33, 0.22, 0.5, -45 } } do
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(b[1], b[2]),
			Size = UDim2.fromScale(b[3], b[4]), Rotation = b[5], BackgroundColor3 = color, BorderSizePixel = 0 }, parent)
		round(f, 0.5)
		stroke(f, BLK, 2)
	end
end

-- world markers ----------------------------------------------------------------------------------------------------
local function clearMarkers()
	markers:ClearAllChildren()
	arrowAnchor = nil
end

local function part(props: { [string]: any }): Part
	local p = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
	for k, v in props do (p :: any)[k] = v end
	p.Parent = markers
	return p
end

local function ring(pos: Vector3, d: number, a: Color3, b: Color3?, segs: number)
	for i = 0, segs - 1 do
		local ang = (i + 0.5) / segs * 2 * math.pi
		part({ Size = Vector3.new(math.pi * d / segs + 0.15, 0.25, 0.9),
			CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * d / 2, 0.15, math.sin(ang) * d / 2)) * CFrame.Angles(0, -ang + math.pi / 2, 0),
			Color = if b and i % 2 == 1 then b else a })
	end
end

-- pick-up marker (style A, pending the owner's pick): yellow ring round the passenger, a bouncing arrow above them
local function pickupMarker(pos: Vector3)
	ring(pos, 9, YEL, nil, 24)
	local anchor = part({ Size = Vector3.one * 0.2, Transparency = 1, Position = pos + Vector3.new(0, 10, 0) })
	local bb = new("BillboardGui", { Size = UDim2.fromScale(4, 4.5), LightInfluence = 0, MaxDistance = 1500 }, anchor)
	local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = 180 }, bb)
	arrowShape(holder, YEL)
	arrowAnchor = anchor
end

-- drop-off marker (style D): taxi-check ring on the road, a soft disc and a tall beam to see from far
local function dropMarker(pos: Vector3)
	ring(pos, 22, YEL, BLK, 32)
	part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 21, 21), CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = YEL, Transparency = 0.8 })
	part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(90, 3, 3), CFrame = CFrame.new(pos + Vector3.new(0, 45, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = YEL, Transparency = 0.6 })
end

-- HUD --------------------------------------------------------------------------------------------------------------
local function bar(parent: Instance, y: number, text: string, color: Color3): Frame
	local back = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0.2),
		BackgroundColor3 = NAVY, BackgroundTransparency = 0.15 }, parent)
	round(back, 0.5)
	stroke(back, BLK, 2)
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, back)
	round(fill, 0.5)
	label(back, { Text = text, Size = UDim2.fromScale(0.96, 1), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 })
	return fill
end

local function holdButton(parent: Instance, text: string, pos: UDim2, size: number, color: Color3, onDown: () -> (), onUp: (() -> ())?)
	local b = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromScale(size, size),
		BackgroundColor3 = color, Text = "", AutoButtonColor = false }, parent)
	new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, b)
	round(b, 0.5)
	stroke(b, BLK, 3)
	label(b, { Text = text, Size = UDim2.fromScale(0.8, 0.4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
	local scale = new("UIScale", {}, b)
	b.InputBegan:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then
			TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.9 }):Play()
			sounds:Play("UIClick")
			onDown()
		end
	end)
	b.InputEnded:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then
			TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			if onUp then onUp() end
		end
	end)
	return b
end

local function buildHud()
	local gui = new("ScreenGui", { Name = "TaxiHUD", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling },
		player:WaitForChild("PlayerGui"))
	ui.gui = gui
	-- the one goal, top middle: arrow + words + distance
	local pill = new("TextButton", { Name = "GoalPill", Size = UDim2.fromOffset(260, 36), BackgroundColor3 = NAVY, BackgroundTransparency = 0.1,
		Text = "", AutoButtonColor = false, LayoutOrder = 1 }, UITheme.hudZone("TC"))
	pill.Activated:Connect(function() UITheme.openQuests:Fire() end)
	UITheme.addQuestBadge(pill)
	round(pill, 0.5)
	stroke(pill, YEL, 3)
	local arrow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.09, 0.5), Size = UDim2.fromScale(0.75, 0.75),
		BackgroundTransparency = 1 }, pill)
	new("UIAspectRatioConstraint", { AspectRatio = 1 }, arrow)
	arrowShape(arrow, YEL)
	ui.arrow = arrow
	ui.goalText = label(pill, { Text = "Hop in a taxi!", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.18, 0.4),
		Size = UDim2.fromScale(0.78, 0.5), TextXAlignment = Enum.TextXAlignment.Left })
	ui.distText = label(pill, { Text = "", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.18, 0.8),
		Size = UDim2.fromScale(0.5, 0.42), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = YEL })
	ui.pill = pill
	-- coins, top left, below Roblox's own menu buttons (they covered it at the very top)
	local coinBox, coinText = UITheme.coinBar(UITheme.hudZone("TL"))
	coinBox.LayoutOrder = 1
	coinBox.Size = UDim2.fromOffset(132, 34)
	ui.coinText = coinText
	ui.coinBox = coinBox
	ui.coinScale = new("UIScale", {}, coinBox)
	-- fare meter, under the coins while a passenger rides
	local fare = new("Frame", { Size = UDim2.fromOffset(120, 34), BackgroundColor3 = YEL, Visible = false }, nil) -- the fare shows on the goal pill's second line now
	round(fare, 0.5)
	stroke(fare, BLK, 3)
	ui.fareText = label(fare, { Text = "FARE 0", Size = UDim2.fromScale(0.9, 0.75), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		TextColor3 = BLK })
	;(ui.fareText :: TextLabel):FindFirstChildOfClass("UIStroke"):Destroy()
	ui.fare = fare
	-- minimap, top right: the city's roads, north up, you in the middle; the GPS route to the goal is yellow
	local radar = new("Frame", { Size = UDim2.fromOffset(84, 84), BackgroundTransparency = 1, LayoutOrder = 1 }, UITheme.hudZone("TR"))
	new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, radar)
	ui.map = GpsMap.new(radar)
	-- speed, fuel and turbo, bottom left
	local dash = new("Frame", { Size = UDim2.fromOffset(150, 72), BackgroundTransparency = 1, Visible = false }, UITheme.hudZone("BL"))
	-- the number and its unit share one bottom-aligned row: number 2x the unit size
	local speedRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.5) }, dash)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 6) }, speedRow)
	local speedText = new("TextLabel", { Text = "0", AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Font = UITheme.FONT, TextSize = 34,
		TextColor3 = UITheme.c.white, LayoutOrder = 1 }, speedRow)
	new("UIStroke", { Color = Color3.fromRGB(8, 12, 32), Thickness = 1.5, Transparency = 0.45 }, speedText)
	new("TextLabel", { Text = "km/h", AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Font = UITheme.FONT, TextSize = 20,
		TextColor3 = UITheme.c.soft, LayoutOrder = 2 }, speedRow)
	ui.speedText = speedText
	ui.fuelFill = bar(dash, 0.6, "FUEL", Color3.fromRGB(80, 200, 90))
	ui.turboFill = bar(dash, 0.85, "TURBO", Color3.fromRGB(255, 140, 30))
	ui.dash = dash
	-- big buttons, phones only
	local pad = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.new(0.25, -12, 0.5, -12),
		BackgroundTransparency = 1, Visible = false }, gui) -- reserved rect: right quarter, bottom half (spec BR)
	new("UIAspectRatioConstraint", { AspectRatio = 1 }, pad) -- square, so the buttons keep their shape on any screen shape
	holdButton(pad, "GAS", UDim2.fromScale(0.65, 0.83), 0.35, Color3.fromRGB(70, 190, 90), function() DriveInput.gas = true end, function() DriveInput.gas = false end)
	holdButton(pad, "BRAKE", UDim2.fromScale(0.2, 0.82), 0.32, RED, function() DriveInput.brake = true end, function() DriveInput.brake = false end)
	holdButton(pad, "DRIFT", UDim2.fromScale(0.2, 0.5), 0.31, TEAL, function() DriveInput.drift = true end, function() DriveInput.drift = false end)
	-- on a bike taxi the same button is the wheelie (a bike has no turbo, a car no wheelie)
	holdButton(pad, "TURBO", UDim2.fromScale(0.8, 0.49), 0.3, Color3.fromRGB(255, 140, 30), function() DriveInput.turbo = true; DriveInput.wheelie = true end,
		function() DriveInput.turbo = false; DriveInput.wheelie = false end)
	holdButton(pad, "HORN", UDim2.fromScale(0.5, 0.17), 0.3, YEL, function() Remotes.Get("Horn"):FireServer() end)
	holdButton(pad, "CAM", UDim2.fromScale(0.17, 0.17), 0.3, Color3.fromRGB(200, 200, 210), function()
		DriveInput.cam = if DriveInput.cam == "chase" then "inside" else "chase"
	end)
	holdButton(pad, "OUT", UDim2.fromScale(0.83, 0.17), 0.3, Color3.fromRGB(150, 155, 170), function()
		local f = DriveInput.getOut
		if f then f() end
	end)
	ui.pad = pad
	-- key hints for keyboards
	ui.keys = label(gui, { Text = "W S drive   SPACE drift   SHIFT turbo   H horn   V camera   F get out", AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.985), Size = UDim2.fromScale(0.6, 0.036), Visible = false })
	-- the big +fare pop and the tow curtain
	ui.pop = label(gui, { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.3, 0.14),
		TextColor3 = YEL, Visible = false, TextTransparency = 1 }) -- starts "done", so the coin counter follows spending before the first fare
	ui.popScale = new("UIScale", {}, ui.pop)
	local curtain = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 10 }, gui)
	ui.curtainText = label(curtain, { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.08),
		TextTransparency = 1, ZIndex = 11 })
	ui.curtain = curtain
end

-- events -----------------------------------------------------------------------------------------------------------
local function popText(text: string, color: Color3)
	local pop = ui.pop :: TextLabel
	pop.Text = text; pop.TextColor3 = color; pop.Visible = true; pop.TextTransparency = 0
	pop.Position = UDim2.fromScale(0.5, 0.4)
	local s = ui.popScale :: UIScale
	s.Scale = 0.4
	TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 }):Play()
	task.delay(0.9, function()
		TweenService:Create(pop, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(0.1, 0.06), TextTransparency = 1 }):Play()
		TweenService:Create(s, TweenInfo.new(0.5), { Scale = 0.5 }):Play()
	end)
end

local function countCoins(to: number)
	local from = shownCoins
	shownCoins = to
	local steps = 8
	for i = 1, steps do
		task.delay(1.0 + i * 0.06, function()
			(ui.coinText :: TextLabel).Text = tostring(math.floor(from + (to - from) * i / steps + 0.5))
			sounds:Combo("Coin", i)
			local sc = ui.coinScale :: UIScale
			sc.Scale = 1.15
			TweenService:Create(sc, TweenInfo.new(0.12), { Scale = 1 }):Play()
		end)
	end
end

local function curtain(show: boolean, text: string)
	local c = ui.curtain :: Frame
	local t = ui.curtainText :: TextLabel
	t.Text = text
	TweenService:Create(c, TweenInfo.new(0.4), { BackgroundTransparency = if show then 0 else 1 }):Play()
	TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = if show then 0 else 1 }):Play()
end

local function onMessage(msg: { [string]: any })
	if typeof(msg.fuel) == "Vector3" then fuelPos = msg.fuel end
	if msg.type == "Goal" then
		clearMarkers()
		boarding = false
		goal = { kind = msg.kind, pos = msg.pos, name = msg.name, fare = msg.fare }
		if msg.kind == "pickup" then
			pickupMarker(msg.pos);
			(ui.fare :: Frame).Visible = false
		else
			dropMarker(msg.pos);
			(ui.fareText :: TextLabel).Text = (if msg.rare then msg.rare .. " " else "FARE ") .. tostring(msg.fare);
			(ui.fare :: Frame).Visible = true
			sounds:Play("Pop")
		end
		local pill = ui.pill :: Frame
		local s = pill:FindFirstChildOfClass("UIScale") or new("UIScale", {}, pill)
		s.Scale = 1.12
		TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	elseif msg.type == "Boarding" then
		boarding = true
	elseif msg.type == "Paid" then
		clearMarkers()
		goal = nil;
		(ui.fare :: Frame).Visible = false
		popText((if msg.rare then msg.rare .. "! +" else "+") .. tostring(msg.fare), YEL)
		sounds:Play("Purchase")
		if msg.rare then sounds:Play("Fanfare") end -- a special passenger: a bigger party
		local hull = DriveInput.hull
		if hull then
			pcall(VFXKit.Burst, "Confetti", hull.Position + Vector3.yAxis * 6)
			if msg.rare then task.delay(0.35, function() pcall(VFXKit.Burst, "Confetti", hull.Position + Vector3.yAxis * 9) end) end
		end
		countCoins(msg.coins)
	elseif msg.type == "Tow" then
		curtain(true, "Out of fuel! Tow truck coming...")
	elseif msg.type == "Towed" then
		task.delay(0.4, function() curtain(false, "") end)
		popText("Fill up at the pumps!", Color3.new(1, 1, 1))
	end
end

-- every frame ------------------------------------------------------------------------------------------------------
local function update()
	local cam = Workspace.CurrentCamera
	local driving = DriveInput.driving
	local touch = UserInputService.TouchEnabled;
	(ui.dash :: Frame).Visible = driving;
	(ui.pad :: Frame).Visible = driving and touch;
	(ui.keys :: TextLabel).Visible = false -- key hints dropped (HUD spec): the coaching card names the keys
	-- coins stay right even if a message is missed
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("Coins")
	if c and c:IsA("IntValue") and math.abs(c.Value - shownCoins) > 0 and (ui.pop :: TextLabel).TextTransparency >= 1 then
		shownCoins = c.Value; (ui.coinText :: TextLabel).Text = tostring(c.Value)
	end
	if driving then
		(ui.speedText :: TextLabel).Text = tostring(math.floor(DriveInput.speed * 0.9 + 0.5)) -- 4 studs a metre: studs/s x 0.9 = km/h
		local fuel = math.clamp(DriveInput.fuel, 0, 1)
		local ff = ui.fuelFill :: Frame
		ff.Size = UDim2.fromScale(math.max(fuel, 0.001), 1)
		local low = fuel < TaxiConfig.LOW_FUEL
		if low and fuel > 0 and os.clock() - lastLowBeep > 6 then lastLowBeep = os.clock(); sounds:Play("LowFuel", { pitch = 0.75 }) end
		ff.BackgroundColor3 = if low and os.clock() % 0.6 < 0.3 then RED else Color3.fromRGB(80, 200, 90);
		(ui.turboFill :: Frame).Size = UDim2.fromScale(math.max(DriveInput.turboMeter, 0.001), 1)
	end
	-- which goal to point at: low fuel beats the passenger (one goal at a time)
	local hull = DriveInput.hull
	local filling = hull and hull.Parent and (hull.Parent :: Instance):GetAttribute("Filling") == true
	local target: Vector3? = nil
	local text = "Hop in a taxi!"
	if not driving then
		text = "Hop in a taxi!"
	elseif filling then
		text = "Filling up..."
	elseif DriveInput.fuel < TaxiConfig.LOW_FUEL and fuelPos then
		text = "Low fuel! Get fuel"; target = fuelPos
	elseif boarding then
		text = "Passenger getting in..."
	elseif goal then
		text = if goal.kind == "pickup" then "Pick up the passenger" else "Drive to " .. (goal.name or "the stop")
		target = goal.pos
	else
		text = "Nice! Next passenger soon..."
	end
	;(ui.goalText :: TextLabel).Text = text
	local arrow = ui.arrow :: Frame
	local from = if hull then hull.Position else cam.CFrame.Position
	-- the GPS: the arrow aims along the route's streets; the distance is still to the goal itself
	local aim = (ui.map :: any):update(from, if hull then hull.CFrame.LookVector else cam.CFrame.LookVector, target)
	if target then
		local look = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
		look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
		local right = Vector3.new(-look.Z, 0, look.X)
		local rel = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
		local to = aim or target
		local turn = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
		arrow.Visible = true
		arrow.Rotation = math.deg(math.atan2(turn:Dot(right), turn:Dot(look)));
		(ui.distText :: TextLabel).Text = tostring(math.floor(rel.Magnitude / TaxiConfig.STUDS_PER_METRE + 0.5)) .. " m"
			.. (if (ui.fare :: Frame).Visible then "  " .. (ui.fareText :: TextLabel).Text else "")
	else
		arrow.Visible = false;
		(ui.distText :: TextLabel).Text = ""
	end
	-- the pick-up arrow bobs
	if arrowAnchor and goal then
		arrowAnchor.Position = goal.pos + Vector3.new(0, 10 + math.sin(os.clock() * 4) * 0.8, 0)
	end
end

-- every taxi has a GET IN prompt; on this screen only your own taxi's shows
local function ownPromptOnly(d: Instance)
	if not d:IsA("ProximityPrompt") or d.Name ~= "GetIn" then return end
	local model = d:FindFirstAncestorOfClass("Model")
	if not model or model:GetAttribute("Owner") == player.UserId then return end
	d.Enabled = false
	d:GetPropertyChangedSignal("Enabled"):Connect(function() if d.Enabled then d.Enabled = false end end)
end

function TaxiController.Start()
	markers = new("Folder", { Name = "TaxiMarkers" }, Workspace)
	buildHud()
	task.spawn(function()
		local taxis = Workspace:WaitForChild("PlayerTaxis", 30)
		if not taxis then return end
		for _, d in taxis:GetDescendants() do ownPromptOnly(d) end
		taxis.DescendantAdded:Connect(ownPromptOnly)
	end)
	Remotes.Get("Taxi").OnClientEvent:Connect(onMessage)
	RunService.RenderStepped:Connect(update)
end

return TaxiController
