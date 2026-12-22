--!strict
-- KnockoutClient (owner, 2026-11-09): a ram hit has to feel like a hit. The screen blurs, drains of colour, glows red at the edges and wobbles, more with
-- every hit. One hit from a knockout, the red edges keep pulsing with a heartbeat. Knocked out (KnockoutServer): a window counts down with REVIVE R$9
-- and Give up. Not reviving loses the run and goes back to the lobby.
-- The window is built from the Game Complete window's own pieces, so it matches the game's look.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Kit = require(Shared:WaitForChild("UI"):WaitForChild("Kit"))
local Fx = require(script.Parent.Fx)

local KnockoutClient = {}

local player = Players.LocalPlayer
local RED = Color3.fromRGB(255, 30, 30)
local blur: BlurEffect
local tint: ColorCorrectionEffect
local edges: ScreenGui
local edgeFrames: { Frame } = {}
local gui: ScreenGui
local window: any
local wobbleUntil, wobblePower = 0, 0
local beat: any = nil
local downUntil = 0

local function tween(o: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- ---- red edges: four strips that fade toward the middle of the screen
local function makeEdges()
	edges = Instance.new("ScreenGui")
	edges.Name = "HitEdges"
	edges.IgnoreGuiInset = true
	edges.ResetOnSpawn = false
	edges.DisplayOrder = 9
	for _, side in { { 0, 0, 1, 0.22, 90 }, { 0, 0.78, 1, 0.22, -90 }, { 0, 0, 0.16, 1, 0 }, { 0.84, 0, 0.16, 1, 180 } } do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = RED
		f.BackgroundTransparency = 1
		f.Position = UDim2.fromScale(side[1], side[2])
		f.Size = UDim2.fromScale(side[3], side[4])
		local g = Instance.new("UIGradient")
		g.Rotation = side[5]
		g.Transparency = NumberSequence.new(0, 1)
		g.Parent = f
		f.Parent = edges
		table.insert(edgeFrames, f)
	end
	edges.Parent = player:WaitForChild("PlayerGui")
end

local function edgeTo(alpha: number, t: number)
	for _, f in edgeFrames do tween(f, t, { BackgroundTransparency = 1 - alpha }) end
end

-- ---- one hit: the harder the closer to a knockout
local function hitFx(id: number)
	Remotes.Get("Rammed"):FireServer(id)
	local n = math.min(((player:GetAttribute("Hits") or 0) :: number) + 1, Config.Knockout.hits)
	local k = n / Config.Knockout.hits -- 1/3, 2/3, 1
	Fx.Sound("Hit")
	Fx.Sound("Dizzy", { volume = 0.35 + 0.3 * k })
	blur.Size = 10 + 14 * k
	tween(blur, 1.6 + 1.6 * k, { Size = 0 }, Enum.EasingStyle.Sine)
	tint.TintColor = Color3.fromRGB(255, math.floor(200 - 60 * k), math.floor(200 - 60 * k))
	tint.Saturation = -0.35 - 0.45 * k
	tint.Contrast = 0.15
	tween(tint, 2 + 1.5 * k, { TintColor = Color3.new(1, 1, 1), Saturation = 0, Contrast = 0 }, Enum.EasingStyle.Sine)
	for _, f in edgeFrames do f.BackgroundTransparency = 1 - (0.45 + 0.45 * k) end
	edgeTo(if n >= Config.Knockout.hits - 1 then 0.3 else 0, 1.4)
	wobbleUntil = os.clock() + 1.8 + 1.4 * k
	wobblePower = 0.05 + 0.07 * k
	if Fx.Shake then Fx.CameraShake:Fire(0.7 + 0.5 * k, 0.4) end
end

-- the camera sways like the head is spinning, after the normal camera has moved
local function wobble()
	local left = wobbleUntil - os.clock()
	if left <= 0 then return end
	local cam = workspace.CurrentCamera
	local k = math.min(left / 1.2, 1) * wobblePower
	local t = os.clock()
	cam.CFrame = cam.CFrame * CFrame.Angles(math.sin(t * 4.1) * k * 0.5, math.sin(t * 2.3) * k * 0.6, math.sin(t * 3.2) * k)
end

-- one hit from a knockout: the edges pulse with a heartbeat until the old hits wear off
local function danger()
	local n = (player:GetAttribute("Hits") or 0) :: number
	local close = n >= Config.Knockout.hits - 1 and n > 0
	if close and not beat then
		beat = Fx.Sound("Heartbeat")
		if beat then beat.Looped = true end
		local Notify = require(Shared.UI.Notify) :: any
		Notify.Show("One more hit and you're knocked out!", "warn")
	elseif not close and beat then
		beat:Stop()
		beat:Destroy()
		beat = nil
	end
	if not close then edgeTo(0, 0.8) end
end

-- ---- the knockout window
local function build()
	local canvas = Kit.Canvas("FarmSheared"):Clone()
	gui = Instance.new("ScreenGui")
	gui.Name = "Knockout"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	gui.Enabled = false
	local dim = Instance.new("Frame")
	dim.Name = "Dim"
	dim.BorderSizePixel = 0
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.45
	dim.Size = UDim2.fromScale(1, 1)
	dim.Parent = gui
	canvas.Parent = gui
	window = canvas:WaitForChild("Window")
	for _, c in window:GetChildren() do
		if string.find(c.Name, "Row") or c.Name == "BadgesPanel" then c:Destroy() end
	end
	window.Size = UDim2.fromScale(0.4, 0.5)
	window.TitleBar.Size = UDim2.fromScale(1, 0.17)
	window.TitleBar.Position = UDim2.fromScale(0.5, 0.085)
	window.Body.Size = UDim2.fromScale(1, 0.83)
	window.Body.Position = UDim2.fromScale(0, 0.17)
	-- the big countdown number, in the title's own font and outline
	for _, name in { "TitleLabel", "TitleLabelShadow" } do
		local l = window.TitleBar[name]:Clone()
		l.Name = if name == "TitleLabel" then "CountLabel" else "CountLabelShadow"
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Size = UDim2.fromScale(0.5, 0.26)
		l.Position = UDim2.fromScale(0.5, if name == "TitleLabel" then 0.22 else 0.232)
		l.TextXAlignment = Enum.TextXAlignment.Center
		l.Parent = window
	end
	-- a red title bar: this is the danger moment
	local tg = window.TitleBar.Background:FindFirstChildOfClass("UIGradient")
	if tg then tg.Color = ColorSequence.new(Color3.fromHex(Kit.Pal.red[1]), Color3.fromHex(Kit.Pal.red[2])) end
	window.CountLabel.ZIndex = window.CountLabelShadow.ZIndex + 1
	local revive = window.PlayAgainButton
	revive.Name = "ReviveButton"
	revive.AnchorPoint = Vector2.new(0.5, 0.5)
	revive.Size = UDim2.fromScale(0.62, 0.18)
	revive.Position = UDim2.fromScale(0.5, 0.66)
	local price = 0
	for _, p in Config.Products do
		if p.id == "Revive" then price = p.price end
	end
	Kit.Restyle(revive, "green", "REVIVE  R$" .. price)
	local quit = window.LeaveButton
	quit.Name = "GiveUpButton"
	quit.AnchorPoint = Vector2.new(0.5, 0.5)
	quit.Size = UDim2.fromScale(0.3, 0.12)
	quit.Position = UDim2.fromScale(0.5, 0.86)
	Kit.Restyle(quit, "gray", "Give up")
	Kit.Press(revive, function() Remotes.Get("PromptBuy"):FireServer("product", "Revive") end)
	Kit.Press(quit, function() Remotes.Get("Knockout"):FireServer("giveup") end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

local function show(title: string, buttons: boolean)
	Kit.Set(window.TitleBar.TitleLabel, title)
	window.ReviveButton.Visible = buttons
	window.GiveUpButton.Visible = buttons
	gui.Enabled = true
	Kit.Pop(window, 1.08)
end

local function onKnockout(stage: string, seconds: number?)
	if stage == "down" then
		Kit.Close()
		downUntil = os.clock() + (seconds or Config.Knockout.decide)
		Fx.Sound("Hit", { pitch = 0.7 })
		blur.Size = 12
		tint.TintColor = Color3.new(1, 1, 1)
		tint.Saturation = -0.85
		edgeTo(0.5, 0.3)
		show("KNOCKED OUT!", true)
		task.spawn(function()
			local last = -1
			while gui.Enabled and os.clock() < downUntil + 0.5 do
				local left = math.max(math.ceil(downUntil - os.clock()), 0)
				if left ~= last then
					last = left
					Kit.Set(window.CountLabel, left)
					Kit.Pop(window.CountLabel, 1.25)
					if left > 0 then Fx.Sound("Tick", { pitch = if left <= 3 then 1.25 else 1 }) end
				end
				task.wait(0.1)
			end
		end)
	elseif stage == "revived" then
		gui.Enabled = false
		tween(blur, 0.6, { Size = 0 })
		tween(tint, 0.6, { Saturation = 0 })
		edgeTo(0, 0.6)
		Fx.Sound("Chime", { pitch = 1.2 })
		local Notify = require(Shared.UI.Notify) :: any
		Notify.Show("Revived! Keep going!", "win")
	elseif stage == "lost" then
		Fx.Sound("Lose")
		downUntil = 0
		Kit.Set(window.CountLabel, "Back to lobby")
		show("RUN LOST", false)
	end
end

function KnockoutClient.Init()
	blur = Instance.new("BlurEffect")
	blur.Name = "HitBlur"
	blur.Size = 0
	blur.Parent = Lighting
	tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "HitTint"
	tint.Parent = Lighting
	makeEdges()
end

function KnockoutClient.Start()
	build()
	Fx.Hit:Connect(hitFx)
	player:GetAttributeChangedSignal("Hits"):Connect(danger)
	Remotes.Get("Knockout").OnClientEvent:Connect(onKnockout)
	RunService:BindToRenderStep("HitWobble", Enum.RenderPriority.Camera.Value + 1, wobble)
end

return KnockoutClient
