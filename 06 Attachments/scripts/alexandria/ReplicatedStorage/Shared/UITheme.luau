--!strict
-- UITheme (client): the game's ONE modern look. Dark navy near-opaque panels with a soft light stroke, taxi yellow as the
-- action colour, teal as the second, chunky white FredokaOne text, 12 px corners (16 on panels), icon tiles in one compact rail,
-- a coin bar at the top, and one pop animation for every menu. Menus build with button / panel / label / chip; the HUD rail
-- is UITheme.rail(...). Look only: no game logic lives here. Phone first: text is never below 12 px, rail tiles are 52x48.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local SoundKit = require(script.Parent.SoundKit)
local SoundIds = require(script.Parent.SoundIds)

local UITheme = {}
UITheme.sounds = SoundKit.new(SoundIds)

UITheme.c = {
	navy = Color3.fromRGB(14, 22, 52), navy2 = Color3.fromRGB(28, 42, 88), navy3 = Color3.fromRGB(48, 68, 128),
	line = Color3.fromRGB(96, 120, 196), soft = Color3.fromRGB(190, 202, 235),
	yellow = Color3.fromRGB(255, 205, 40), teal = Color3.fromRGB(0, 190, 200), green = Color3.fromRGB(70, 190, 90),
	red = Color3.fromRGB(235, 70, 70), orange = Color3.fromRGB(255, 140, 30), grey = Color3.fromRGB(120, 124, 138),
	pink = Color3.fromRGB(255, 90, 130), white = Color3.new(1, 1, 1), ink = Color3.fromRGB(20, 20, 28),
}
local c = UITheme.c
UITheme.R = { panel = 16, card = 12, button = 12 }
UITheme.FONT = Enum.Font.FredokaOne
UITheme.MIN_TEXT = 12

-- pixels of Roblox's own top bar (menu buttons): panels and the coin bar stay below it
function UITheme.topInset(): number
	return math.max(GuiService:GetGuiInset().Y, 58) + 4
end

function UITheme.new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do (o :: any)[k] = v end
	if parent then o.Parent = parent end
	return o
end
local new = UITheme.new

function UITheme.corner(o: GuiObject, r: number?)
	new("UICorner", { CornerRadius = UDim.new(0, r or UITheme.R.card) }, o)
end

function UITheme.stroke(o: GuiObject, color: Color3?, thickness: number?, transparency: number?)
	new("UIStroke", { Color = color or c.line, Thickness = thickness or 2, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

-- white chunky text that scales to its box but never below 12 px (maxSize caps it)
function UITheme.label(parent: Instance, props: { [string]: any }, maxSize: number?): TextLabel
	local l = new("TextLabel", { BackgroundTransparency = 1, Font = UITheme.FONT, TextScaled = true, TextWrapped = true, TextColor3 = c.white }, parent)
	for k, v in props do (l :: any)[k] = v end
	new("UITextSizeConstraint", { MinTextSize = UITheme.MIN_TEXT, MaxTextSize = maxSize or 40 }, l)
	new("UIStroke", { Name = "Soft", Color = Color3.fromRGB(8, 12, 32), Thickness = 1.5, Transparency = 0.45 }, l)
	return l
end

function UITheme.box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, props: { [string]: any }?): Frame
	local f = new("Frame", { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = color, BorderSizePixel = 0 }, parent)
	if props then for k, v in props do (f :: any)[k] = v end end
	return f
end

-- a light card on a panel: navy2, 12 px corners, soft stroke
function UITheme.card(parent: Instance, x: number, y: number, w: number, h: number): Frame
	local f = UITheme.box(parent, x, y, w, h, c.navy2)
	UITheme.corner(f, UITheme.R.card)
	UITheme.stroke(f, c.line, 1.5, 0.45)
	return f
end

-- dark text on light colours (yellow, orange), white on the rest
local function inkFor(color: Color3): Color3
	return if color.R * 0.299 + color.G * 0.587 + color.B * 0.114 > 0.6 then c.ink else c.white
end

local function shade(color: Color3): Color3
	return color:Lerp(Color3.new(0, 0, 0), 0.45)
end

-- squash on press, grow back with a little bounce, click sound on tap (touch has no hover)
local function pressable(b: TextButton, onClick: () -> ())
	local s = new("UIScale", { Name = "Press" }, b)
	b.InputBegan:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			TweenService:Create(s, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.92 }):Play()
		end
	end)
	b.InputEnded:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
	b.Activated:Connect(function()
		UITheme.sounds:Play("UIClick")
		onClick()
	end)
end

-- a button: coloured, glossy, text child "Text". Position and Size are set by the caller.
function UITheme.button(parent: Instance, text: string, color: Color3, onClick: () -> ()): TextButton
	local b = new("TextButton", { Size = UDim2.fromScale(0.2, 0.1), BackgroundColor3 = color, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, parent)
	UITheme.corner(b, UITheme.R.button)
	UITheme.stroke(b, shade(color), 2)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)) }, b)
	local t = UITheme.label(b, { Name = "Text", Text = text, Size = UDim2.fromScale(0.9, 0.84), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), TextColor3 = inkFor(color) })
	;(t:FindFirstChild("Soft") :: UIStroke).Enabled = inkFor(color) == c.white
	pressable(b, onClick)
	return b
end

function UITheme.setButton(b: TextButton, text: string, color: Color3?)
	local t = b:FindFirstChild("Text") :: TextLabel
	t.Text = text
	if color then
		b.BackgroundColor3 = color;
		(b:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = shade(color)
		t.TextColor3 = inkFor(color);
		(t:FindFirstChild("Soft") :: UIStroke).Enabled = inkFor(color) == c.white
	end
end

-- the one pop: in = 0.7 -> 1 (0.28 s, slight overshoot), out = 1 -> 0.85 (0.15 s). Cancels a running pop first.
local running: { [UIScale]: Tween } = {}
function UITheme.pop(s: UIScale, on: boolean)
	local old = running[s]
	if old then old:Cancel() end
	local tw: Tween
	if on then
		s.Scale = 0.7
		tw = TweenService:Create(s, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	else
		tw = TweenService:Create(s, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 })
	end
	running[s] = tw
	tw:Play()
end

export type Panel = { frame: Frame, scale: UIScale, close: TextButton }

-- a centred menu panel (title optional) with a close button, top right. aspect = width / height.
function UITheme.panel(gui: ScreenGui, title: string, w: number, h: number, aspect: number, onClose: (() -> ())?): Panel
	local dim = new("TextButton", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false }, gui)
	local f = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, UITheme.topInset() / 2), Size = UDim2.new(w, 0, h, -UITheme.topInset() * h),
		BackgroundColor3 = c.navy, BackgroundTransparency = 0.04, BorderSizePixel = 0, Visible = false }, gui)
	new("UIAspectRatioConstraint", { AspectRatio = aspect }, f)
	UITheme.corner(f, UITheme.R.panel)
	UITheme.stroke(f, c.line, 2, 0.2)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(235, 240, 255), Color3.new(1, 1, 1)) }, f)
	if title ~= "" then
		UITheme.label(f, { Name = "Title", Text = title, Position = UDim2.fromScale(0.04, 0.035), Size = UDim2.fromScale(0.6, 0.1),
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = c.white }, 36)
	end
	local scale = new("UIScale", {}, f)
	local p: Panel = { frame = f, scale = scale, close = nil :: any }
	f:GetPropertyChangedSignal("Visible"):Connect(function() dim.Visible = f.Visible end)
	dim.Activated:Connect(function()
		UITheme.show(p, false)
		if onClose then onClose() end
	end)
	p.close = UITheme.button(f, "X", c.red, function()
		UITheme.show(p, false)
		if onClose then onClose() end
	end)
	p.close.AnchorPoint = Vector2.new(1, 0)
	p.close.Position = UDim2.fromScale(0.975, 0.03)
	p.close.Size = UDim2.fromScale(0.14, 0.14)
	new("UIAspectRatioConstraint", { AspectRatio = 1 }, p.close)
	return p
end

function UITheme.show(p: Panel, on: boolean)
	if on then
		p.frame.Visible = true
		UITheme.pop(p.scale, true)
		UITheme.sounds:Play("UIOpen")
	elseif p.frame.Visible then
		UITheme.sounds:Play("UIClose")
		UITheme.pop(p.scale, false)
		task.delay(0.15, function() if p.scale.Scale < 1 then p.frame.Visible = false end end)
	end
end

-- a small rounded tag (HUD chips: rush time left, premium)
function UITheme.chip(parent: Instance, color: Color3): TextLabel
	local f = new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0 }, parent)
	UITheme.corner(f, 12)
	UITheme.stroke(f, shade(color), 2)
	return UITheme.label(f, { Name = "Text", Size = UDim2.fromScale(0.92, 0.7), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		TextColor3 = inkFor(color) }, 22)
end

-- the coin bar: a navy pill with a gold coin and the count. Returns the pill and the number label.
function UITheme.coinBar(parent: Instance): (Frame, TextLabel)
	local f = new("Frame", { Name = "CoinBar", BackgroundColor3 = c.navy, BackgroundTransparency = 0.08, BorderSizePixel = 0 }, parent)
	UITheme.corner(f, 999)
	UITheme.stroke(f, c.line, 2, 0.2)
	local coin = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.15, 0.5), Size = UDim2.fromScale(0.78, 0.78),
		BackgroundColor3 = c.yellow, BorderSizePixel = 0 }, f)
	new("UIAspectRatioConstraint", { AspectRatio = 1 }, coin)
	UITheme.corner(coin, 999)
	UITheme.stroke(coin, shade(c.yellow), 2)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(215, 215, 215)) }, coin)
	local n = UITheme.label(f, { Text = "0", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.32, 0.5), Size = UDim2.fromScale(0.62, 0.7),
		TextXAlignment = Enum.TextXAlignment.Left }, 28)
	return f, n
end

-- HUD zones (spec: 01 Projects/Alexandria Driving Game/Design/Alexandria HUD Layout.md). Every HUD piece is a list item in one of five zones, so pieces cannot
-- overlap and the middle of the screen stays empty. Sizes inside zones are pixels at scale 1; each zone has one UIScale
-- s = clamp(viewport height / 600, 1, 1.5). TL top-left, TC top-centre, TR top-right, BL bottom-left, BLR beside BL (radio chip).
-- the screen size comes from the HUD ScreenGui, not the camera (the camera ViewportSize can read 1x1 or stale at join and on camera swaps)
local zoneGui: ScreenGui? = nil
local function screen(): Vector2
	local g = zoneGui
	if g and g.AbsoluteSize.X > 100 and g.AbsoluteSize.Y > 100 then return g.AbsoluteSize end
	return Vector2.new(800, 600)
end

function UITheme.hudScale(): number
	return math.clamp(screen().Y / 600, 1, 1.5)
end

local zones: { [string]: Frame } = {}
local zoneScales: { [string]: UIScale } = {}
local onViewport: { () -> () } = {}

local function fitZones()
	local s = UITheme.hudScale()
	for _, sc in zoneScales do sc.Scale = s end
	local blr = zones.BLR
	if blr then blr.Position = UDim2.new(0, 12 + 158 * s, 1, -12) end
	for _, f in onViewport do f() end
end

local ZONE_SPEC: { [string]: { anchor: Vector2, pos: UDim2, align: Enum.HorizontalAlignment, gap: number, bottom: boolean } } = {
	TL = { anchor = Vector2.new(0, 0), pos = UDim2.new(0, 12, 0, 64), align = Enum.HorizontalAlignment.Left, gap = 8, bottom = false },
	TC = { anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, 12), align = Enum.HorizontalAlignment.Center, gap = 6, bottom = false },
	TR = { anchor = Vector2.new(1, 0), pos = UDim2.new(1, -12, 0, 12), align = Enum.HorizontalAlignment.Right, gap = 8, bottom = false },
	BL = { anchor = Vector2.new(0, 1), pos = UDim2.new(0, 12, 1, -12), align = Enum.HorizontalAlignment.Left, gap = 4, bottom = true },
	BLR = { anchor = Vector2.new(0, 1), pos = UDim2.new(0, 170, 1, -12), align = Enum.HorizontalAlignment.Left, gap = 4, bottom = true },
}

function UITheme.hudZone(name: string): Frame
	local z = zones[name]
	if z then return z end
	if not zoneGui then
		zoneGui = new("ScreenGui", { Name = "HudZones", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4,
			ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))
		zoneGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitZones)
	end
	local sp = ZONE_SPEC[name]
	local f = new("Frame", { Name = name, AnchorPoint = sp.anchor, Position = if name == "TL" then UDim2.new(0, 12, 0, UITheme.topInset() + 2) else sp.pos,
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), BackgroundTransparency = 1 }, zoneGui)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, sp.gap), HorizontalAlignment = sp.align,
		VerticalAlignment = if sp.bottom then Enum.VerticalAlignment.Bottom else Enum.VerticalAlignment.Top, SortOrder = Enum.SortOrder.LayoutOrder }, f)
	zoneScales[name] = new("UIScale", {}, f)
	zones[name] = f
	fitZones()
	return f
end

-- quests: a gold "!" badge on every place that opens the quest list (goal pill, MORE tile, QUESTS tile)
local badges: { TextLabel } = {}
local claimable = false
UITheme.openQuests = Instance.new("BindableEvent") -- fired by a tap on the goal pill or the QUESTS tile; QuestController toggles its popup

function UITheme.addQuestBadge(parent: GuiObject): TextLabel
	local b = new("TextLabel", { Name = "QuestBadge", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = c.yellow, Text = "!", Font = UITheme.FONT, TextSize = 14, TextColor3 = c.ink, Visible = claimable, ZIndex = 10 }, parent)
	UITheme.corner(b, 999)
	table.insert(badges, b)
	return b
end

function UITheme.setQuestClaimable(on: boolean)
	claimable = on
	for _, b in badges do b.Visible = on end
end

-- status chips (top-right stack under the minimap): at most 2 show at once, lowest priority number first
export type StatusChip = { frame: TextButton, label: TextLabel, icon: TextLabel, want: (boolean) -> () }
local chips: { { frame: GuiObject, prio: number, wanted: boolean } } = {}

local function refreshChips()
	table.sort(chips, function(a, b) return a.prio < b.prio end)
	local shown = 0
	for _, ch in chips do
		local on = ch.wanted and shown < 2
		if on then shown += 1 end
		ch.frame.Visible = on
	end
end

function UITheme.statusChip(priority: number, color: Color3, icon: string): StatusChip
	local f = new("TextButton", { Name = "Chip" .. priority, Size = UDim2.fromOffset(140, 26), BackgroundColor3 = c.navy, BackgroundTransparency = 0.08,
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = 10 + priority, Visible = false }, UITheme.hudZone("TR"))
	UITheme.corner(f, 12)
	UITheme.stroke(f, color, 2)
	local ic = new("TextLabel", { Name = "Icon", BackgroundTransparency = 1, Text = icon, TextScaled = true, Font = UITheme.FONT, TextColor3 = c.white,
		Position = UDim2.fromScale(0.02, 0.1), Size = UDim2.fromScale(0.18, 0.8) }, f)
	local l = UITheme.label(f, { Name = "Text", Text = "", Position = UDim2.fromScale(0.21, 0.1), Size = UDim2.fromScale(0.76, 0.8),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color }, 22)
	local entry = { frame = f :: GuiObject, prio = priority, wanted = false }
	table.insert(chips, entry)
	return { frame = f, label = l, icon = ic, want = function(on: boolean)
		if entry.wanted == on then return end
		entry.wanted = on
		refreshChips()
	end }
end

-- the HUD rail: ONE slim block of icon tiles (50x46 px, 12 px captions) in the TL zone under the coin bar. Wide screens: 3 columns
-- with TAXIS BIKES STORE GIFT MODES MAP + MORE. Narrow screens (width under 720): 2 columns, MAP moves into MORE. Everything else
-- lives behind MORE in a popup grid (its own top layer; an outside tap closes it). Every controller adds its button with
-- UITheme.rail(icon, caption, color, order, onClick) and gets the TextButton back.
local MAIN: { [string]: boolean } = { TAXIS = true, BIKES = true, STORE = true, GIFT = true, MODES = true, MAP = true }
local railFrame: Frame? = nil
local moreGrid: Frame? = nil
local tiles: { [string]: TextButton } = {}

local function isNarrow(): boolean
	return screen().X < 720
end

local function tile(parent: Instance, icon: string, caption: string, color: Color3, order: number, onClick: () -> ()): TextButton
	local b = new("TextButton", { Name = caption, LayoutOrder = order, BackgroundColor3 = color, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, parent)
	UITheme.corner(b, UITheme.R.button)
	UITheme.stroke(b, shade(color), 2)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)) }, b)
	new("TextLabel", { Name = "Icon", BackgroundTransparency = 1, Text = icon, TextScaled = true, Font = UITheme.FONT, TextColor3 = c.white,
		Position = UDim2.fromScale(0.5, 0.05), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromScale(0.9, 0.5) }, b)
	new("TextLabel", { Name = "Text", BackgroundTransparency = 1, Text = caption, TextSize = UITheme.MIN_TEXT, Font = UITheme.FONT, TextColor3 = inkFor(color),
		Position = UDim2.fromScale(0.5, 0.97), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromScale(1, 0.38) }, b)
	tiles[caption] = b
	pressable(b, function()
		if moreGrid and b.Parent == moreGrid then moreGrid.Visible = false end
		onClick()
	end)
	return b
end

local function anyVisible(f: Instance): boolean
	for _, ch in f:GetChildren() do
		if ch:IsA("GuiObject") and ch.Visible then return true end
	end
	return false
end

-- where a popup opens: right of the rail, level with its top (Position space: the gui inset is added back)
function UITheme.popupOrigin(): Vector2
	local f = railFrame
	if not f then return Vector2.new(12, 64) end
	return Vector2.new(f.AbsolutePosition.X + f.AbsoluteSize.X + 6, f.AbsolutePosition.Y + GuiService:GetGuiInset().Y)
end

local function railRoot(): Frame
	if railFrame then return railFrame end
	local function shell(name: string, visible: boolean, host: Instance): Frame
		local f = new("Frame", { Name = name, LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(),
			BackgroundColor3 = c.navy, BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = visible }, host)
		UITheme.corner(f, UITheme.R.panel)
		UITheme.stroke(f, c.line, 2, 0.25)
		new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }, f)
		new("UIGridLayout", { CellSize = UDim2.fromOffset(50, 46), CellPadding = UDim2.fromOffset(4, 4), FillDirection = Enum.FillDirection.Horizontal,
			FillDirectionMaxCells = 3, SortOrder = Enum.SortOrder.LayoutOrder }, f)
		return f
	end
	local f = shell("Rail", true, UITheme.hudZone("TL"))
	local gui = new("ScreenGui", { Name = "HudMore", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local backdrop = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false }, gui)
	local more = shell("More", false, gui)
	local s2 = new("UIScale", {}, more)
	more:GetPropertyChangedSignal("Visible"):Connect(function() backdrop.Visible = more.Visible end)
	backdrop.Activated:Connect(function() more.Visible = false end)
	railFrame, moreGrid = f, more
	local function fit()
		s2.Scale = UITheme.hudScale()
		local nar = isNarrow();
		(f:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout).FillDirectionMaxCells = if nar then 2 else 3
		local map = tiles.MAP
		if map then map.Parent = if nar then more else f end
	end
	table.insert(onViewport, fit)
	fit()
	local moreTile = tile(f, "\u{2026}", "MORE", c.navy3, 99, function()
		local o = UITheme.popupOrigin()
		more.Position = UDim2.fromOffset(o.X, o.Y)
		more.Visible = not more.Visible
	end)
	UITheme.addQuestBadge(moreTile)
	local function sync()
		moreTile.Visible = anyVisible(more)
		if not moreTile.Visible then more.Visible = false end
		f.Visible = anyVisible(f)
	end
	for _, host in { f, more } do
		host.ChildAdded:Connect(function(ch: Instance)
			if ch:IsA("GuiObject") then ch:GetPropertyChangedSignal("Visible"):Connect(sync) end
			sync()
		end)
	end
	sync()
	return f
end

function UITheme.rail(icon: string, caption: string, color: Color3, order: number, onClick: () -> ()): TextButton
	local f = railRoot()
	if MAIN[caption] and not (caption == "MAP" and isNarrow()) then return tile(f, icon, caption, color, order, onClick) end
	return tile(moreGrid :: Frame, icon, caption, color, order, onClick)
end

return UITheme
