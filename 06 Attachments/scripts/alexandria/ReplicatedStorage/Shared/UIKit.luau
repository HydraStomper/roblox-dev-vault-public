--!strict
-- UIKit (client): the game's TEMPORARY UI look in one place (dark navy panels, yellow outlines and headings, chunky
-- white capitals, taxi-check stripes, round shapes), so every screen looks the same and every button feels the same:
-- it squashes and clicks when pressed. Sizes are Scale-based. The owner OK'd this look until the Figma designs.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundKit = require(script.Parent.SoundKit)
local SoundIds = require(script.Parent.SoundIds)

local UIKit = {}
UIKit.sounds = SoundKit.new(SoundIds)
UIKit.C = {
	YEL = Color3.fromRGB(255, 205, 40), TEAL = Color3.fromRGB(0, 190, 200), BLK = Color3.fromRGB(20, 20, 24),
	NAVY = Color3.fromRGB(16, 24, 56), NAVY2 = Color3.fromRGB(30, 42, 88), GREEN = Color3.fromRGB(70, 190, 90),
	GREY = Color3.fromRGB(120, 124, 138), ORANGE = Color3.fromRGB(255, 140, 30), RED = Color3.fromRGB(230, 60, 50),
	WHITE = Color3.new(1, 1, 1), PINK = Color3.fromRGB(255, 80, 120),
}
local C = UIKit.C

function UIKit.new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do (o :: any)[k] = v end
	if parent then o.Parent = parent end
	return o
end

function UIKit.round(o: GuiObject, r: number?)
	UIKit.new("UICorner", { CornerRadius = UDim.new(r or 0.3, 0) }, o)
end

function UIKit.stroke(o: GuiObject, color: Color3?, t: number?)
	UIKit.new("UIStroke", { Color = color or C.BLK, Thickness = t or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

function UIKit.label(parent: Instance, props: { [string]: any }): TextLabel
	local l = UIKit.new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = C.WHITE }, parent)
	for k, v in props do (l :: any)[k] = v end
	UIKit.new("UIStroke", { Color = C.BLK, Thickness = 2 }, l)
	return l
end

function UIKit.box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, props: { [string]: any }?): Frame
	local f = UIKit.new("Frame", { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = color }, parent)
	if props then for k, v in props do (f :: any)[k] = v end end
	return f
end

-- a big friendly button: squashes on press, clicks, then runs onClick
function UIKit.button(parent: Instance, text: string, x: number, y: number, w: number, h: number, color: Color3, onClick: () -> ()): TextButton
	local b = UIKit.new("TextButton", { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = color,
		Text = "", AutoButtonColor = false }, parent)
	UIKit.round(b, 0.35)
	UIKit.stroke(b, C.BLK, 3)
	UIKit.label(b, { Name = "Text", Text = text, Size = UDim2.fromScale(0.86, 0.62), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
	local scale = UIKit.new("UIScale", {}, b)
	b.MouseButton1Down:Connect(function() TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.92 }):Play() end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	b.MouseLeave:Connect(function() scale.Scale = 1 end)
	b.Activated:Connect(function()
		UIKit.sounds:Play("UIClick")
		onClick()
	end)
	return b
end

-- a big round button you hold (driving pedals): set(true) while held, set(false) when let go
function UIKit.holdButton(parent: Instance, text: string, x: number, y: number, size: number, color: Color3, set: (boolean) -> ()): TextButton
	local b = UIKit.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(size, size),
		BackgroundColor3 = color, Text = "", AutoButtonColor = false }, parent)
	UIKit.new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, b)
	UIKit.round(b, 0.5)
	UIKit.stroke(b, C.BLK, 3)
	UIKit.label(b, { Text = text, Size = UDim2.fromScale(0.82, 0.36), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
	local scale = UIKit.new("UIScale", {}, b)
	local function pressed(io: InputObject): boolean
		return io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1
	end
	b.InputBegan:Connect(function(io: InputObject)
		if not pressed(io) then return end
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.9 }):Play()
		UIKit.sounds:Play("UIClick")
		set(true)
	end)
	b.InputEnded:Connect(function(io: InputObject)
		if not pressed(io) then return end
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		set(false)
	end)
	return b
end

function UIKit.setButton(b: TextButton, text: string, color: Color3?)
	if color then b.BackgroundColor3 = color end;
	(b:FindFirstChild("Text") :: TextLabel).Text = text
end

-- dark text on a yellow button reads better
function UIKit.darkText(b: TextButton)
	local t = b:FindFirstChild("Text") :: TextLabel
	t.TextColor3 = C.BLK
	local s = t:FindFirstChildOfClass("UIStroke")
	if s then s:Destroy() end
end

function UIKit.gui(name: string, order: number?): ScreenGui
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = pg:FindFirstChild(name)
	if old then old:Destroy() end
	return UIKit.new("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order or 1,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
end

-- a taxi-check stripe across the top of a frame
function UIKit.stripe(parent: Instance, x: number, w: number, h: number?)
	local s = UIKit.box(parent, x, 0, w, h or 0.028, C.BLK, { BorderSizePixel = 0, ClipsDescendants = true })
	local n = 44
	for i = 0, n - 1 do
		UIKit.box(s, i / n, if i % 2 == 0 then 0 else 0.5, 1 / n, 0.5, C.YEL, { BorderSizePixel = 0 })
	end
	return s
end

-- a centred panel with stripe, title and close button. aspect = width / height of the panel
export type Panel = { frame: Frame, scale: UIScale, close: TextButton }
function UIKit.panel(gui: ScreenGui, title: string, w: number, h: number, aspect: number, onClose: (() -> ())?): Panel
	local f = UIKit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(w, h),
		BackgroundColor3 = C.NAVY, Visible = false }, gui)
	UIKit.new("UIAspectRatioConstraint", { AspectRatio = aspect }, f)
	UIKit.round(f, 0.06)
	UIKit.stroke(f, C.YEL, 4)
	UIKit.stripe(f, 0.06, 0.88)
	UIKit.label(f, { Name = "Title", Text = title, Position = UDim2.fromScale(0.05, 0.05), Size = UDim2.fromScale(0.7, 0.11),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.YEL })
	local scale = UIKit.new("UIScale", {}, f)
	local p: Panel = { frame = f, scale = scale, close = nil :: any }
	p.close = UIKit.button(f, "X", 0.86, 0.04, 0.1, 0.12, C.RED, function()
		UIKit.show(p, false)
		if onClose then onClose() end
	end)
	return p
end

function UIKit.show(p: Panel, on: boolean)
	if on then
		p.frame.Visible = true
		p.scale.Scale = 0.6
		TweenService:Create(p.scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		UIKit.sounds:Play("UIOpen")
	elseif p.frame.Visible then
		UIKit.sounds:Play("UIClose")
		TweenService:Create(p.scale, TweenInfo.new(0.15), { Scale = 0.6 }):Play()
		task.delay(0.15, function() p.frame.Visible = false end)
	end
end

function UIKit.pop(scale: UIScale, from: number)
	scale.Scale = from
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- confetti burst on a frame
function UIKit.confetti(parent: GuiObject)
	local colors = { C.YEL, C.TEAL, C.ORANGE, C.GREEN, C.PINK, C.WHITE }
	for i = 1, 28 do
		local f = UIKit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.014, 0.03),
			BackgroundColor3 = colors[(i % #colors) + 1], BorderSizePixel = 0, ZIndex = 20, Rotation = math.random(0, 360) }, parent)
		local a = math.random() * 2 * math.pi
		local r = 0.25 + math.random() * 0.3
		TweenService:Create(f, TweenInfo.new(0.9 + math.random() * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.fromScale(0.5 + math.cos(a) * r, 0.6 + math.sin(a) * r * 0.9), Rotation = f.Rotation + math.random(-360, 360),
				BackgroundTransparency = 1 }):Play()
		task.delay(1.5, function() f:Destroy() end)
	end
end

-- Look (UI overhaul 2026-11-19): every UIKit menu now builds with Shared.UITheme, so all screens share one look. These
-- definitions replace the temporary ones above (same signatures, so no controller changes).
local UITheme = require(script.Parent.UITheme)
local T = UITheme.c
C.YEL, C.TEAL, C.BLK, C.NAVY, C.NAVY2 = T.yellow, T.teal, T.ink, T.navy, T.navy2
C.GREEN, C.GREY, C.ORANGE, C.RED, C.PINK = T.green, T.grey, T.orange, T.red, T.pink

function UIKit.round(o: GuiObject, r: number?)
	UITheme.corner(o, if r and r >= 0.4 then 999 else UITheme.R.card)
end

function UIKit.stroke(o: GuiObject, color: Color3?, t: number?)
	local plain = color == nil or color == C.BLK or color == C.YEL
	UITheme.stroke(o, if plain then T.line else color, t or 2, if plain then 0.4 else 0.1)
end

function UIKit.label(parent: Instance, props: { [string]: any }): TextLabel
	return UITheme.label(parent, props)
end

-- the old taxi-check stripe is gone; callers still get a (hidden) frame back
function UIKit.stripe(parent: Instance, x: number, w: number, h: number?): Frame
	return UIKit.box(parent, x, 0, w, h or 0.028, C.BLK, { Visible = false })
end

function UIKit.button(parent: Instance, text: string, x: number, y: number, w: number, h: number, color: Color3, onClick: () -> ()): TextButton
	local b = UITheme.button(parent, text, color, onClick)
	b.Position = UDim2.fromScale(x, y)
	b.Size = UDim2.fromScale(w, h)
	return b
end

function UIKit.setButton(b: TextButton, text: string, color: Color3?)
	UITheme.setButton(b, text, color)
end

function UIKit.panel(gui: ScreenGui, title: string, w: number, h: number, aspect: number, onClose: (() -> ())?): Panel
	return UITheme.panel(gui, title, w, h, aspect, onClose)
end

function UIKit.show(p: Panel, on: boolean)
	UITheme.show(p, on)
end

function UIKit.pop(scale: UIScale, _from: number)
	UITheme.pop(scale, true)
end

return UIKit
