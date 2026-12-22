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
