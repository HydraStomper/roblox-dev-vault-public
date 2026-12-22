--!strict
-- FigmaUIBuilder: builds a ScreenGui from the JSON spec the Figma "Aura UI Builder" plugin exports
-- ("Export Studio spec"). Every size and position is Scale on the 1920x1080 frame, inside a 16:9 Canvas.
-- Buttons (layers named *Button) are ImageButtons with AnchorPoint 0.5, 0.5; *Window panels are centred too.
-- Figma effects Roblox lacks are rebuilt from plain instances:
--   drop shadow  -> the visible strip under the outer edge ("Shadow" child; "<Name>Shadow" sibling for
--                   clipping frames and round shapes, a full offset copy for text)
--   inner shadow -> "InnerShadow" frame with an inner UIStroke
--   tiled image  -> "Texture" ImageLabel with ScaleType Tile
local HttpService = game:GetService("HttpService")

local Builder = {}

local FRAME_W, FRAME_H = 1920, 1080
local LINE = 1.22 -- Roblox TextSize is the line height; Figma's font size is the em size
local FONT = "rbxasset://fonts/families/Montserrat.json" -- Inter is not built into Roblox, Montserrat stands in
-- other Figma families with a built-in Roblox match; Fredoka One has one weight only (Regular)
local FAMILIES: { [string]: string } = {
	Fredoka = "rbxasset://fonts/families/FredokaOne.json",
	["Fredoka One"] = "rbxasset://fonts/families/FredokaOne.json",
}

local WEIGHTS: { [string]: Enum.FontWeight } = {
	Black = Enum.FontWeight.Heavy,
	Heavy = Enum.FontWeight.Heavy,
	ExtraBold = Enum.FontWeight.ExtraBold,
	["Extra Bold"] = Enum.FontWeight.ExtraBold,
	Bold = Enum.FontWeight.Bold,
	SemiBold = Enum.FontWeight.SemiBold,
	["Semi Bold"] = Enum.FontWeight.SemiBold,
	Medium = Enum.FontWeight.Medium,
	Regular = Enum.FontWeight.Regular,
}
local SCALE_TYPES: { [string]: Enum.ScaleType } = {
	FIT = Enum.ScaleType.Fit,
	FILL = Enum.ScaleType.Crop,
	CROP = Enum.ScaleType.Crop,
	STRETCH = Enum.ScaleType.Stretch,
}

type Ctx = { assets: { [string]: string }, sizes: { [string]: { any } } }
local ctx: Ctx = { assets = {}, sizes = {} }

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local function counter(): () -> number
	local z = 0
	return function(): number
		z += 1
		return z
	end
end

local function place(obj: GuiObject, x: number, y: number, w: number, h: number, pw: number, ph: number, centered: boolean)
	obj.Size = UDim2.fromScale(w / pw, h / ph)
	if centered then
		obj.AnchorPoint = Vector2.new(0.5, 0.5)
		obj.Position = UDim2.fromScale((x + w / 2) / pw, (y + h / 2) / ph)
	else
		obj.Position = UDim2.fromScale(x / pw, y / ph)
	end
end

local function gradient(p: any, alpha: number): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = p.rot or 0
	local cs, ts = {}, {}
	local last = -1
	for i, s in p.stops do
		local t = math.clamp(s[1], 0, 1)
		if i == 1 then
			t = 0
		elseif i == #p.stops then
			t = 1
		elseif t <= last then
			t = math.min(last + 0.0001, 0.9999)
		end
		last = t
		table.insert(cs, ColorSequenceKeypoint.new(t, hex(s[2])))
		table.insert(ts, NumberSequenceKeypoint.new(t, 1 - s[3] * alpha))
	end
	g.Color = ColorSequence.new(cs)
	g.Transparency = NumberSequence.new(ts)
	return g
end

local function corner(obj: GuiObject, node: any, w: number, h: number)
	if node.cr and node.cr > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(math.min(node.cr / math.min(w, h), 0.5), 0)
		c.Parent = obj
	end
end

local function strokePosition(s: UIStroke, align: string?)
	pcall(function()
		(s :: any).BorderStrokePosition = if align == "INSIDE"
			then Enum.BorderStrokePosition.Inner
			elseif align == "CENTER" then Enum.BorderStrokePosition.Center
			else Enum.BorderStrokePosition.Outer
	end)
end

-- colorHex/alphaOverride paint the stroke in a shadow colour instead of the node's own paint
local function stroke(node: any, target: Instance, w: number, h: number, alpha: number, contextual: boolean, colorHex: string?, alphaOverride: number?)
	local p = node.strokes[1]
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = if contextual then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
	s.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	s.Thickness = node.sw / math.min(w, h)
	s.LineJoinMode = if (node.sj == "R" or contextual) then Enum.LineJoinMode.Round else Enum.LineJoinMode.Miter
	if not contextual then
		strokePosition(s, node.sa)
	end
	if colorHex then
		s.Color = hex(colorHex)
		s.Transparency = 1 - (alphaOverride or 1) * alpha
	elseif p.t == "SOLID" then
		s.Color = hex(p.c)
		s.Transparency = 1 - p.o * alpha
	else
		s.Color = Color3.new(1, 1, 1)
		s.Transparency = 0
		gradient(p, p.o * alpha).Parent = s
	end
	s.Parent = target
end

local function firstPaint(node: any): any
	for _, p in node.fills or {} do
		if p.t == "SOLID" or p.rot ~= nil then
			return p
		end
	end
	return nil
end

local function background(obj: GuiObject, node: any, alpha: number)
	obj.BackgroundTransparency = 1
	local p = firstPaint(node)
	if not p then
		return
	end
	if p.t == "SOLID" then
		obj.BackgroundColor3 = hex(p.c)
		obj.BackgroundTransparency = 1 - p.o * alpha
	else
		obj.BackgroundColor3 = Color3.new(1, 1, 1)
		obj.BackgroundTransparency = 0
		gradient(p, p.o * alpha).Parent = obj
	end
end

local function textures(obj: GuiObject, node: any, w: number, h: number, alpha: number, nextZ: () -> number)
	for _, p in node.fills or {} do
		if p.hash and p.mode == "TILE" then
			local img = Instance.new("ImageLabel")
			img.Name = "Texture"
			img.BackgroundTransparency = 1
			img.BorderSizePixel = 0
			img.Size = UDim2.fromScale(1, 1)
			img.Image = ctx.assets[p.hash] or ""
			img.ScaleType = Enum.ScaleType.Tile
			local sz = ctx.sizes[p.hash] or { 256, 256 }
			img.TileSize = UDim2.fromScale(sz[1] * p.sf / w, sz[2] * p.sf / h)
			img.ImageTransparency = 1 - p.o * alpha
			img.ZIndex = nextZ()
			corner(img, node, w, h)
			img.Parent = obj
		end
	end
end

local function innerShadow(name: string, fx: any, node: any, w: number, h: number, alpha: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	s.Thickness = fx.s / math.min(w, h)
	s.LineJoinMode = Enum.LineJoinMode.Miter
	s.Color = hex(fx.c)
	s.Transparency = 1 - fx.a * alpha
	strokePosition(s, "INSIDE")
	s.Parent = f
	corner(f, node, w, h)
	return f
end

local function outerStrokeWidth(node: any): number
	if not node.strokes then
		return 0
	end
	if node.sa == "OUTSIDE" then
		return node.sw
	elseif node.sa == "CENTER" then
		return node.sw / 2
	end
	return 0
end

-- text box: Figma's line box re-centred, height = lines * size * LINE so TextScaled gives the Figma glyph size
local function textBox(node: any): (number, number, number, number)
	local lines = node.lines or 1
	local bx, bw = node.x, node.w
	if node.ar == "WIDTH_AND_HEIGHT" then
		-- Montserrat runs wider than Inter, so auto-width text gets 30% room. Fredoka One runs ~5% wider than Figma's
		-- Fredoka, and any extra room pushed labels into the icon beside them (Pickaxe HUD), so it gets none and
		-- TextScaled shrinks it that little bit to keep the Figma layout
		local extra = bw * (if FAMILIES[node.ff or ""] then 0 else 0.3)
		if node.ah == "CENTER" then
			bx -= extra / 2
		elseif node.ah == "RIGHT" then
			bx -= extra
		end
		bw += extra
	end
	local blockH = lines * (node.lineH or node.fs * 1.21)
	local cy
	if node.av == "TOP" then
		cy = node.y + blockH / 2
	elseif node.av == "BOTTOM" then
		cy = node.y + node.h - blockH / 2
	else
		cy = node.y + node.h / 2
	end
	local bh = lines * node.fs * LINE
	return bx, cy - bh / 2, bw, bh
end

local function makeText(node: any, parent: Instance, pw: number, ph: number, alpha: number, nextZ: () -> number, shadow: any?)
	local bx, by, bw, bh = textBox(node)
	local t = Instance.new("TextLabel")
	t.Name = if shadow then node.n .. "Shadow" else node.n
	t.BackgroundTransparency = 1
	t.BorderSizePixel = 0
	local s = node.s
	if node.tc == "UPPER" then
		s = string.upper(s)
	elseif node.tc == "LOWER" then
		s = string.lower(s)
	end
	t.Text = s
	-- Figma styles like "Black Italic" carry the slant in the name: split it off the weight
	local styleName = node.fw or ""
	local italic = string.find(styleName, "Italic") ~= nil
	local weightName = string.gsub(styleName, "%s*Italic", "")
	if weightName == "" then
		weightName = "Regular"
	end
	local family = FAMILIES[node.ff or ""]
	local weight = if family then Enum.FontWeight.Regular else (WEIGHTS[weightName] or Enum.FontWeight.Bold)
	t.FontFace = Font.new(family or FONT, weight, if italic then Enum.FontStyle.Italic else Enum.FontStyle.Normal)
	-- TextWrapped = false switches TextScaled off; the box is lines * line-height tall, so one-line text stays on one line
	t.TextWrapped = true
	t.TextScaled = true
	t.TextXAlignment = if node.ah == "LEFT" then Enum.TextXAlignment.Left elseif node.ah == "RIGHT" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center
	t.TextYAlignment = Enum.TextYAlignment.Center
	local dx, dy = 0, 0
	if shadow then
		dx, dy = shadow.x, shadow.y
	end
	local rotated = node.rot ~= nil
	place(t, bx + dx, by + dy, bw, bh, pw, ph, rotated)
	if rotated then
		t.Rotation = -node.rot
	end
	if shadow then
		t.TextColor3 = hex(shadow.c)
		t.TextTransparency = 1 - shadow.a * alpha
	else
		local p = firstPaint(node)
		if not p then
			t.TextTransparency = 1
		elseif p.t == "SOLID" then
			t.TextColor3 = hex(p.c)
			t.TextTransparency = 1 - p.o * alpha
		else
			t.TextColor3 = Color3.new(1, 1, 1)
			gradient(p, p.o * alpha).Parent = t
		end
	end
	if node.strokes then
		stroke(node, t, bw, bh, alpha, true, if shadow then shadow.c else nil, if shadow then shadow.a else nil)
	end
	if node.hid then
		t.Visible = false
	end
	t.ZIndex = nextZ()
	t.Parent = parent
end

local build: (node: any, parent: Instance, pw: number, ph: number, alpha: number, nextZ: () -> number) -> ()

build = function(node: any, parent: Instance, pw: number, ph: number, alpha: number, nextZ: () -> number)
	local a = alpha * (node.op or 1)
	if node.t == "TEXT" then
		for _, fx in node.fx or {} do
			if fx.t == "D" then
				makeText(node, parent, pw, ph, a, nextZ, fx)
			end
		end
		makeText(node, parent, pw, ph, a, nextZ, nil)
		return
	end
	if node.n == "ScrollBar" and parent:IsA("ScrollingFrame") then
		return -- the ScrollingFrame's own bar replaces the drawn one
	end
	local w, h = node.w, node.h
	local kids = node.k or {}
	local imageFill = nil
	for _, p in node.fills or {} do
		if p.hash and p.mode ~= "TILE" then
			imageFill = p
		end
	end
	local isButton = string.sub(node.n, -6) == "Button"
	local canvasH = h
	if node.clip and #kids > 0 then
		for _, c in kids do
			canvasH = math.max(canvasH, c.y + c.h)
		end
	end
	local scroll = canvasH > h + 2
	local class = if scroll then "ScrollingFrame" elseif isButton then "ImageButton" elseif (imageFill and #kids == 0) then "ImageLabel" else "Frame"
	local obj = Instance.new(class) :: any
	obj.Name = node.n
	obj.BorderSizePixel = 0
	local centered = isButton or string.sub(node.n, -6) == "Window" or node.rot ~= nil
	place(obj, node.x, node.y, w, h, pw, ph, centered)
	if node.rot then
		obj.Rotation = -node.rot
	end
	if node.hid then
		obj.Visible = false
	end
	obj.ClipsDescendants = node.clip == 1
	if class == "ImageButton" then
		obj.AutoButtonColor = false
		obj.Image = ""
	end
	-- a button keeps its picture even when an icon or label sits inside it
	if imageFill and (#kids == 0 or class == "ImageButton") then
		obj.Image = ctx.assets[imageFill.hash] or ""
		obj.ScaleType = SCALE_TYPES[imageFill.mode] or Enum.ScaleType.Fit
		obj.ImageTransparency = 1 - imageFill.o * a
	end

	local drop, inner = nil, nil
	local edges = {} -- inner shadows with an offset and no spread: a hard light/dark edge strip
	for _, fx in node.fx or {} do
		if fx.t == "D" and not drop then
			drop = fx
		elseif fx.t == "I" and (fx.s or 0) == 0 and fx.y ~= 0 and (fx.r or 0) == 0 then
			table.insert(edges, fx)
		elseif fx.t == "I" and not inner then
			inner = fx
		end
	end
	local childZ = counter()
	local rounded = node.cr ~= nil and node.cr > 0
	local siblingShadow = drop ~= nil and (node.clip == 1 or rounded)

	if drop and siblingShadow then
		local sh = Instance.new("Frame")
		sh.Name = node.n .. "Shadow"
		sh.BorderSizePixel = 0
		if rounded then -- round shapes: full offset copy behind
			place(sh, node.x + drop.x, node.y + drop.y, w, h, pw, ph, centered)
			sh.BackgroundColor3 = hex(drop.c)
			sh.BackgroundTransparency = if firstPaint(node) then 1 - drop.a * a else 1
			corner(sh, node, w, h)
			if node.strokes then
				stroke(node, sh, w, h, a, false, drop.c, drop.a)
			end
		else -- clipping frames: only the strip under the outer edge
			local so = outerStrokeWidth(node)
			place(sh, node.x - so + drop.x, node.y + h + so, w + 2 * so, drop.y, pw, ph, false)
			sh.BackgroundColor3 = hex(drop.c)
			sh.BackgroundTransparency = 1 - drop.a * a
		end
		sh.ZIndex = nextZ()
		sh.Parent = parent
	end

	background(obj, node, a)
	-- a plain frame with a picture and children (window, plate with a label) keeps the picture as an "Art"
	-- image under its children (2026-11-03, gun Rebirth window)
	if imageFill and #kids > 0 and class == "Frame" then
		local art = Instance.new("ImageLabel")
		art.Name = "Art"
		art.BackgroundTransparency = 1
		art.BorderSizePixel = 0
		art.Size = UDim2.fromScale(1, 1)
		art.Image = ctx.assets[imageFill.hash] or ""
		art.ScaleType = SCALE_TYPES[imageFill.mode] or Enum.ScaleType.Fit
		art.ImageTransparency = 1 - imageFill.o * a
		art.ZIndex = childZ()
		art.Parent = obj
	end
	corner(obj, node, w, h)
	if node.strokes then
		stroke(node, obj, w, h, a, false)
	end
	textures(obj, node, w, h, a, childZ)
	if inner and not scroll then
		local f = innerShadow("InnerShadow", inner, node, w, h, a)
		f.Size = UDim2.fromScale(1, 1)
		f.ZIndex = childZ()
		f.Parent = obj
	end
	-- edge strips sit just inside an INSIDE stroke (y > 0: top edge, y < 0: bottom edge)
	local inset = if (node.strokes and node.sa == "INSIDE") then node.sw else 0
	for _, fx in edges do
		local e = Instance.new("Frame")
		e.Name = if fx.y > 0 then "EdgeTop" else "EdgeBottom"
		e.BorderSizePixel = 0
		local eh = math.abs(fx.y)
		local ey = if fx.y > 0 then inset else h - inset - eh
		place(e, inset, ey, w - 2 * inset, eh, w, h, false)
		e.BackgroundColor3 = hex(fx.c)
		e.BackgroundTransparency = 1 - fx.a * a
		e.ZIndex = childZ()
		e.Parent = obj
	end
	if drop and not siblingShadow and drop.y > 0 then
		-- the visible part of a hard drop shadow is the strip under the outer edge; it sits outside the
		-- node, so as a child it moves with the button and never covers it
		local so = outerStrokeWidth(node)
		local sh = Instance.new("Frame")
		sh.Name = "Shadow"
		sh.BorderSizePixel = 0
		place(sh, -so + drop.x, h + so, w + 2 * so, drop.y, w, h, false)
		sh.BackgroundColor3 = hex(drop.c)
		local base = if so > 0 then node.strokes[1].o else (if firstPaint(node) then firstPaint(node).o else 0)
		sh.BackgroundTransparency = 1 - drop.a * base * a
		sh.ZIndex = childZ()
		sh.Parent = obj
	end
	obj.ZIndex = nextZ()

	local ch = h
	if scroll then
		ch = canvasH
		-- measured in Studio: CanvasSize scale is relative to the ScrollingFrame's parent, not the frame itself
		obj.CanvasSize = UDim2.fromScale(w / pw, canvasH / ph)
		obj.AutomaticCanvasSize = Enum.AutomaticSize.None
		obj.ScrollingDirection = Enum.ScrollingDirection.Y
		obj.ScrollBarThickness = 8 -- pixels: the one fixed value, ScrollBar has no scale option
		obj.ScrollBarImageColor3 = Color3.new(1, 1, 1)
		obj.ScrollBarImageTransparency = 0.4
		obj.VerticalScrollBarInset = Enum.ScrollBarInset.None
	end
	for _, c in kids do
		build(c, obj, w, ch, a, childZ)
	end
	obj.Parent = parent

	if inner and scroll then
		-- a scrolling body would carry its inner shadow away; it sits on top as a fixed overlay instead
		local f = innerShadow(node.n .. "InnerShadow", inner, node, w, h, a)
		place(f, node.x, node.y, w, h, pw, ph, centered)
		f.ZIndex = nextZ()
		f.Parent = parent
	end
end

-- json: one screen's spec; assets: image hash -> rbxassetid; sizes: image hash -> {w, h}
function Builder.Build(json: string, assets: { [string]: string }, sizes: { [string]: { any } }, parent: Instance, enabled: boolean): ScreenGui
	local spec = HttpService:JSONDecode(json)
	ctx.assets = assets
	ctx.sizes = sizes
	local sg = Instance.new("ScreenGui")
	sg.Name = spec.n
	sg.ResetOnSpawn = false
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.IgnoreGuiInset = true
	sg.ScreenInsets = Enum.ScreenInsets.None
	sg.Enabled = enabled
	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.BackgroundTransparency = 1
	canvas.BorderSizePixel = 0
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(1, 1)
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = FRAME_W / FRAME_H
	ar.AspectType = Enum.AspectType.FitWithinMaxSize
	ar.Parent = canvas
	canvas.Parent = sg
	local z = counter()
	for _, c in spec.k or {} do
		build(c, canvas, FRAME_W, FRAME_H, 1, z)
	end
	sg.Parent = parent
	return sg
end

return Builder
