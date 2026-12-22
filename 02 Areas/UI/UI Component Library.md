---
type: note
tags: [ui, code, luau, library]
status: tested
---

# UI Component Library

Two Luau modules the AI uses to build and animate UI. Files are also in `06 Attachments/scripts/ui/` (`UIAnim.luau`, `UIBuild.luau`). Rules behind them: [[UI Scaling and Anchor Rules]], [[UI Animation Standards]], [[Figma to Studio Import]].

## What was tested (Studio, 2026-10-23, in throwaway GUIs and a scratch place; nothing from the owner's games was changed)
- **UIBuild:** builds a window from a pixel spec. Measured sizes matched the formulas exactly; the 16:9 Canvas stays centered on a wider viewport; strokes and corners scale as described in the scaling note; the render matches the Chunky style look.
- **Grids and screen shapes:** a `ScrollingFrame` with `UIGridLayout` (3 columns, 9 cards) was built on five screen shapes (16:9, 19.5:9 phone landscape, 4:3 tablet, 21:9 ultrawide, portrait). The layout was identical on all of them (Canvas letterboxed), cell sizes matched the formulas (3 rows of 59 px cells plus gaps gave a 187 px canvas, measured 188), and the scrollbar and clipping worked.
- **UIAnim in Play mode with real mouse input:** hover grew the button to 1.080, press shrank it to 0.920, release returned it to 1.080 while still hovering and fired `Activated`, and leaving the button returned it to 1.000.
- **UIAnim (edit mode):** `Open`, `Close`, `Fill`, `Count`, `Pop` ran and ended at the right values.
- **Not tested:** touch input (no touch emulation available), mouse-wheel scrolling of the grid, and real phone hardware. Check these when a real game uses them.

## Known limits
- **Portrait screens:** the 16:9 Canvas is letterboxed, so on a portrait phone the UI shrinks to the screen width (about 56% of the screen height wide). Games that support portrait need their own 9:16 frames and a second Canvas.
- **Edge-pinned HUD:** inside the Canvas, HUD items sit at the Canvas edge, not the physical screen edge, so on wide screens there is a gap. If a design needs true screen-edge pinning, put those items in a separate full-screen frame with their own `UIAspectRatioConstraint` and size them from the screen height.
- `ScrollBarThickness` is pixels only (set to 6); it is the one fixed-pixel value.

## How to use
```lua
local UIBuild = require(path.UIBuild)
local UIAnim  = require(path.UIAnim)
local sg, canvas = UIBuild.Root("Shop")
UIBuild.Build(specs, canvas)          -- specs from the Figma data, pixels in a 1920x1080 canvas
sg.Parent = game.StarterGui
local btn = canvas.Window.BuyButton
UIAnim.Button(btn, function() print("buy") end)
UIAnim.Open(canvas.Window, sg)        -- and UIAnim.Close(window, sg)
```
Spec fields are listed in the `Spec` type at the top of UIBuild. Gradient text objects are split into `Fill` + `Label` children automatically (UIGradient would tint text). `ScrollingFrame` specs take `grid = {cols, gapX, gapY, cellH}` or `list = {gap}`; grid children automatically get the cell size. Text is single line unless `wrap = true`.

## Gotchas found while testing
- `UIGradient` on a text button tints its text. Fixed in `UIBuild` with a child Fill frame.
- Fill and Label are children of the button, so the button's `UIScale` scales them together.
- `UIAnim` cancels the running tween on the same object before a new one, so quick hovering never stacks.
- Strokes: `Thickness = px / min(w, h)` of the same element.
- **Stuck press (found in Make a Burger, 2026-10-28):** `UIAnim.Button` only springs back on `MouseButton1Up`. When
  the release never reaches the button (it hid, its window closed, the mouse was let go elsewhere or was locked by a
  crosshair) it stayed at 0.92x, and a click without `MouseButton1Down` (tap, gamepad) had no animation. The fixed
  version in Make a Burger (`game/src/ReplicatedStorage/Shared/UIAnim.luau`) adds a `release()` used by Up and by
  `Activated`, a 0.6 s safety that springs back a press whose mouse button is no longer held, and a full press +
  release on an `Activated` that had no press. Same timings as below. Copy that version for new games.

## UIAnim.luau
```lua
--!strict
-- UIAnim: smooth button + window animations. Scale-only, AnchorPoint 0.5,0.5 elements.
-- Defaults match the vault note "UI Animation Standards". Tune in one place (CFG).
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIAnim = {}

local CFG = {
	HoverScale = 1.08, HoverIn = 0.12, HoverOut = 0.15,
	PressScale = 0.92, PressTime = 0.06,
	ReleaseOvershoot = 1.1, ReleaseTime = 0.18,
	OpenFrom = 0.7, OpenTime = 0.28,
	CloseTo = 0.8, CloseTime = 0.18,
	PopScale = 1.25, PopTime = 0.4,
}
UIAnim.Config = CFG

local running: {[Instance]: Tween} = {}

local function play(obj: Instance, info: TweenInfo, goal: {[string]: any}): Tween
	local old = running[obj]
	if old then old:Cancel() end
	local t = TweenService:Create(obj, info, goal)
	running[obj] = t
	t.Completed:Connect(function()
		if running[obj] == t then running[obj] = nil end
	end)
	t:Play()
	return t
end

local function getScale(gui: GuiObject): UIScale
	local s = gui:FindFirstChild("AnimScale")
	if s and s:IsA("UIScale") then return s end
	local n = Instance.new("UIScale")
	n.Name = "AnimScale"
	n.Scale = 1
	n.Parent = gui
	return n
end

local function isTouchOnly(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- Make a button animated. Returns a cleanup function.
function UIAnim.Button(btn: GuiButton, onClick: (() -> ())?): () -> ()
	if btn.AnchorPoint ~= Vector2.new(0.5, 0.5) then
		warn(("UIAnim: %s should use AnchorPoint 0.5, 0.5"):format(btn:GetFullName()))
	end
	local sc = getScale(btn)
	local conns: {RBXScriptConnection} = {}
	local hovering, pressing = false, false

	local function rest()
		local target = (hovering and not isTouchOnly()) and CFG.HoverScale or 1
		play(sc, TweenInfo.new(CFG.HoverOut, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = target})
	end
	table.insert(conns, btn.MouseEnter:Connect(function()
		if isTouchOnly() then return end
		hovering = true
		if not pressing then
			play(sc, TweenInfo.new(CFG.HoverIn, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = CFG.HoverScale})
		end
	end))
	table.insert(conns, btn.MouseLeave:Connect(function()
		hovering = false
		pressing = false
		rest()
	end))
	table.insert(conns, btn.MouseButton1Down:Connect(function()
		pressing = true
		play(sc, TweenInfo.new(CFG.PressTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = CFG.PressScale})
	end))
	table.insert(conns, btn.MouseButton1Up:Connect(function()
		if not pressing then return end
		pressing = false
		local t = play(sc, TweenInfo.new(CFG.ReleaseTime * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = CFG.ReleaseOvershoot})
		t.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then
				rest()
			end
		end)
	end))
	if onClick then
		table.insert(conns, btn.Activated:Connect(onClick))
	end
	return function()
		for _, c in conns do c:Disconnect() end
		running[sc] = nil
	end
end

-- Window open: scale up with overshoot and fade in (fade only if CanvasGroup).
function UIAnim.Open(window: GuiObject, gui: ScreenGui?)
	local sc = getScale(window)
	if gui then gui.Enabled = true end
	window.Visible = true
	sc.Scale = CFG.OpenFrom
	play(sc, TweenInfo.new(CFG.OpenTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
	if window:IsA("CanvasGroup") then
		window.GroupTransparency = 1
		play(window, TweenInfo.new(CFG.OpenTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {GroupTransparency = 0})
	end
end

-- Window close: scale down and fade out, then hide. Input is never blocked.
function UIAnim.Close(window: GuiObject, gui: ScreenGui?)
	local sc = getScale(window)
	local t = play(sc, TweenInfo.new(CFG.CloseTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = CFG.CloseTo})
	if window:IsA("CanvasGroup") then
		play(window, TweenInfo.new(CFG.CloseTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {GroupTransparency = 1})
	end
	t.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			window.Visible = false
			if gui then gui.Enabled = false end
			sc.Scale = 1
			if window:IsA("CanvasGroup") then window.GroupTransparency = 0 end
		end
	end)
end

-- Claim / reward pop with a small rotation wiggle.
function UIAnim.Pop(gui: GuiObject)
	local sc = getScale(gui)
	local t = play(sc, TweenInfo.new(CFG.PopTime * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = CFG.PopScale})
	gui.Rotation = -6
	TweenService:Create(gui, TweenInfo.new(CFG.PopTime, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {Rotation = 0}):Play()
	t.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			play(sc, TweenInfo.new(CFG.PopTime * 0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
		end
	end)
end

-- Progress bar fill (0..1) on a Fill frame sized by scale X.
function UIAnim.Fill(fill: GuiObject, fraction: number)
	fraction = math.clamp(fraction, 0, 1)
	play(fill, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(fraction, 0, fill.Size.Y.Scale, fill.Size.Y.Offset)})
end

-- Count-up for numbers with a small scale bump. format: function(number) -> string
function UIAnim.Count(label: TextLabel, from: number, to: number, format: ((number) -> string)?, duration: number?)
	local d = duration or 0.25
	local sc = getScale(label)
	local start = os.clock()
	local fmt = format or function(n) return tostring(math.floor(n + 0.5)) end
	play(sc, TweenInfo.new(d * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1.12})
	task.spawn(function()
		while true do
			local a = math.clamp((os.clock() - start) / d, 0, 1)
			local e = 1 - (1 - a) ^ 2
			label.Text = fmt(from + (to - from) * e)
			if a >= 1 then break end
			task.wait()
		end
		play(sc, TweenInfo.new(d * 0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
	end)
end

return UIAnim
```

## UIBuild.luau
```lua
--!strict
-- UIBuild: builds Studio UI from a pixel spec (1920x1080 reference) using Scale only.
-- Verified in Studio: UIStroke ScaledSize and UICorner scale are relative to the element's smaller side,
-- so stroke = px / min(w,h) and radius = px / min(w,h) of THAT element.
local UIBuild = {}
UIBuild.W = 1920
UIBuild.H = 1080

export type Spec = {
	name: string,
	class: string?,            -- Frame, TextLabel, TextButton, ImageLabel, ImageButton, ScrollingFrame, CanvasGroup
	x: number, y: number, w: number, h: number,   -- pixels in the parent's box
	center: boolean?,          -- true: AnchorPoint 0.5,0.5 (buttons and animated elements)
	fill: Color3?, fill2: Color3?,                -- fill2 makes a vertical gradient fill -> fill2
	alpha: number?,            -- background transparency
	stroke: {px: number, color: Color3}?,
	radius: number?,           -- px
	text: string?, textColor: Color3?, textStroke: number?, font: Enum.Font?, maxText: number?, wrap: boolean?,
	image: string?,
	aspect: number?,           -- add UIAspectRatioConstraint
	grid: {cols: number, gapX: number, gapY: number, cellH: number}?,  -- ScrollingFrame grid (px in the 1920x1080 box)
	list: {gap: number}?,      -- ScrollingFrame vertical list (children keep their own heights)
	children: {Spec}?,
}

-- ScreenGui with a 16:9 Canvas so the layout never stretches on odd screens.
function UIBuild.Root(name: string): (ScreenGui, Frame)
	local sg = Instance.new("ScreenGui")
	sg.Name = name
	sg.ResetOnSpawn = false
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.IgnoreGuiInset = true
	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.BackgroundTransparency = 1
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(1, 1)
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = UIBuild.W / UIBuild.H
	ar.AspectType = Enum.AspectType.FitWithinMaxSize
	ar.Parent = canvas
	canvas.Parent = sg
	return sg, canvas
end

local function styleText(obj: any, spec: Spec, short: number)
	obj.Text = spec.text
	obj.TextColor3 = spec.textColor or Color3.new(1, 1, 1)
	obj.TextScaled = true
	obj.TextWrapped = spec.wrap == true -- single line by default; TextScaled + wrap makes text huge and wrapped
	obj.Font = spec.font or Enum.Font.GothamBlack
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = 8
	tc.MaxTextSize = spec.maxText or 200
	tc.Parent = obj
	if spec.textStroke and spec.textStroke > 0 then
		local ts = Instance.new("UIStroke")
		ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		ts.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
		ts.Thickness = spec.textStroke / short
		ts.Color = Color3.new(0, 0, 0)
		ts.Parent = obj
	end
end

local function build(spec: Spec, parent: GuiObject, pw: number, ph: number): GuiObject
	local class = spec.class or "Frame"
	local obj = Instance.new(class) :: any
	obj.Name = spec.name
	obj.BorderSizePixel = 0
	obj.Size = UDim2.fromScale(spec.w / pw, spec.h / ph)
	if spec.center then
		obj.AnchorPoint = Vector2.new(0.5, 0.5)
		obj.Position = UDim2.fromScale((spec.x + spec.w / 2) / pw, (spec.y + spec.h / 2) / ph)
	else
		obj.Position = UDim2.fromScale(spec.x / pw, spec.y / ph)
	end
	local short = math.min(spec.w, spec.h)
	local isText = (class == "TextLabel" or class == "TextButton")
	-- UIGradient tints text too, so a gradient fill on a text object goes on a child Fill frame
	-- and the text moves to a child Label above it.
	local splitText = isText and spec.fill ~= nil and spec.fill2 ~= nil
	if spec.fill and not splitText then
		obj.BackgroundColor3 = spec.fill
		obj.BackgroundTransparency = spec.alpha or 0
		if spec.fill2 then
			local g = Instance.new("UIGradient")
			g.Rotation = 90
			g.Color = ColorSequence.new(spec.fill, spec.fill2)
			g.Parent = obj
		end
	else
		obj.BackgroundTransparency = 1
	end
	if splitText then
		local fillF = Instance.new("Frame")
		fillF.Name = "Fill"
		fillF.BorderSizePixel = 0
		fillF.Size = UDim2.fromScale(1, 1)
		fillF.BackgroundColor3 = spec.fill :: Color3
		fillF.BackgroundTransparency = spec.alpha or 0
		fillF.ZIndex = 1
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new(spec.fill :: Color3, spec.fill2 :: Color3)
		g.Parent = fillF
		if spec.radius and spec.radius > 0 then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(spec.radius / short, 0)
			c.Parent = fillF
		end
		fillF.Parent = obj
	end
	if spec.radius and spec.radius > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(spec.radius / short, 0)
		c.Parent = obj
	end
	if spec.stroke then
		local s = Instance.new("UIStroke")
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
		s.Thickness = spec.stroke.px / short
		s.Color = spec.stroke.color
		s.Parent = obj
	end
	if spec.text and isText then
		if splitText then
			obj.Text = ""
			local lbl = Instance.new("TextLabel")
			lbl.Name = "Label"
			lbl.BackgroundTransparency = 1
			lbl.BorderSizePixel = 0
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.ZIndex = 2
			styleText(lbl, spec, short)
			lbl.Parent = obj
		else
			styleText(obj, spec, short)
		end
	end
	if spec.image and (class == "ImageLabel" or class == "ImageButton") then
		obj.Image = spec.image
		obj.ScaleType = Enum.ScaleType.Fit
	end
	if class == "ScrollingFrame" then
		obj.ScrollBarThickness = 6 -- the only fixed-pixel value; ScrollBar has no scale option
		obj.ScrollingDirection = Enum.ScrollingDirection.Y
		obj.AutomaticCanvasSize = Enum.AutomaticSize.Y
		obj.CanvasSize = UDim2.new()
		obj.ClipsDescendants = true
		if spec.grid then
			local g = spec.grid
			local gl = Instance.new("UIGridLayout")
			gl.FillDirection = Enum.FillDirection.Horizontal
			gl.SortOrder = Enum.SortOrder.LayoutOrder
			gl.CellPadding = UDim2.fromScale(g.gapX / spec.w, g.gapY / spec.h)
			local cellW = (spec.w - g.gapX * (g.cols - 1)) / g.cols
			gl.CellSize = UDim2.fromScale(cellW / spec.w, g.cellH / spec.h)
			gl.Parent = obj
		elseif spec.list then
			local ll = Instance.new("UIListLayout")
			ll.SortOrder = Enum.SortOrder.LayoutOrder
			ll.Padding = UDim.new(spec.list.gap / spec.h, 0)
			ll.Parent = obj
		end
	end
	if spec.aspect then
		local a = Instance.new("UIAspectRatioConstraint")
		a.AspectRatio = spec.aspect
		a.Parent = obj
	end
	obj.Parent = parent
	if spec.children then
		for _, ch in spec.children do
			if spec.grid then
				-- grid children take the cell size so their stroke and corner math is correct
				local g = spec.grid
				local c2 = table.clone(ch)
				c2.w = (spec.w - g.gapX * (g.cols - 1)) / g.cols
				c2.h = g.cellH
				c2.x = 0
				c2.y = 0
				build(c2, obj, spec.w, spec.h)
			else
				build(ch, obj, spec.w, spec.h)
			end
		end
	end
	return obj
end

-- Build specs (pixel boxes in the 1920x1080 canvas) into the canvas.
function UIBuild.Build(specs: {Spec}, canvas: GuiObject): {GuiObject}
	local made = {}
	for _, s in specs do
		table.insert(made, build(s, canvas, UIBuild.W, UIBuild.H))
	end
	return made
end

return UIBuild
```

Related: [[UI Code Patterns]], [[UI Creation Workflow]]
