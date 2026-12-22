--!strict
-- UIAnim (StarterPlayerScripts.UI): every UI motion of Medieval Last Stand in one place.
-- Follows the vault note "UI Animation Standards"; tune the numbers in UIAnim.Config only.
-- Scale moves use one UIScale per object. An object that already has a UIScale (big text from the import)
-- keeps its own value as "Base" and every animation multiplies it.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIAnim = {}

UIAnim.Config = {
	HoverScale = 1.05, HoverTime = 0.16,
	PressScale = 0.93, PressTime = 0.08,
	ReleaseOvershoot = 1.07, ReleaseTime = 0.28,
	OpenFrom = 0.88, OpenTime = 0.38, OpenRise = 0.025,
	CloseTo = 0.94, CloseTime = 0.16,
	ShadeTime = 0.25,
	StaggerStep = 0.035,
	-- window motion (owner's reference video, 2026-11-19): rise from below the screen while settling from a little
	-- bigger; close = a tiny lift, then drop away while shrinking. Content slides in from the left, one by one.
	RiseFrom = 0.6, RiseScale = 1.1, RiseTime = 0.42,
	DropTo = 0.65, DropScale = 0.9, LiftScale = 1.035, LiftTime = 0.07, DropTime = 0.22,
	SlideFrom = -0.05, SlideTime = 0.34,
}
local CFG = UIAnim.Config

local Q, OUT, IN = Enum.EasingStyle.Quint, Enum.EasingDirection.Out, Enum.EasingDirection.In

local running: { [Instance]: { [string]: Tween } } = {}

-- Tween with per-property cancel, so a new move never fights an old one.
function UIAnim.Tween(obj: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local slot = running[obj]
	if not slot then
		slot = {}
		running[obj] = slot
		obj.Destroying:Once(function() running[obj] = nil end)
	end
	for prop in goal do
		local old = slot[prop]
		if old then old:Cancel() end
	end
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Q, dir or OUT), goal)
	for prop in goal do slot[prop] = t end
	t:Play()
	return t
end

function UIAnim.ScaleOf(gui: GuiObject): (UIScale, number)
	local s = gui:FindFirstChildOfClass("UIScale")
	if not s then
		s = Instance.new("UIScale")
		s.Name = "AnimScale"
		s.Parent = gui
	end
	local scale = s :: UIScale
	local base = scale:GetAttribute("Base") :: number?
	if not base then
		base = scale.Scale
		scale:SetAttribute("Base", base)
	end
	return scale, base :: number
end

function UIAnim.ScaleTo(gui: GuiObject, factor: number, time: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local s, base = UIAnim.ScaleOf(gui)
	return UIAnim.Tween(s, time, { Scale = base * factor }, style, dir)
end

function UIAnim.SetScale(gui: GuiObject, factor: number)
	local s, base = UIAnim.ScaleOf(gui)
	UIAnim.Tween(s, 0, { Scale = base * factor })
	s.Scale = base * factor
end

local TOUCH_MIN = 54 -- smallest comfortable finger target, px

-- Touch screens only: an invisible pad around a small button so a finger hits it easily (owner 2026-11-21: close
-- buttons were hard to hit on a phone). At least TOUCH_MIN px across; nil on a mouse, or when it is big enough
-- anyway (the pad still exists, hidden, and grows if the button shrinks). Connect the pad like the button.
function UIAnim.TouchPad(btn: GuiButton): GuiButton?
	if not UserInputService.TouchEnabled then return nil end
	local existing = btn:FindFirstChild("TouchPad")
	if existing and existing:IsA("GuiButton") then return existing end
	local pad = Instance.new("TextButton")
	pad.Name = "TouchPad"
	pad.Text = ""
	pad.BackgroundTransparency = 1
	pad.AnchorPoint = Vector2.new(0.5, 0.5)
	pad.Position = UDim2.fromScale(0.5, 0.5)
	pad.ZIndex = btn.ZIndex + 5
	pad.Selectable = false
	local function size()
		local s = btn.AbsoluteSize
		local grow = math.max(0, TOUCH_MIN - math.min(s.X, s.Y))
		pad.Size = UDim2.new(1, grow, 1, grow)
		pad.Visible = grow > 0
	end
	size()
	btn:GetPropertyChangedSignal("AbsoluteSize"):Connect(size)
	pad.Parent = btn
	return pad
end

local function touchOnly(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- Hover grows, press squashes, release bounces. `target` is what moves (defaults to the button).
function UIAnim.Button(btn: GuiButton, onClick: (() -> ())?, target: GuiObject?): () -> ()
	-- a touch pad belongs to its button (it presses that button); code that wires "every button in a window" must
	-- not give it a job of its own (owner 2026-11-21: the shop's X on a phone said "passes coming soon")
	if btn.Name == "TouchPad" then return function() end end
	local moving = target or btn
	local conns: { RBXScriptConnection } = {}
	local hovering, pressing = false, false
	btn.AutoButtonColor = false
	local function rest()
		local goal = if hovering and not touchOnly() then CFG.HoverScale else 1
		UIAnim.ScaleTo(moving, goal, CFG.HoverTime)
	end
	table.insert(conns, btn.MouseEnter:Connect(function()
		if touchOnly() then return end
		hovering = true
		if not pressing then UIAnim.ScaleTo(moving, CFG.HoverScale, CFG.HoverTime) end
	end))
	table.insert(conns, btn.MouseLeave:Connect(function()
		hovering, pressing = false, false
		rest()
	end))
	table.insert(conns, btn.MouseButton1Down:Connect(function()
		pressing = true
		UIAnim.ScaleTo(moving, CFG.PressScale, CFG.PressTime, Enum.EasingStyle.Quad)
	end))
	table.insert(conns, btn.MouseButton1Up:Connect(function()
		if not pressing then return end
		pressing = false
		if touchOnly() then hovering = false end
		local t = UIAnim.ScaleTo(moving, CFG.ReleaseOvershoot, CFG.ReleaseTime * 0.35, Enum.EasingStyle.Quad)
		t.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				local goal = if hovering and not touchOnly() then CFG.HoverScale else 1
				UIAnim.ScaleTo(moving, goal, CFG.ReleaseTime, Enum.EasingStyle.Back)
			end
		end)
	end))
	if onClick then table.insert(conns, btn.Activated:Connect(onClick)) end
	-- on touch screens a small button (close buttons, slots...) gets an invisible pad around it that presses it too
	local pad = if onClick then UIAnim.TouchPad(btn) else nil
	if pad then
		table.insert(conns, pad.MouseButton1Down:Connect(function()
			pressing = true
			UIAnim.ScaleTo(moving, CFG.PressScale, CFG.PressTime, Enum.EasingStyle.Quad)
		end))
		table.insert(conns, pad.MouseButton1Up:Connect(function()
			pressing = false
			UIAnim.ScaleTo(moving, 1, CFG.ReleaseTime, Enum.EasingStyle.Back)
		end))
		if onClick then table.insert(conns, pad.Activated:Connect(onClick)) end
		table.insert(conns, ({ Disconnect = function() pad:Destroy() end } :: any))
	end
	return function()
		for _, c in conns do c:Disconnect() end
	end
end

-- "No": a quick side-to-side wiggle (locked item, not enough points).
function UIAnim.Shake(gui: GuiObject)
	task.spawn(function()
		for _, r in { -7, 6, -4, 2, 0 } do
			UIAnim.Tween(gui, 0.05, { Rotation = r }, Enum.EasingStyle.Sine)
			task.wait(0.05)
		end
	end)
end

-- Grow in from small with a soft overshoot.
function UIAnim.Pop(gui: GuiObject, delay: number?, from: number?)
	UIAnim.SetScale(gui, from or 0.6)
	local function go() UIAnim.ScaleTo(gui, 1, 0.42, Enum.EasingStyle.Back) end
	if delay and delay > 0 then task.delay(delay, go) else go() end
end

-- Quick "look at me" bump.
function UIAnim.Bump(gui: GuiObject, amount: number?)
	local t = UIAnim.ScaleTo(gui, amount or 1.15, 0.08, Enum.EasingStyle.Quad)
	t.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then UIAnim.ScaleTo(gui, 1, 0.35, Enum.EasingStyle.Back) end
	end)
end

-- Remember where a piece was placed in the design, so slides always come home to the same spot.
function UIAnim.Home(gui: GuiObject): UDim2
	local home = gui:GetAttribute("Home") :: UDim2?
	if not home then
		home = gui.Position
		gui:SetAttribute("Home", home)
	end
	return home :: UDim2
end

-- Slide in from an offset (in scale of the parent), e.g. UDim2.fromScale(0, -0.2) comes down from above.
function UIAnim.SlideIn(gui: GuiObject, from: UDim2, delay: number?, time: number?)
	local home = UIAnim.Home(gui)
	UIAnim.Tween(gui, 0, { Position = home + from })
	gui.Position = home + from
	gui.Visible = true
	local function go() UIAnim.Tween(gui, time or 0.5, { Position = home }) end
	if delay and delay > 0 then task.delay(delay, go) else go() end
end

function UIAnim.SlideOut(gui: GuiObject, to: UDim2, time: number?): Tween
	local home = UIAnim.Home(gui)
	return UIAnim.Tween(gui, time or 0.25, { Position = home + to }, Enum.EasingStyle.Quad, IN)
end

-- Window in: rises from below the screen and settles from a little bigger (fast start, very soft stop).
function UIAnim.WindowIn(window: GuiObject)
	local home = UIAnim.Home(window)
	local from = home + UDim2.fromScale(0, CFG.RiseFrom)
	UIAnim.Tween(window, 0, { Position = from })
	window.Position = from
	UIAnim.SetScale(window, CFG.RiseScale)
	UIAnim.Tween(window, CFG.RiseTime, { Position = home }, Enum.EasingStyle.Quint, OUT)
	UIAnim.ScaleTo(window, 1, CFG.RiseTime * 1.1, Enum.EasingStyle.Quint, OUT)
end

-- Window out: a tiny lift, then it drops away and shrinks. Returns the drop tween (nil while still lifting).
function UIAnim.WindowOut(window: GuiObject, done: (() -> ())?)
	local home = UIAnim.Home(window)
	local lift = UIAnim.ScaleTo(window, CFG.LiftScale, CFG.LiftTime, Enum.EasingStyle.Quad, OUT)
	lift.Completed:Once(function(state)
		if state ~= Enum.PlaybackState.Completed then return end
		UIAnim.ScaleTo(window, CFG.DropScale, CFG.DropTime, Enum.EasingStyle.Quad, IN)
		local t = UIAnim.Tween(window, CFG.DropTime, { Position = home + UDim2.fromScale(0, CFG.DropTo) }, Enum.EasingStyle.Back, IN)
		t.Completed:Once(function(s2)
			if s2 == Enum.PlaybackState.Completed and done then done() end
		end)
	end)
end

-- Content in: slides in from the left with a soft stop (pieces placed by a grid layout pop instead).
function UIAnim.SlideFromLeft(gui: GuiObject, delay: number)
	local parent = gui.Parent
	if parent and (parent:FindFirstChildOfClass("UIGridLayout") or parent:FindFirstChildOfClass("UIListLayout")) then
		UIAnim.Pop(gui, delay, 0.82)
		return
	end
	local home = UIAnim.Home(gui)
	local from = home + UDim2.fromScale(CFG.SlideFrom, 0)
	UIAnim.Tween(gui, 0, { Position = from })
	gui.Position = from
	UIAnim.SetScale(gui, if delay > 0 then 0.01 else 0.94) -- hidden until its turn
	local function go()
		UIAnim.SetScale(gui, 0.94)
		UIAnim.Tween(gui, CFG.SlideTime, { Position = home }, Enum.EasingStyle.Quint, OUT)
		UIAnim.ScaleTo(gui, 1, CFG.SlideTime, Enum.EasingStyle.Back, OUT)
	end
	if delay > 0 then task.delay(delay, go) else go() end
end

-- Bar fill (0..1) on a Fill frame sized by scale X.
function UIAnim.Fill(fill: GuiObject, fraction: number, time: number?)
	fraction = math.clamp(fraction, 0, 1)
	UIAnim.Tween(fill, time or 0.45, { Size = UDim2.new(fraction, 0, fill.Size.Y.Scale, fill.Size.Y.Offset) })
end

-- Count a number up (or down) with a little bump at the start.
local counting: { [TextLabel]: number } = {}
function UIAnim.Count(label: TextLabel, from: number, to: number, format: (number) -> string, time: number?)
	local d = time or 0.6
	local id = (counting[label] or 0) + 1
	counting[label] = id
	if from == to then
		label.Text = format(to)
		return
	end
	UIAnim.Bump(label, 1.12)
	local start = os.clock()
	task.spawn(function()
		while counting[label] == id do
			local a = math.clamp((os.clock() - start) / d, 0, 1)
			local e = 1 - (1 - a) ^ 3
			label.Text = format(from + (to - from) * e)
			if a >= 1 then break end
			RunService.Heartbeat:Wait()
		end
	end)
end

-- Endless spin (degrees per second). Returns stop().
function UIAnim.Spin(gui: GuiObject, speed: number): () -> ()
	local conn = RunService.Heartbeat:Connect(function(dt)
		gui.Rotation = (gui.Rotation + speed * dt) % 360
	end)
	return function() conn:Disconnect() end
end

-- Light up or dim an outline: `factor` times its designed thickness (2 = lit, 1 = normal), plus a colour.
-- The imported outlines are sized relative to their box (ScaledSize), so never set Thickness in pixels.
function UIAnim.StrokeTo(stroke: UIStroke, factor: number, color: Color3?, time: number?): Tween
	local base = stroke:GetAttribute("BaseThickness") :: number?
	if not base then
		base = stroke.Thickness
		stroke:SetAttribute("BaseThickness", base)
	end
	local goal: { [string]: any } = { Thickness = (base :: number) * factor }
	if color then goal.Color = color end
	return UIAnim.Tween(stroke, time or 0.2, goal)
end

-- Show a dark shade.
function UIAnim.Shade(shade: GuiObject, transparency: number, time: number?): Tween
	return UIAnim.Tween(shade, time or CFG.ShadeTime, { BackgroundTransparency = transparency }, Enum.EasingStyle.Quad)
end

-- Fade every text, picture and fill inside `root` (for small HUD plates; windows use scale instead),
-- and its soft shadow next to it.
function UIAnim.FadeTree(root: GuiObject, visible: boolean, time: number)
	local list = root:GetDescendants()
	table.insert(list, root) -- the plate itself too, or an empty dark box stays behind
	if root.Parent then
		for _, s in root.Parent:GetChildren() do
			if s:GetAttribute("ShadowFor") == root.Name then table.insert(list, s) end
		end
	end
	for _, d in list do
		if d:IsA("GuiObject") then
			local saved = d:GetAttribute("FadeBg") :: number?
			if saved == nil then
				saved = d.BackgroundTransparency
				d:SetAttribute("FadeBg", saved)
			end
			local goal: { [string]: any } = { BackgroundTransparency = if visible then saved else 1 }
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				goal.TextTransparency = if visible then 0 else 1
			elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
				local img = d:GetAttribute("FadeImg") :: number?
				if img == nil then
					img = d.ImageTransparency
					d:SetAttribute("FadeImg", img)
				end
				goal.ImageTransparency = if visible then img else 1
			end
			UIAnim.Tween(d, time, goal, Enum.EasingStyle.Quad)
		elseif d:IsA("UIStroke") then
			local saved = d:GetAttribute("FadeStroke") :: number?
			if saved == nil then
				saved = d.Transparency
				d:SetAttribute("FadeStroke", saved)
			end
			UIAnim.Tween(d, time, { Transparency = if visible then saved else 1 }, Enum.EasingStyle.Quad)
		end
	end
end

return UIAnim
