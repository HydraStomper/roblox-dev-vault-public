--!strict
-- Kit: the shared UI moves. Buttons squash on press, windows pop in with a soft overshoot, counters roll. One window at a time.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local IconMap = require(Shared:WaitForChild("IconMap"))
local Signal = require(Shared:WaitForChild("Signal"))

local Kit = {}
Kit.Click = Signal.new()
Kit.Opened = Signal.new()
Kit.Changed = Signal.new() -- a window opened or closed

local player = Players.LocalPlayer
local openName: string? = nil

Kit.Pal = {
	green = { "#FFFF00", "#15FF00", "#062000", "#0F4D00", "#D4FFAD" },
	red = { "#FF008C", "#FF0004", "#200000", "#590909", "#FFADAD" },
	orange = { "#FFEA00", "#FF6A00", "#201000", "#5C2A00", "#FFE3AD" },
	cyan = { "#00EEFF", "#0077FF", "#001620", "#00305C", "#ADE6FF" },
	purple = { "#9900FF", "#00BBFF", "#0C0620", "#2A0E66", "#D6CCFF" },
	magenta = { "#EA00FF", "#6A00FF", "#180620", "#3E0A66", "#EFC4FF" },
	gray = { "#A3A3A3", "#616161", "#101010", "#202020", "#DDDDDD" },
}

-- The touch layout: the player is using touch right now. Pre-ads audit: PreferredInput, not a guess from TouchEnabled and KeyboardEnabled
-- (a touch laptop, or a tablet with a keyboard, reports both).
function Kit.IsPhone(): boolean
	return game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
end

function Kit.Gui(name: string): ScreenGui
	return (player:WaitForChild("PlayerGui") :: PlayerGui):WaitForChild(name, 30) :: ScreenGui
end

function Kit.Canvas(name: string): Frame
	return Kit.Gui(name):WaitForChild("Canvas") :: Frame
end

function Kit.Set(label: any, text: any)
	label.Text = tostring(text)
	local s = label.Parent:FindFirstChild(label.Name .. "Shadow")
	if s then s.Text = tostring(text) end
end

function Kit.Show(label: any, on: boolean)
	label.Visible = on
	local s = label.Parent:FindFirstChild(label.Name .. "Shadow")
	if s then s.Visible = on end
end

function Kit.Num(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local out = string.reverse(s):gsub("(%d%d%d)", "%1,"):reverse()
	return (string.gsub(out, "^,", ""))
end

-- Tap areas (pre-ads audit, owner OK 2026-11-11): a button too small for a finger gets an invisible HitArea that makes it at least 44 px
-- on an 896x414 phone (44/414 of the canvas height). It never reaches into another button and takes only half the gap to one, so close
-- buttons meet in the middle. The look does not change. Hand-placed HitAreas (the X buttons) are left as they are.
local TAP = 44 / 414
local grown: { [ScreenGui]: { [GuiButton]: GuiButton } } = {}

local function regrow(gui: ScreenGui)
	local list = grown[gui]
	local canvas = gui:FindFirstChild("Canvas") :: GuiObject?
	if not list or not canvas or canvas.AbsoluteSize.Y <= 0 then return end
	local need = canvas.AbsoluteSize.Y * TAP
	local others: { GuiObject } = {}
	for _, o in gui:GetDescendants() do
		if (o:IsA("GuiButton") and o:GetAttribute("AutoHit") == nil) or o:IsA("TextBox") then table.insert(others, o :: GuiObject) end
	end
	for btn, hit in list do
		if not btn.Parent then
			list[btn] = nil
			continue
		end
		local p, s = btn.AbsolutePosition, btn.AbsoluteSize
		local press = btn:FindFirstChild("Press") :: UIScale?
		if s.X <= 0 or s.Y <= 0 or (press and math.abs(press.Scale - 1) > 0.001) then continue end -- measure it at rest, not mid-squash
		local gx, gy = math.max(0, (need - s.X) / 2), math.max(0, (need - s.Y) / 2)
		local l, r, t, b = gx, gx, gy, gy
		local x0, y0, x1, y1 = p.X, p.Y, p.X + s.X, p.Y + s.Y
		for _, o in others do
			local op, os = o.AbsolutePosition, o.AbsoluteSize
			local ox0, oy0, ox1, oy1 = op.X, op.Y, op.X + os.X, op.Y + os.Y
			-- skip empty ones and anything lying over this button (itself, another state of it, a backdrop)
			if os.X > 0 and os.Y > 0 and not (ox0 < x1 and ox1 > x0 and oy0 < y1 and oy1 > y0) then
				local row = oy0 < y1 + gy and oy1 > y0 - gy
				local col = ox0 < x1 + gx and ox1 > x0 - gx
				if row and ox1 <= x0 then l = math.min(l, (x0 - ox1) / 2) end
				if row and ox0 >= x1 then r = math.min(r, (ox0 - x1) / 2) end
				if col and oy1 <= y0 then t = math.min(t, (y0 - oy1) / 2) end
				if col and oy0 >= y1 then b = math.min(b, (oy0 - y1) / 2) end
			end
		end
		-- in parts of the button, so it stays right when the screen or the window's pop scale changes
		hit.Position = UDim2.fromScale(0.5 + (r - l) / (2 * s.X), 0.5 + (b - t) / (2 * s.Y))
		hit.Size = UDim2.fromScale(1 + (l + r) / s.X, 1 + (t + b) / s.Y)
	end
end

local function keepGrown(gui: ScreenGui, btn: GuiButton, hit: GuiButton)
	local list = grown[gui]
	if not list then
		list = {}
		grown[gui] = list
		local canvas = gui:FindFirstChild("Canvas") :: GuiObject
		canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() task.defer(regrow, gui) end)
	end
	list[btn] = hit
	task.defer(regrow, gui)
end

-- the HUD moves its buttons when the player switches between touch and mouse
game:GetService("UserInputService"):GetPropertyChangedSignal("PreferredInput"):Connect(function()
	for gui in grown do task.delay(0.2, regrow, gui) end
end)

-- The press squash (the button's "Press" UIScale) also squashes its HitArea. Near the area's edge the finger would then lift off outside it
-- and the tap would be lost (measured in Play), so the HitArea scales back by the same amount and keeps its size.
local function steady(btn: GuiButton, hit: GuiButton)
	local press = btn:FindFirstChild("Press") :: UIScale?
	if not press then return end
	local keep = hit:FindFirstChild("Keep") :: UIScale?
	if not keep then
		local made = Instance.new("UIScale")
		made.Name = "Keep"
		made.Parent = hit
		keep = made
	end
	local k = keep :: UIScale
	local p = press :: UIScale
	p:GetPropertyChangedSignal("Scale"):Connect(function()
		k.Scale = if p.Scale > 0 then 1 / p.Scale else 1
	end)
end

local function tapArea(btn: GuiButton): GuiButton?
	local gui = btn:FindFirstAncestorOfClass("ScreenGui")
	local canvas = if gui then gui:FindFirstChild("Canvas") :: GuiObject? else nil
	local hit = btn:FindFirstChild("HitArea") :: GuiButton?
	if hit then
		-- copied along with a button that already had one (the admin crown is a copy of Settings)
		if gui and canvas and hit:GetAttribute("AutoHit") then
			steady(btn, hit)
			keepGrown(gui, btn, hit)
		end
		return hit
	end
	if not gui or not canvas then return nil end
	local s, need = btn.AbsoluteSize, canvas.AbsoluteSize.Y * TAP
	if s.X > 0 and s.Y > 0 and s.X >= need and s.Y >= need then return nil end
	for _, d in btn:GetDescendants() do
		if d:IsA("GuiButton") then return nil end -- it would cover the button inside
	end
	local made = Instance.new("TextButton")
	made.Name = "HitArea"
	made.Text = ""
	made.BackgroundTransparency = 1
	made.AutoButtonColor = false
	made.Selectable = false
	made.ZIndex = 20
	made.AnchorPoint = Vector2.new(0.5, 0.5) -- so Keep scales it about its middle, like the squash
	made:SetAttribute("AutoHit", true)
	made.Parent = btn
	steady(btn, made)
	keepGrown(gui, btn, made)
	return made
end

function Kit.Press(btn: any, fn: () -> ())
	local scale = btn:FindFirstChild("Press") :: UIScale?
	local function to(v: number, t: number, style: Enum.EasingStyle)
		if scale then TweenService:Create(scale, TweenInfo.new(t, style, Enum.EasingDirection.Out), { Scale = v }):Play() end
	end
	local function hook(b: any)
		b.MouseButton1Down:Connect(function() to(0.92, 0.06, Enum.EasingStyle.Quad) end)
		b.MouseButton1Up:Connect(function() to(1, 0.18, Enum.EasingStyle.Back) end)
		b.MouseLeave:Connect(function() to(1, 0.15, Enum.EasingStyle.Quad) end)
		b.Activated:Connect(function()
			Kit.Click:Fire()
			fn()
		end)
	end
	hook(btn)
	local hit = tapArea(btn)
	if hit then hook(hit) end
end

local function colour(h: string): Color3
	return Color3.fromHex(h)
end

-- One button changes state: its gradient, outline, word and icon.
function Kit.Restyle(btn: any, pal: string, text: any, icon: string?)
	local p = Kit.Pal[pal]
	local bg = btn:FindFirstChild("Background")
	local g = bg and bg:FindFirstChildOfClass("UIGradient")
	if g then g.Color = ColorSequence.new(colour(p[1]), colour(p[2])) end
	local st = btn:FindFirstChild("Stroke")
	local ss = st and st:FindFirstChildOfClass("UIStroke")
	if ss then ss.Color = colour(p[3]) end
	local label = btn:FindFirstChild("Label")
	if label then
		Kit.Set(label, text)
		local tg = label:FindFirstChildOfClass("UIGradient")
		if tg then tg.Color = ColorSequence.new(Color3.new(1, 1, 1), colour(p[5])) end
		local ls = label:FindFirstChildOfClass("UIStroke")
		if ls then ls.Color = colour(p[4]) end
		local sh = btn:FindFirstChild("LabelShadow")
		if sh then
			sh.TextColor3 = colour(p[4])
			local s2 = sh:FindFirstChildOfClass("UIStroke")
			if s2 then s2.Color = colour(p[4]) end
		end
	end
	local ic = btn:FindFirstChild("Icon") :: ImageLabel?
	if icon then
		if not ic then
			local made = Instance.new("ImageLabel")
			made.Name = "Icon"
			made.BackgroundTransparency = 1
			made.ScaleType = Enum.ScaleType.Fit
			made.Size = UDim2.fromScale(0.26, 0.82)
			made.Position = UDim2.fromScale(0.1, 0.09)
			made.ZIndex = 2
			made.Parent = btn
			ic = made
		end
		(ic :: ImageLabel).Image = IconMap[icon] or "";
		(ic :: ImageLabel).Visible = true
		if label then
			for _, l in { label, btn:FindFirstChild("LabelShadow") } do
				if l then
					l.TextXAlignment = Enum.TextXAlignment.Left
					l.Position = UDim2.new(0.4, 0, l.Position.Y.Scale, 0)
					l.Size = UDim2.new(0.56, 0, l.Size.Y.Scale, 0)
				end
			end
		end
	else
		if ic then ic.Visible = false end
		if label then
			for _, l in { label, btn:FindFirstChild("LabelShadow") } do
				if l then
					l.TextXAlignment = Enum.TextXAlignment.Center
					l.Position = UDim2.new(0.02, 0, l.Position.Y.Scale, 0)
					l.Size = UDim2.new(0.96, 0, l.Size.Y.Scale, 0)
				end
			end
		end
	end
end

local function windowOf(gui: ScreenGui): Frame?
	return gui:FindFirstChild("Canvas") and (gui.Canvas:FindFirstChild("Window") :: any)
end

local function scaleOf(w: Instance): UIScale
	local s = w:FindFirstChild("Pop") :: UIScale?
	if not s then
		s = Instance.new("UIScale")
		s.Name = "Pop"
		s.Parent = w
	end
	return s :: UIScale
end

function Kit.Close(name: string?)
	local n = name or openName
	if not n then return end
	local gui = Kit.Gui(n)
	if openName == n then
		openName = nil
		Kit.Changed:Fire()
	end
	local w = windowOf(gui)
	if w then
		local tw = TweenService:Create(scaleOf(w), TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.8 })
		tw:Play()
		task.delay(0.14, function()
			if openName ~= n then gui.Enabled = false end
		end)
	else
		gui.Enabled = false
	end
end

-- On a short phone screen a tall window reaches up under Roblox's own buttons at the top left. It steps down into the room below it,
-- and only shrinks for whatever is still missing. Returns the scale the window should end at.
local function fit(w: Frame): number
	local base = w:GetAttribute("BasePos")
	if typeof(base) ~= "UDim2" then
		base = w.Position
		w:SetAttribute("BasePos", base)
	end
	w.Position = base :: UDim2
	local bar = GuiService.TopbarInset
	local y0 = w.AbsolutePosition.Y + GuiService:GetGuiInset().Y
	local h = w.AbsoluteSize.Y
	local canvas = w.Parent :: GuiObject
	if h <= 0 or w.AbsolutePosition.X >= bar.Min.X or y0 >= bar.Max.Y + 4 or canvas.AbsoluteSize.Y <= 0 then return 1 end
	local need = bar.Max.Y + 4 - y0
	local room = math.max(workspace.CurrentCamera.ViewportSize.Y - 4 - (y0 + h), 0)
	local down = math.min(need, room)
	w.Position = (base :: UDim2) + UDim2.fromScale(0, down / canvas.AbsoluteSize.Y)
	local rest = need - down
	return if rest > 0 then math.clamp(1 - 2 * rest / h, 0.8, 1) else 1
end

function Kit.Open(name: string, instant: boolean?)
	if openName and openName ~= name then
		Kit.Gui(openName).Enabled = false
	end
	openName = name
	local gui = Kit.Gui(name)
	gui.Enabled = true
	Kit.Opened:Fire(name)
	Kit.Changed:Fire()
	local w = windowOf(gui)
	if grown[gui] then task.delay(0.3, regrow, gui) end -- the window has popped in and found its place on the screen
	if w then
		local s = scaleOf(w)
		s.Scale = 1
		local full = fit(w)
		s.Scale = if instant then full else 0.7 * full
		if not instant then TweenService:Create(s, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = full }):Play() end
	end
end

function Kit.Toggle(name: string)
	if openName == name then Kit.Close(name) else Kit.Open(name) end
end

function Kit.IsOpen(name: string): boolean
	return openName == name
end

function Kit.AnyOpen(): boolean
	return openName ~= nil
end

-- The X closes its window. Call once per window.
function Kit.Closer(name: string)
	local gui = Kit.Gui(name)
	local btn = gui.Canvas:WaitForChild("Window"):WaitForChild("TitleBar"):FindFirstChild("CloseButton")
	if btn then Kit.Press(btn, function() Kit.Close(name) end) end
end

-- Counter that rolls to its new value. A sale rolls slower and ticks: onTick gets 0 to 1 as it goes.
local rolling: { [Instance]: any } = {}
local shown: { [Instance]: number } = {}
function Kit.Roll(label: any, target: number, seconds: number?, ticks: number?, onTick: ((number) -> ())?)
	local from = shown[label] or target
	local stamp = {}
	rolling[label] = stamp
	local len = seconds or 0.3
	local t0 = os.clock()
	task.spawn(function()
		local tick = 0
		while rolling[label] == stamp do
			local k = math.min((os.clock() - t0) / len, 1)
			local e = 1 - (1 - k) ^ 2
			local n = from + (target - from) * e
			shown[label] = n
			Kit.Set(label, Kit.Num(n))
			if ticks and onTick and k * ticks >= tick + 1 then
				tick += 1
				onTick(k)
			end
			if k >= 1 then break end
			task.wait()
		end
	end)
end
function Kit.Pop(g: GuiObject, big: number?)
	local s = g:FindFirstChild("Press") or g:FindFirstChild("Pop") :: any
	if not s then
		s = Instance.new("UIScale")
		s.Name = "Pop"
		s.Parent = g
	end
	s.Scale = big or 1.25
	TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

return Kit
