--!strict
-- LoadingScreen (ReplicatedFirst, both places): replaces Roblox's default loading screen. Sky to meadow colours, the sheep icon, the game's name,
-- a bar in the game's own style, and the Limitless Games logo on a soft band along the bottom. It fades away once the game has loaded.
-- ReplicatedFirst runs before the rest of the game arrives, so nothing here requires game modules: ids and colours are written out.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

local SHEEP_ICON = "rbxassetid://135497929596607" -- IconMap.SheepNormal
local STUDIO_LOGO = "rbxassetid://98876289692898" -- Limitless Games, white, 1024 x 458
local MIN_SECONDS = 2.5 -- long enough to read, short enough not to bore
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

ReplicatedFirst:RemoveDefaultLoadingScreen()

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.ScreenInsets = Enum.ScreenInsets.None

local back = Instance.new("Frame")
back.Name = "Background"
back.Size = UDim2.fromScale(1, 1)
back.BorderSizePixel = 0
back.BackgroundColor3 = Color3.new(1, 1, 1)
back.Parent = gui
local sky = Instance.new("UIGradient")
sky.Rotation = 90
sky.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 196, 255)),
	ColorSequenceKeypoint.new(0.62, Color3.fromRGB(170, 226, 255)),
	ColorSequenceKeypoint.new(0.63, Color3.fromRGB(126, 214, 92)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(84, 176, 62)),
})
sky.Parent = back

-- everything in the middle sits in one box that keeps its shape on any screen
local mid = Instance.new("Frame")
mid.Name = "Middle"
mid.AnchorPoint = Vector2.new(0.5, 0.5)
mid.Position = UDim2.fromScale(0.5, 0.44)
mid.Size = UDim2.fromScale(0.62, 0.6)
mid.BackgroundTransparency = 1
mid.Parent = back
local ratio = Instance.new("UIAspectRatioConstraint")
ratio.AspectRatio = 1.6
ratio.Parent = mid

local icon = Instance.new("ImageLabel")
icon.Name = "SheepIcon"
icon.AnchorPoint = Vector2.new(0.5, 0)
icon.Position = UDim2.fromScale(0.5, 0)
icon.Size = UDim2.fromScale(0.3, 0.42)
icon.BackgroundTransparency = 1
icon.ScaleType = Enum.ScaleType.Fit
icon.Image = SHEEP_ICON
icon.Parent = mid

local function label(name: string, text: string, y: number, h: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = UDim2.fromScale(0.5, y)
	l.Size = UDim2.fromScale(1, h)
	l.BackgroundTransparency = 1
	l.FontFace = FONT
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(0, 0, 0)
	s.Thickness = 3
	s.Parent = l
	l.Parent = mid
	return l
end

label("TitleLabel", "Shear the Sheep", 0.45, 0.17)
local status = label("StatusLabel", "Getting the sheep ready...", 0.65, 0.07)

-- the bar: the same dark track and orange fill as the run's field bar
local track = Instance.new("Frame")
track.Name = "Track"
track.AnchorPoint = Vector2.new(0.5, 0)
track.Position = UDim2.fromScale(0.5, 0.77)
track.Size = UDim2.fromScale(0.62, 0.09)
track.BackgroundColor3 = Color3.new(0, 0, 0)
track.BackgroundTransparency = 0.2
track.BorderSizePixel = 0
track.Parent = mid
local trackStroke = Instance.new("UIStroke")
trackStroke.Color = Color3.fromRGB(26, 26, 26)
trackStroke.Thickness = 3
trackStroke.Parent = track
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(0.02, 1)
fill.BackgroundColor3 = Color3.new(1, 1, 1)
fill.BorderSizePixel = 0
fill.Parent = track
local fillGrad = Instance.new("UIGradient")
fillGrad.Color = ColorSequence.new(Color3.fromRGB(255, 234, 0), Color3.fromRGB(255, 106, 0))
fillGrad.Parent = fill
local pct = Instance.new("TextLabel")
pct.Name = "ValueLabel"
pct.Size = UDim2.fromScale(1, 1)
pct.BackgroundTransparency = 1
pct.FontFace = FONT
pct.TextScaled = true
pct.TextColor3 = Color3.new(1, 1, 1)
pct.Text = "0%"
pct.ZIndex = 2
pct.Parent = track
local pctStroke = Instance.new("UIStroke")
pctStroke.Thickness = 2
pctStroke.Parent = pct
local pctPad = Instance.new("UIPadding")
pctPad.PaddingTop = UDim.new(0.12, 0)
pctPad.PaddingBottom = UDim.new(0.12, 0)
pctPad.Parent = pct

-- the studio logo, at its own shape, on a soft dark band along the bottom
local band = Instance.new("Frame")
band.Name = "LogoBand"
band.AnchorPoint = Vector2.new(0.5, 1)
band.Position = UDim2.fromScale(0.5, 1)
band.Size = UDim2.fromScale(1, 0.16)
band.BackgroundColor3 = Color3.new(0, 0, 0)
band.BorderSizePixel = 0
band.Parent = back
local bandFade = Instance.new("UIGradient")
bandFade.Rotation = 90
bandFade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 0.62), NumberSequenceKeypoint.new(1, 0.5) })
bandFade.Parent = band
local logo = Instance.new("ImageLabel")
logo.Name = "StudioLogo"
logo.AnchorPoint = Vector2.new(0.5, 0.5)
logo.Position = UDim2.fromScale(0.5, 0.6)
logo.Size = UDim2.fromScale(0.5, 0.62)
logo.BackgroundTransparency = 1
logo.ScaleType = Enum.ScaleType.Fit
logo.Image = STUDIO_LOGO
logo.Parent = band

gui.Parent = player:WaitForChild("PlayerGui")

-- the icon bobs gently while you wait
local bob = TweenService:Create(icon, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromScale(0.5, 0.03) })
bob:Play()

local shown = 0.02
local function setBar(k: number)
	shown = math.max(shown, math.clamp(k, 0.02, 1))
	TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(shown, 1) }):Play()
	pct.Text = math.floor(shown * 100 + 0.5) .. "%"
end

local start = os.clock()
ContentProvider:PreloadAsync({ icon, logo })
-- the bar follows what is still downloading, and never goes backwards
local peak = 1
while not game:IsLoaded() or os.clock() - start < MIN_SECONDS do
	local queue = ContentProvider.RequestQueueSize
	peak = math.max(peak, queue)
	local byQueue = 1 - queue / peak
	local byTime = math.min((os.clock() - start) / MIN_SECONDS, 1)
	setBar(math.min(if game:IsLoaded() then 0.95 else 0.8, 0.5 * byQueue + 0.5 * byTime))
	task.wait(0.1)
end
setBar(1)
status.Text = "Ready!"
task.wait(0.4)

-- fade everything out, then go
local fade = TweenInfo.new(0.5, Enum.EasingStyle.Quad)
for _, d in gui:GetDescendants() do
	if d:IsA("GuiObject") then
		TweenService:Create(d, fade, { BackgroundTransparency = 1 }):Play()
		if d:IsA("TextLabel") then TweenService:Create(d, fade, { TextTransparency = 1 }):Play() end
		if d:IsA("ImageLabel") then TweenService:Create(d, fade, { ImageTransparency = 1 }):Play() end
	elseif d:IsA("UIStroke") then
		TweenService:Create(d, fade, { Transparency = 1 }):Play()
	end
end
task.wait(0.55)
bob:Cancel()
gui:Destroy()
