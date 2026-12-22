-- sts_ui_local.luau: the UI importer without the local server (Studio's assistant can no longer read localhost, 2026-11-06).
-- Same drawing rules as sts_ui.luau, but icons come from ReplicatedStorage.Shared.IconMap and the frame spec is passed in as JSON text.
-- Lives in Studio as ServerStorage.UiImporter (Edit only, never shipped to players). Use: require(UiImporter).Frame(jsonText, name, enabled)
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")

local U = {}
local icons: { [string]: string } = require(RS.Shared.IconMap:Clone()) :: any

local function col(c) return Color3.new(c.r, c.g, c.b) end
local function icon(name) return icons[name] or "" end

local function gradient(parent, a, b)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(col(a), col(b))
	local ta, tb = 1 - (a.a or 1), 1 - (b.a or 1)
	if ta > 0 or tb > 0 then g.Transparency = NumberSequence.new(ta, tb) end
	g.Parent = parent
	return g
end

local function stroke(parent, n, w, h, text)
	if not n.s then return end
	local s = Instance.new("UIStroke")
	s.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	s.Thickness = n.sw / math.min(w, h)
	s.LineJoinMode = Enum.LineJoinMode.Miter
	if text then
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		s.LineJoinMode = Enum.LineJoinMode.Round
	else
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.BorderStrokePosition = n.sa == 1 and Enum.BorderStrokePosition.Outer or Enum.BorderStrokePosition.Inner
	end
	if n.s.t == "S" then
		s.Color = col(n.s.c)
		s.Transparency = 1 - (n.s.o or 1)
	else
		s.Color = Color3.new(1, 1, 1)
		gradient(s, n.s.a, n.s.b)
	end
	s.Parent = parent
end

local function place(g, n, pw, ph, centre)
	if centre then
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Position = UDim2.fromScale((n.x + n.w / 2) / pw, (n.y + n.h / 2) / ph)
	else
		g.Position = UDim2.fromScale(n.x / pw, n.y / ph)
	end
	g.Size = UDim2.fromScale(n.w / pw, n.h / ph)
end

local function lines(n)
	local k = n.fam == "Inter" and 0.6 or 0.66
	local total, cur = 1, 0
	for word in string.gmatch(n.txt, "%S+") do
		local w = (#word + 1) * k * n.sz
		if cur > 0 and cur + w > n.w then
			total += 1
			cur = 0
		end
		cur += w
	end
	return math.min(total, math.max(1, math.floor(n.h / (n.sz * 1.15))))
end

local function textNode(n, parent, pw, ph)
	local count = lines(n)
	local bh = count * n.sz * 1.22
	local y = n.va == "TOP" and n.y or n.y + (n.h - bh) / 2
	local box = { x = n.x, y = y, w = n.w, h = bh }
	local function label(name, order)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", n.fam == "Inter" and Enum.FontWeight.Heavy or Enum.FontWeight.ExtraBold)
		t.TextScaled = true
		t.Text = n.txt
		t.TextXAlignment = Enum.TextXAlignment[n.ha == "CENTER" and "Center" or n.ha == "RIGHT" and "Right" or "Left"]
		t.TextYAlignment = Enum.TextYAlignment.Center
		t.Visible = not n.hid
		t.ZIndex = order
		place(t, box, pw, ph)
		t.Parent = parent
		return t
	end
	local d = n.fx and n.fx[1]
	if d and n.sz >= 34 then
		local sh = label(n.n .. "Shadow", 1)
		sh.Position += UDim2.fromScale(0, d.y / ph)
		sh.TextColor3 = col(d.c)
		stroke(sh, { s = { t = "S", c = d.c, o = 1 }, sw = n.sw }, n.w, bh, true)
	end
	local t = label(n.n, 2)
	local f = n.f and n.f[1]
	if f and f.t == "S" then
		t.TextColor3 = col(f.c)
	elseif f then
		t.TextColor3 = Color3.new(1, 1, 1)
		gradient(t, f.a, f.b)
	end
	stroke(t, n, n.w, bh, true)
	return t
end

local function rectNode(n, parent, pw, ph)
	local img = n.f and n.f[1] and n.f[1].t == "I" and n.f[1]
	local g
	if img then
		g = Instance.new("ImageLabel")
		g.Image = icon(img.k)
		g.ScaleType = Enum.ScaleType.Fit
		g.BackgroundTransparency = 1
	else
		g = Instance.new("Frame")
		g.BackgroundTransparency = 1
		g.BorderSizePixel = 0
		local f = n.f and n.f[1]
		if f and f.t == "S" then
			g.BackgroundColor3 = col(f.c)
			g.BackgroundTransparency = 1 - (f.o or 1)
		elseif f and f.t == "G" then
			g.BackgroundColor3 = Color3.new(1, 1, 1)
			g.BackgroundTransparency = 0
			gradient(g, f.a, f.b)
		end
		if n.f and n.f[2] and n.f[2].t == "T" then
			local t = Instance.new("ImageLabel")
			t.Name = "Studs"
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.Image = icon("StudTile")
			t.ScaleType = Enum.ScaleType.Tile
			t.TileSize = UDim2.fromScale(12.6 / n.w, 12.6 / n.h)
			t.ImageTransparency = 0.7
			t.Parent = g
		end
	end
	g.Name = n.n
	g.Visible = not n.hid
	if n.op then
		if g:IsA("ImageLabel") then g.ImageTransparency = 1 - n.op else g.BackgroundTransparency = 1 - (1 - g.BackgroundTransparency) * n.op end
	end
	place(g, n, pw, ph)
	stroke(g, n, n.w, n.h)
	if n.r then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(n.r / math.min(n.w, n.h), 0)
		c.Parent = g
	end
	for _, e in n.fx or {} do
		if e.t == "I" then
			local i = Instance.new("Frame")
			i.Name = "InnerEdge"
			i.BackgroundTransparency = 1
			i.Size = UDim2.fromScale(1, 1)
			i.Parent = g
			stroke(i, { s = { t = "S", c = e.c, o = e.c.a }, sw = e.sp, sa = 0 }, n.w, n.h)
		elseif e.t == "D" and n.sa == 1 then
			local sh = Instance.new("Frame")
			sh.Name = "ShadowStrip"
			sh.BorderSizePixel = 0
			sh.BackgroundColor3 = col(e.c)
			sh.Position = UDim2.fromScale(-n.sw / n.w, 1 + n.sw / n.h)
			sh.Size = UDim2.fromScale(1 + 2 * n.sw / n.w, e.y / n.h)
			sh.Parent = g
		end
	end
	g.Parent = parent
	return g
end

local BIG_HIT = { CloseButton = true }

function U.Node(n, parent, pw, ph)
	if n.k == "T" then return textNode(n, parent, pw, ph) end
	if n.k == "R" then return rectNode(n, parent, pw, ph) end
	local isButton = string.sub(n.n, -6) == "Button"
	local g
	if isButton then
		g = Instance.new("TextButton")
		g.Text = ""
		g.AutoButtonColor = false
	else
		g = Instance.new("Frame")
	end
	g.Name = n.n
	g.BackgroundTransparency = 1
	g.BorderSizePixel = 0
	g.Visible = not n.hid
	g.ClipsDescendants = n.clip == true and n.w < 1900
	place(g, n, pw, ph, true)
	if isButton then
		local sc = Instance.new("UIScale")
		sc.Name = "Press"
		sc.Parent = g
	end
	for _, c in n.c or {} do U.Node(c, g, n.w, n.h) end
	if BIG_HIT[n.n] then
		local h = Instance.new("TextButton")
		h.Name = "HitArea"
		h.Text = ""
		h.BackgroundTransparency = 1
		h.AnchorPoint = Vector2.new(0.5, 0.5)
		h.Position = UDim2.fromScale(0.5, 0.5)
		h.Size = UDim2.fromScale(2.4, 2.2)
		h.ZIndex = 20
		h.Parent = g
	end
	g.Parent = parent
	return g
end

-- One ScreenGui per frame, in StarterGui. The 16:9 Canvas keeps every screen shape true.
function U.Frame(json: string, name: string, enabled: boolean)
	local f = HttpService:JSONDecode(json)
	local folder = game.StarterGui
	local old = folder:FindFirstChild(name)
	if old then old:Destroy() end
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Enabled = enabled
	gui:SetAttribute("UiBuild", true)
	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.BackgroundTransparency = 1
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(1, 1)
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1920 / 1080
	ar.AspectType = Enum.AspectType.FitWithinMaxSize
	ar.DominantAxis = Enum.DominantAxis.Width
	ar.Parent = canvas
	canvas.Parent = gui
	for _, c in f.c or {} do U.Node(c, canvas, 1920, 1080) end
	gui.Parent = folder
	return gui
end

return U
