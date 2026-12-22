--!strict
-- Layout (CLIENT, owner 2026-11-21): places the items of a full-screen Canvas on any screen shape.
-- The Canvas fills the screen with no aspect constraint; each item has its own UIAspectRatioConstraint, so it is
-- its design size times k = min(width / 1920, height / 1080). Items come in groups (DesignRect, GroupRect,
-- GroupAnchor attributes, set by DevTools.MLSUIAspect): each group is pinned by one point (a corner, an edge middle
-- or the centre of its box) to the same place on the screen as in the design, and its items keep their exact
-- spacing around that point, scaled by k. So the HUD reaches the edges on a wide phone and stays in proportion.
-- `avoid`: boxes (in Canvas pixels) that top-pinned groups must stay out of, e.g. Roblox's top-bar buttons:
-- a group that touches one moves down below it (it stays in its corner; the top bar row stays free).
local UIAnim = require(script.Parent:WaitForChild("UIAnim"))

local Layout = {}

local W, H = 1920, 1080
local MARGIN = 8
-- Finger size (owner 2026-11-21: phone buttons were too small). A group with the attribute TouchMin (its smallest
-- button, design px) grows so that button is at least TOUCH px on screen; a phone action pad (items with PadRing)
-- is laid out as an arc around its big main button in the bottom-right corner, sized from the screen height.
local TOUCH = 46
-- PadRing 0 = the main button; 1 / 2 = the inner / outer ring, PadAngle in degrees (90 = straight up, 180 = left)
local PAD_MAIN = 0.23 -- main button, share of the screen height
local PAD_RING = { [1] = 0.6, [2] = 0.5 } :: { [number]: number } -- ring buttons, share of the main button
local PAD_RADIUS = { [1] = 1.05, [2] = 1.85 } :: { [number]: number } -- ring centres, main buttons from its centre

-- Size an item in pixels (keeping its design Size to restore later), or give it back its design Size.
local function setSize(o: GuiObject, px: Vector2?)
	if px then
		if o:GetAttribute("BaseSize") == nil then o:SetAttribute("BaseSize", o.Size) end
		o.Size = UDim2.fromOffset(math.round(px.X), math.round(px.Y))
	else
		local base = o:GetAttribute("BaseSize")
		if typeof(base) == "UDim2" then o.Size = base end
	end
end

-- The phone action pad: returns true when the group was one (and is placed).
local function placePad(canvas: GuiObject, members: { GuiObject }, size: Vector2): boolean
	local main: GuiObject? = nil
	for _, o in members do
		if o:GetAttribute("PadRing") == 0 then main = o end
	end
	if not main then return false end
	local mainDesign = main:GetAttribute("DesignRect") :: Rect
	local d = math.clamp(size.Y * PAD_MAIN, 64, 130)
	local margin = math.max(10, size.Y * 0.035)
	local centre = Vector2.new(size.X - margin - d / 2, size.Y - margin - d / 2)
	local where: { [string]: { c: Vector2, d: number } } = {}
	for _, o in members do
		local ring = o:GetAttribute("PadRing")
		if type(ring) ~= "number" then continue end
		local bd = if ring == 0 then d else d * PAD_RING[ring]
		local c = centre
		if ring > 0 then
			local a = math.rad((o:GetAttribute("PadAngle") :: number?) or 90)
			local r = d * PAD_RADIUS[ring]
			c = centre + Vector2.new(math.cos(a) * r, -math.sin(a) * r)
		end
		where[o.Name] = { c = c, d = bd }
		setSize(o, Vector2.new(bd, bd))
		o.Position = UDim2.fromOffset(math.round(c.X - (0.5 - o.AnchorPoint.X) * bd), math.round(c.Y - (0.5 - o.AnchorPoint.Y) * bd))
		if o:GetAttribute("Home") ~= nil then o:SetAttribute("Home", o.Position) end
	end
	-- shadows: the same place and proportions around their button as in the design
	for _, o in members do
		local owner = o:GetAttribute("ShadowFor")
		local w = if type(owner) == "string" then where[owner] else nil
		local el = if type(owner) == "string" then canvas:FindFirstChild(owner) else nil
		if not (w and el) then continue end
		local sd = o:GetAttribute("DesignRect") :: Rect
		local ed = el:GetAttribute("DesignRect") :: Rect
		local f = w.d / ed.Width
		local sc = w.c + ((sd.Min + sd.Max) / 2 - (ed.Min + ed.Max) / 2) * f
		local sw, sh = sd.Width * f, sd.Height * f
		setSize(o, Vector2.new(sw, sh))
		o.Position = UDim2.fromOffset(math.round(sc.X - (0.5 - o.AnchorPoint.X) * sw), math.round(sc.Y - (0.5 - o.AnchorPoint.Y) * sh))
	end
	local _ = mainDesign
	return true
end

function Layout.Scale(canvas: GuiObject): number
	local s = canvas.AbsoluteSize
	return math.min(s.X / W, s.Y / H)
end

type Group = { rect: Rect, anchor: Vector2, members: { GuiObject }, pin: Vector2, lo: Vector2, hi: Vector2, dx: number, dy: number, gk: number }

-- Place every item. Returns k (0 when the Canvas has no size yet).
function Layout.Apply(canvas: GuiObject, avoid: { Rect }?): number
	local size = canvas.AbsoluteSize
	if size.X <= 1 or size.Y <= 1 then return 0 end
	local k = math.min(size.X / W, size.Y / H)
	local groups: { [string]: Group } = {}
	for _, o in canvas:GetChildren() do
		if not o:IsA("GuiObject") then continue end
		local g = o:GetAttribute("GroupRect")
		local a = o:GetAttribute("GroupAnchor")
		if typeof(g) ~= "Rect" or typeof(a) ~= "Vector2" or typeof(o:GetAttribute("DesignRect")) ~= "Rect" then continue end
		local key = tostring(g) .. "|" .. tostring(a)
		local group = groups[key]
		if not group then
			group = { rect = g, anchor = a, members = {}, pin = Vector2.zero, lo = Vector2.zero, hi = Vector2.zero, dx = 0, dy = 0, gk = k }
			groups[key] = group
		end
		table.insert(group.members, o)
	end
	-- where each group lands, in Canvas pixels
	local list: { Group } = {}
	for _, group in groups do
		local g, a = group.rect, group.anchor
		group.pin = g.Min + a * (g.Max - g.Min) -- design px
		local pinScreen = Vector2.new(group.pin.X / W * size.X, group.pin.Y / H * size.Y)
		-- finger size: the whole group grows around its pin when its smallest button would be too small
		for _, o in group.members do
			local t = o:GetAttribute("TouchMin")
			if type(t) == "number" and t * k < TOUCH then group.gk = math.max(group.gk, TOUCH / t) end
		end
		group.lo = pinScreen + (g.Min - group.pin) * group.gk
		group.hi = pinScreen + (g.Max - group.pin) * group.gk
		-- keep top-pinned groups clear of the given boxes (move down below the box)
		if avoid and a.Y == 0 then
			for _, r in avoid do
				if group.lo.X < r.Max.X and r.Min.X < group.hi.X and group.lo.Y + group.dy < r.Max.Y and r.Min.Y < group.hi.Y + group.dy then
					group.dy = math.max(group.dy, r.Max.Y + MARGIN - group.lo.Y)
				end
			end
		end
		table.insert(list, group)
	end
	-- a group moved down must not land on the one under it: push that one down too (staying on the screen)
	table.sort(list, function(p, q) return p.lo.Y < q.lo.Y end)
	for _ = 1, 3 do
		for _, p in list do
			if p.dy <= 0 then continue end
			for _, q in list do
				if q == p then continue end
				local pLo, pHi = p.lo + Vector2.new(p.dx, p.dy), p.hi + Vector2.new(p.dx, p.dy)
				local qLo, qHi = q.lo + Vector2.new(q.dx, q.dy), q.hi + Vector2.new(q.dx, q.dy)
				if qLo.Y >= pLo.Y and pLo.X < qHi.X and qLo.X < pHi.X and qLo.Y < pHi.Y + MARGIN then
					local room = size.Y - MARGIN - q.hi.Y
					q.dy = math.min(math.max(q.dy, pHi.Y + MARGIN - q.lo.Y), math.max(q.dy, room))
				end
			end
		end
	end
	for _, group in list do
		local pin, dx, dy = group.pin, group.dx, group.dy
		if placePad(canvas, group.members, size) then continue end
		local gk = group.gk
		for _, o in group.members do
			local d = o:GetAttribute("DesignRect") :: Rect
			if gk ~= k then setSize(o, Vector2.new(d.Width, d.Height) * gk) else setSize(o, nil) end
		end
		for _, o in group.members do
			local d = o:GetAttribute("DesignRect") :: Rect
			local at = d.Min + o.AnchorPoint * (d.Max - d.Min) -- the item's anchor point, design px
			local off = (at - pin) * gk
			local pos = UDim2.new(pin.X / W, math.round(off.X + dx), pin.Y / H, math.round(off.Y + dy))
			if o:GetAttribute("Home") ~= nil then
				-- an item that slides (UIAnim) gets a new home; a slide still running is sent there instead
				o:SetAttribute("Home", pos)
				UIAnim.Tween(o, 0.12, { Position = pos })
			else
				o.Position = pos
			end
		end
	end
	-- shadows follow their element by this difference (Screens.LinkShadows)
	for _, o in canvas:GetChildren() do
		local owner = o:GetAttribute("ShadowFor")
		if type(owner) == "string" and o:IsA("GuiObject") then
			local el = canvas:FindFirstChild(owner)
			if el and el:IsA("GuiObject") and el:GetAttribute("DesignRect") then
				local home = (el:GetAttribute("Home") :: UDim2?) or el.Position
				o:SetAttribute("ShadowDelta", o.Position - home)
			end
		end
	end
	return k
end

return Layout
