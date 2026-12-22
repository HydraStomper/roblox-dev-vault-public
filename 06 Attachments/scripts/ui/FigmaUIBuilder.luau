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
-- built-in families that have several weights (the weight is kept); 2026-11-18, Medieval Last Stand:
-- Cinzel headings have no Roblox match, the HTML spec maps them to Merriweather Black (closest bold serif caps)
local WEIGHTED_FAMILIES: { [string]: string } = {
	Merriweather = "rbxasset://fonts/families/Merriweather.json",
	Montserrat = FONT,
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

-- corner radii [tl, tr, br, bl]: the node's own (cr or per-corner crs), raised where a rounded clipping
-- ancestor would cut the corner (ccr), because Roblox clips children to a square box
local function radii(node: any, useOwn: boolean): { number }
	local r = { 0, 0, 0, 0 }
	if useOwn then
		if node.crs then
			r = { node.crs[1], node.crs[2], node.crs[3], node.crs[4] }
		elseif node.cr and node.cr > 0 then
			r = { node.cr, node.cr, node.cr, node.cr }
		end
	end
	if node.ccr then
		for i = 1, 4 do
			r[i] = math.max(r[i], node.ccr[i])
		end
	end
	return r
end

local function hasRadius(node: any): boolean
	local r = radii(node, true)
	return r[1] > 0 or r[2] > 0 or r[3] > 0 or r[4] > 0
end

local function applyRadii(obj: GuiObject, r: { number }, w: number, h: number)
	if r[1] <= 0 and r[2] <= 0 and r[3] <= 0 and r[4] <= 0 then
		return
	end
	local m = math.min(w, h)
	local function u(v: number): UDim
		return UDim.new(math.min(v / m, 0.5), 0)
	end
	local c = Instance.new("UICorner")
	if r[1] == r[2] and r[2] == r[3] and r[3] == r[4] then
		c.CornerRadius = u(r[1])
	else
		c.TopLeftRadius = u(r[1])
		c.TopRightRadius = u(r[2])
		c.BottomRightRadius = u(r[3])
		c.BottomLeftRadius = u(r[4])
	end
	c.Parent = obj
end

local function corner(obj: GuiObject, node: any, w: number, h: number)
	applyRadii(obj, radii(node, true), w, h)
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
	-- Miter joins draw the inside edge of a stroke on a rounded box square (the red "3" badge), so rounded boxes use Round
	s.LineJoinMode = if (node.sj == "R" or contextual or hasRadius(node)) then Enum.LineJoinMode.Round else Enum.LineJoinMode.Miter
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
		-- (2026-11-04) when Figma already uses Montserrat the widths match, so only 4% room: 30% let names run into
		-- the colour word beside them ("RoPhone 17 ProGold"); 30% stays for Figma fonts Roblox swaps (Inter)
		local extra = bw * (if FAMILIES[node.ff or ""] then 0 elseif node.ff == "Montserrat" then 0.04 else 0.3)
		if node.ah == "CENTER" then
			bx -= extra / 2
		elseif node.ah == "RIGHT" then
			bx -= extra
		end
		bw += extra
	elseif lines > 1 and node.ff == "Montserrat" then
		-- the line breaks come from Figma; 4% room stops a line that runs a little wider in Roblox from wrapping again
		local extra = bw * 0.04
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
	-- mixed colour / weight / strike-through runs come as rich text (the shadow copy stays plain)
	if node.rt and not shadow then
		t.RichText = true
		t.Text = node.rt
		-- a run with its own size="" is sized against TextSize, and TextScaled keeps that ratio: use the design size
		if node.fs and node.rt:find('size="', 1, true) then
			t.TextSize = node.fs
		end
	end
	-- Figma styles like "Black Italic" carry the slant in the name: split it off the weight
	local styleName = node.fw or ""
	local italic = string.find(styleName, "Italic") ~= nil
	local weightName = string.gsub(styleName, "%s*Italic", "")
	if weightName == "" then
		weightName = "Regular"
	end
	local family = FAMILIES[node.ff or ""]
	local weight = if family then Enum.FontWeight.Regular else (WEIGHTS[weightName] or Enum.FontWeight.Bold)
	t.FontFace = Font.new(family or WEIGHTED_FAMILIES[node.ff or ""] or FONT, weight, if italic then Enum.FontStyle.Italic else Enum.FontStyle.Normal)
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
	-- Roblox caps text at 100 px, also TextScaled text and also after a UIScale. Labels taller than 60 design px
	-- (the 108 px grade letter, the 130 px level number) get a fixed TextSize for the 1080p design inside a box
	-- shrunk k times, then a UIScale of k. Tag FigmaBigText: the FigmaBigText module rescales TextSize to the screen.
	local big = bh > 60
	local k = if big then math.max(2, math.ceil(bh / 40)) else 1
	place(t, bx + dx, by + dy, bw, bh, pw, ph, rotated or big)
	if big then
		t.Size = UDim2.fromScale(t.Size.X.Scale / k, t.Size.Y.Scale / k)
		local us = Instance.new("UIScale")
		us.Scale = k
		us.Parent = t
		t.TextScaled = false
		-- (2026-11-18) a fixed-size label must not wrap: a heading font wider than the design font pushed the
		-- last character ("#1" -> "#") onto a second, hidden line
		t.TextWrapped = (node.lines or 1) > 1
		t.TextSize = (bh / (node.lines or 1)) / k
		t:SetAttribute("FigmaLineHeight", bh / (node.lines or 1))
		t:AddTag("FigmaBigText")
	end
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

-- Lists and grids (node.layout, set by layoutify.js): a Frame or ScrollingFrame with a UIListLayout or UIGridLayout.
-- Measured in Studio: inside a ScrollingFrame with AutomaticCanvasSize, item sizes, list padding and grid cells in
-- Scale are relative to the frame's visible size, not the canvas, so the whole list stays Scale-based.
-- returns the width and height the items scale against
local function applyLayout(obj: any, L: any, w: number, h: number): (number, number)
	if obj:IsA("ScrollingFrame") then
		obj.CanvasSize = UDim2.new()
		obj.AutomaticCanvasSize = if L.dir == "H" then Enum.AutomaticSize.X else Enum.AutomaticSize.Y
		obj.ScrollingDirection = if L.dir == "H" then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
		obj.ScrollBarThickness = 6 -- pixels: the one fixed value, the bar has no Scale option
		obj.ScrollBarImageColor3 = Color3.new(1, 1, 1)
		obj.ScrollBarImageTransparency = 0.5
		obj.VerticalScrollBarInset = Enum.ScrollBarInset.None
		obj.HorizontalScrollBarInset = Enum.ScrollBarInset.None
		obj.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
		obj.ClipsDescendants = true
	end
	if (L.pad or 0) > 0 then
		local p = Instance.new("UIPadding")
		p.PaddingLeft = UDim.new(L.pad / w, 0)
		p.PaddingRight = UDim.new(L.pad / w, 0)
		p.PaddingTop = UDim.new(L.pad / h, 0)
		p.PaddingBottom = UDim.new(L.pad / h, 0)
		p.Parent = obj
		-- measured: with a UIPadding, children, cells and list padding scale against the padded inner area, except
		-- along a ScrollingFrame's scroll direction, which keeps the full window size
		local scrolls = obj:IsA("ScrollingFrame")
		if not (scrolls and L.dir == "H") then
			w -= 2 * L.pad
		end
		if not (scrolls and L.dir ~= "H") then
			h -= 2 * L.pad
		end
	end
	if L.kind == "grid" then
		local g = Instance.new("UIGridLayout")
		g.CellSize = UDim2.fromScale(L.cw / w, L.ch / h)
		g.CellPadding = UDim2.fromScale(L.gx / w, L.gy / h)
		g.FillDirection = Enum.FillDirection.Horizontal
		g.FillDirectionMaxCells = L.cols
		g.HorizontalAlignment = Enum.HorizontalAlignment.Left
		g.VerticalAlignment = Enum.VerticalAlignment.Top
		g.SortOrder = Enum.SortOrder.LayoutOrder
		g.Parent = obj
		return w, h
	else
		local l = Instance.new("UIListLayout")
		l.FillDirection = if L.dir == "H" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
		l.Padding = UDim.new(L.gap / (if L.dir == "H" then w else h), 0)
		l.HorizontalAlignment = Enum.HorizontalAlignment.Left
		l.VerticalAlignment = Enum.VerticalAlignment.Top
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = obj
	end
	return w, h
end

-- an item that draws extras beside itself (a glow picture or shadow next to a clipping card) gets a plain "slot"
-- frame in the list, so the layout places one thing per item
local function needsSlot(node: any): boolean
	if node.t == "TEXT" then
		return false
	end
	local drop = false
	for _, fx in node.fx or {} do
		if fx.t == "D" then
			drop = true
		end
	end
	return (node.clip == 1 and node.bake ~= nil) or (drop and (node.clip == 1 or hasRadius(node)))
end

local build: (node: any, parent: Instance, pw: number, ph: number, alpha: number, nextZ: () -> number, inLayout: boolean?) -> ()

build = function(node: any, parent: Instance, pw: number, ph: number, alpha: number, nextZ: () -> number, inLayout: boolean?)
	if inLayout and needsSlot(node) then
		local slot = Instance.new("Frame")
		slot.Name = node.n
		slot.BackgroundTransparency = 1
		slot.BorderSizePixel = 0
		slot.Size = UDim2.fromScale(node.w / pw, node.h / ph)
		slot.LayoutOrder = node.lo or 0
		slot.ZIndex = nextZ()
		local inner = table.clone(node)
		inner.x = 0
		inner.y = 0
		build(inner, slot, node.w, node.h, alpha, counter(), false)
		slot.Parent = parent
		return
	end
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
	local scroll = canvasH > h + 2 and node.layout == nil
	local class = if node.layout then (if node.layout.scroll then "ScrollingFrame" else "Frame")
		elseif scroll then "ScrollingFrame" elseif isButton then "ImageButton" elseif (imageFill and #kids == 0) then "ImageLabel" else "Frame"
	local obj = Instance.new(class) :: any
	obj.Name = node.n
	obj.BorderSizePixel = 0
	-- a spin wheel turns about its centre (2026-11-06), so it gets AnchorPoint 0.5, 0.5 like every animated element
	local centered = isButton or string.sub(node.n, -6) == "Window" or node.n == "Wheel" or node.rot ~= nil
	place(obj, node.x, node.y, w, h, pw, ph, centered)
	if node.rot then
		obj.Rotation = -node.rot
	end
	if node.hid then
		obj.Visible = false
	end
	obj.ClipsDescendants = node.clip == 1
	if inLayout then -- the list places it: top-left anchor, order from layoutify
		obj.AnchorPoint = Vector2.zero
		obj.LayoutOrder = node.lo or 0
	end
	local kidW, kidH = w, h
	if node.layout then
		kidW, kidH = applyLayout(obj, node.layout, w, h)
	end
	if class == "ImageButton" then
		obj.AutoButtonColor = false
		obj.Image = ""
	end
	-- a button keeps its picture even when an icon or label sits inside it
	if imageFill and (#kids == 0 or class == "ImageButton") then
		obj.Image = ctx.assets[imageFill.hash] or ""
		obj.ScaleType = SCALE_TYPES[imageFill.mode] or Enum.ScaleType.Fit
		obj.ImageTransparency = 1 - imageFill.o * a
		-- 9-slice (2026-11-18): one border picture serves every window size. SliceScale is in screen pixels, so it is
		-- right on a 1080 px tall canvas; tag FigmaSlice + attribute SliceScaleDesign let a client script rescale it
		if imageFill.mode == "SLICE" and imageFill.sc then
			obj.ScaleType = Enum.ScaleType.Slice
			obj.SliceCenter = Rect.new(imageFill.sc[1], imageFill.sc[2], imageFill.sc[3], imageFill.sc[4])
			obj.SliceScale = imageFill.ss or 1
			obj:SetAttribute("SliceScaleDesign", imageFill.ss or 1)
			obj:AddTag("FigmaSlice")
		end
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
	-- baked looks (2026-11-04): what Studio cannot draw exactly (blurred glows, soft or inner shadows, radial
	-- gradients, stacked fills) is a Figma picture of the node with its children hidden
	if node.bake then
		local b = node.bake
		local function pic(name: string, hash: string): ImageLabel
			local img = Instance.new("ImageLabel")
			img.Name = name
			img.BackgroundTransparency = 1
			img.BorderSizePixel = 0
			img.Image = ctx.assets[hash] or ""
			img.ScaleType = Enum.ScaleType.Stretch
			img.ImageTransparency = 1 - a
			return img
		end
		-- sx, sy, sw, sh: picture box relative to the node
		local function put(img: ImageLabel, sx: number, sy: number, sw: number, sh: number, clipR: { number }?)
			local sticksOut = sx < -0.5 or sy < -0.5 or sx + sw > w + 0.5 or sy + sh > h + 0.5
			if sticksOut and node.clip == 1 then
				place(img, node.x + sx, node.y + sy, sw, sh, pw, ph, false)
				img.Name = node.n .. img.Name
				img.ZIndex = nextZ()
				img.Parent = parent
			else
				place(img, sx, sy, sw, sh, w, h, false)
				img.ZIndex = childZ()
				if clipR and not sticksOut then
					applyRadii(img, clipR, sw, sh)
				end
				img.Parent = obj
			end
		end
		if b.m == "full" then
			put(pic("Look", b.hash), b.x, b.y, b.w, b.h, radii(node, false))
		else
			if b.sh then
				put(pic("Glow", b.sh.hash), b.sh.x, b.sh.y, b.sh.w, b.sh.h, nil)
			end
			put(pic("Look", b.body), b.bx or 0, b.by or 0, b.bw or w, b.bh or h, radii(node, true))
		end
	end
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
		if node.layout then
			build(c, obj, kidW, kidH, a, childZ, true)
		else
			build(c, obj, w, ch, a, childZ, false)
		end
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
	canvas:SetAttribute("FigmaFrameHeight", spec.h or FRAME_H)
	-- most frames are 1920x1080; a frame of another size (a phone HUD) keeps its own shape (2026-11-04)
	local fw: number = spec.w or FRAME_W
	local fh: number = spec.h or FRAME_H
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = fw / fh
	ar.AspectType = Enum.AspectType.FitWithinMaxSize
	ar.Parent = canvas
	canvas.Parent = sg
	local z = counter()
	for _, c in spec.k or {} do
		build(c, canvas, fw, fh, 1, z)
	end
	sg.Parent = parent
	return sg
end

return Builder
