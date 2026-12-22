--!strict
-- TrickController (client): the drift combo meter, in the TEMPORARY HUD look. While you drift, a meter rises from the
-- bottom of the screen: DRIFT, the multiplier (x1, x2, x3) and the coins so far, counted with the same rules as the
-- server (Shared.DriftScore) so it reacts at once. Each multiplier step pops the meter, recolours it and plays a
-- rising coin sound. When the combo ends the server pays ("Trick" remote) and the paid amount pops and flies up to
-- the coin counter. Close passes past traffic (TrafficService) pop "CLOSE PASS +n" the same way.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local TaxiConfig = require(Shared:WaitForChild("TaxiConfig"))
local DriftScore = require(Shared:WaitForChild("DriftScore"))
local SoundKit = require(Shared:WaitForChild("SoundKit"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))
local DriveInput = require(script.Parent:WaitForChild("DriveInput"))

local TrickController = {}
local player = Players.LocalPlayer
local sounds = SoundKit.new(SoundIds)

local YEL = Color3.fromRGB(255, 205, 40)
local TEAL = Color3.fromRGB(0, 190, 200)
local ORANGE = Color3.fromRGB(255, 140, 30)
local BLK = Color3.fromRGB(20, 20, 24)
local NAVY = Color3.fromRGB(16, 24, 56)
local MULT_COLORS = { TEAL, ORANGE, Color3.fromRGB(255, 80, 120) }
local SHOW_AFTER = 0.3 -- seconds of drifting before the meter shows, so a tiny slide does not flash it

local state = DriftScore.new()
local ui: { [string]: any } = {}
local shown = false

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do (o :: any)[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local l = new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1) }, parent)
	for k, v in props do (l :: any)[k] = v end
	new("UIStroke", { Color = BLK, Thickness = 2 }, l)
	return l
end

local function pop(scale: UIScale, to: number)
	scale.Scale = to
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function build()
	local gui = new("ScreenGui", { Name = "TrickHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2 },
		player:WaitForChild("PlayerGui"))
	-- the meter: a navy pill, bottom middle, above the key hints
	local meter = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromScale(0.24, 0.1),
		BackgroundColor3 = NAVY, BackgroundTransparency = 0.1, Visible = false }, gui)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, meter)
	local outline = new("UIStroke", { Color = TEAL, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, meter)
	ui.meterScale = new("UIScale", {}, meter)
	label(meter, { Text = "DRIFT", Position = UDim2.fromScale(0.06, 0.12), Size = UDim2.fromScale(0.36, 0.45), TextXAlignment = Enum.TextXAlignment.Left })
	ui.mult = label(meter, { Text = "x1", Position = UDim2.fromScale(0.06, 0.55), Size = UDim2.fromScale(0.3, 0.38), TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = TEAL })
	ui.multScale = new("UIScale", {}, ui.mult)
	ui.points = label(meter, { Text = "+0", Position = UDim2.fromScale(0.42, 0.12), Size = UDim2.fromScale(0.52, 0.76), TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = YEL })
	-- the time bar to the next multiplier, along the bottom edge
	local barBack = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.96), Size = UDim2.fromScale(0.86, 0.08),
		BackgroundColor3 = BLK, BorderSizePixel = 0 }, meter)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, barBack)
	ui.bar = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = TEAL, BorderSizePixel = 0 }, barBack)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ui.bar)
	ui.meter = meter
	ui.outline = outline
	-- the payout pop that flies to the coins
	ui.paid = label(gui, { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.78), Size = UDim2.fromScale(0.34, 0.08),
		TextColor3 = YEL, Visible = false, TextTransparency = 1 })
	ui.paidScale = new("UIScale", {}, ui.paid)
end

local function hide()
	if not shown then return end
	shown = false
	local meter = ui.meter :: Frame
	TweenService:Create(ui.meterScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
	task.delay(0.2, function() if not shown then meter.Visible = false end end)
end

local function showMeter()
	if shown then return end
	shown = true
	local meter = ui.meter :: Frame
	meter.Visible = true
	ui.meterScale.Scale = 0.3
	TweenService:Create(ui.meterScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function setMult(m: number)
	local color = MULT_COLORS[math.clamp(m, 1, #MULT_COLORS)];
	(ui.mult :: TextLabel).Text = "x" .. tostring(m);
	(ui.mult :: TextLabel).TextColor3 = color;
	(ui.outline :: UIStroke).Color = color;
	(ui.bar :: Frame).BackgroundColor3 = color
end

local function onPaid(msg: { [string]: any })
	local p = ui.paid :: TextLabel
	if msg.type == "DriftPaid" then
		p.Text = "+" .. tostring(msg.coins)
		p.TextColor3 = YEL
		sounds:Play("Coin")
	elseif msg.type == "ClosePass" then
		-- passing close to traffic (TrafficService); passes in a row climb x2, x3
		local chain = if typeof(msg.chain) == "number" then msg.chain else 1
		p.Text = "CLOSE PASS +" .. tostring(msg.coins) .. (if chain > 1 then "  x" .. tostring(chain) else "")
		p.TextColor3 = MULT_COLORS[math.clamp(chain, 1, #MULT_COLORS)]
		sounds:Combo("Coin", chain * 3)
	else
		return
	end
	p.Visible = true
	p.TextTransparency = 0
	p.Position = UDim2.fromScale(0.5, 0.78)
	pop(ui.paidScale, 0.4)
	task.delay(0.55, function()
		-- fly up to the coin counter, top left
		TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(0.1, 0.06), TextTransparency = 1 }):Play()
		TweenService:Create(ui.paidScale, TweenInfo.new(0.45), { Scale = 0.5 }):Play()
	end)
end

local function update(dt: number)
	local hull = DriveInput.hull
	if not DriveInput.driving or not hull then
		if state.active then DriftScore.reset(state) end
		hide()
		return
	end
	local event = DriftScore.step(state, math.min(dt, 0.1), DriftScore.sliding(hull.AssemblyLinearVelocity, hull.CFrame.LookVector))
	if event == "bank" or event == "drop" then
		DriftScore.reset(state)
		hide()
		return
	end
	if not state.active then return end
	if state.time >= SHOW_AFTER then showMeter() end
	if not shown then return end
	setMult(state.mult);
	(ui.points :: TextLabel).Text = "+" .. tostring(math.floor(state.points + 0.5))
	local d = TaxiConfig.DRIFT
	local into = if state.mult >= d.MAX_MULT then 1 else (state.time % d.STEP) / d.STEP
	ui.bar.Size = UDim2.fromScale(into, 1)
	if event == "step" then
		pop(ui.multScale, 1.6)
		pop(ui.meterScale, 1.12)
		sounds:Combo("Coin", state.mult * 3)
	end
end

function TrickController.Start()
	build()
	Remotes.Get("Trick").OnClientEvent:Connect(onPaid)
	RunService:BindToRenderStep("TrickMeter", Enum.RenderPriority.Camera.Value + 2, update)
end

return TrickController
