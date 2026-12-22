--!strict
-- MLSUIFixups (ServerStorage.DevTools): run once after MLSUIImport.BuildAll(). Studio-only fixes the Figma import cannot express.
--   1. the owner's background picture is only for looks in Figma: never in Studio
--   2. dark shades (Scrim, DarkScrim) live outside the 16:9 Canvas so they cover every screen shape
--   3. lists that can grow become ScrollingFrames with a UIGridLayout (one column = a list)
-- Sizes inside the scroll lists are stored in design pixels (1080 high) as attributes and tagged FigmaScroll;
-- the UIScreenFit LocalScript turns them into pixels for the real screen.
local CollectionService = game:GetService("CollectionService")

local Fixups = {}

local BG_IMAGE = "71197923747141"
local RAYS_IMAGE = "rbxassetid://108271647281404" -- ui/make_rays.js
local GOLD = Color3.fromRGB(226, 186, 110)
local DESIGN_H = 1080

type Rect = { x: number, y: number, w: number, h: number }

local function rectOf(o: GuiObject): Rect
	return { x = o.AbsolutePosition.X, y = o.AbsolutePosition.Y, w = o.AbsoluteSize.X, h = o.AbsoluteSize.Y }
end

local function placeAt(o: GuiObject, parent: GuiObject, r: Rect)
	local p = rectOf(parent)
	o.Parent = parent
	o.Size = UDim2.fromScale(r.w / p.w, r.h / p.h)
	o.Position = UDim2.fromScale((r.x - p.x + o.AnchorPoint.X * r.w) / p.w, (r.y - p.y + o.AnchorPoint.Y * r.h) / p.h)
end

local function maxZ(parent: Instance): number
	local z = 1
	for _, c in parent:GetChildren() do
		if c:IsA("GuiObject") then z = math.max(z, c.ZIndex) end
	end
	return z
end

function Fixups.FitScroll(sf: ScrollingFrame, k: number)
	local grid = sf:FindFirstChildOfClass("UIGridLayout")
	local pad = sf:FindFirstChildOfClass("UIPadding")
	local p = ((sf:GetAttribute("Pad") :: number?) or 0) * k
	if grid then
		grid.CellSize = UDim2.fromOffset(((sf:GetAttribute("CellW") :: number?) or 100) * k, ((sf:GetAttribute("CellH") :: number?) or 100) * k)
		grid.CellPadding = UDim2.fromOffset(((sf:GetAttribute("GapX") :: number?) or 0) * k, ((sf:GetAttribute("GapY") :: number?) or 0) * k)
	end
	if pad then
		pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, p), UDim.new(0, p), UDim.new(0, p), UDim.new(0, p)
	end
	sf.ScrollBarThickness = math.max(4, math.floor(6 * k + 0.5))
end

type Opts = { cols: number, pad: number?, extraBottom: number?, fades: { GuiObject }? }

local function makeScroll(window: GuiObject, name: string, items: { GuiObject }, locks: { [GuiObject]: GuiObject }, opts: Opts, k: number): ScrollingFrame
	assert(#items > 0, name .. ": no items")
	local rects: { [GuiObject]: Rect } = {}
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	for _, it in items do
		local r = rectOf(it)
		rects[it] = r
		minX, minY = math.min(minX, r.x), math.min(minY, r.y)
		maxX, maxY = math.max(maxX, r.x + r.w), math.max(maxY, r.y + r.h)
	end
	local first = rects[items[1]]
	local gapX, gapY = 0, 0
	for _, it in items do
		local r = rects[it]
		if math.abs(r.y - first.y) < 2 and r.x > first.x + 1 then
			local g = r.x - (first.x + first.w)
			if gapX == 0 or g < gapX then gapX = g end
		end
		if math.abs(r.x - first.x) < 2 and r.y > first.y + 1 then
			local g = r.y - (first.y + first.h)
			if gapY == 0 or g < gapY then gapY = g end
		end
	end
	if gapY == 0 then gapY = gapX end
	local pad = (opts.pad or 6) * k
	local bar = 6 * k + 6 * k
	local extra = (opts.extraBottom or 0) * k
	local z = math.huge
	for _, it in items do z = math.min(z, it.ZIndex) end

	local sf = Instance.new("ScrollingFrame")
	sf.Name = name
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.ZIndex = z
	sf.ClipsDescendants = true
	sf.ScrollingDirection = Enum.ScrollingDirection.Y
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.CanvasSize = UDim2.new()
	sf.VerticalScrollBarInset = Enum.ScrollBarInset.Always
	sf.ScrollBarImageColor3 = GOLD
	sf.ScrollBarImageTransparency = 0.25
	sf.TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png"
	sf.BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png"
	sf.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	sf.Selectable = false
	placeAt(sf, window, { x = minX - pad, y = minY - pad, w = maxX - minX + 2 * pad + bar, h = maxY - minY + 2 * pad + extra })

	sf:SetAttribute("CellW", first.w / k)
	sf:SetAttribute("CellH", first.h / k)
	sf:SetAttribute("GapX", gapX / k)
	sf:SetAttribute("GapY", gapY / k)
	sf:SetAttribute("Pad", pad / k)
	CollectionService:AddTag(sf, "FigmaScroll")

	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = opts.cols
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Left
	grid.VerticalAlignment = Enum.VerticalAlignment.Top
	grid.Parent = sf
	local uipad = Instance.new("UIPadding")
	uipad.Parent = sf

	for i, it in items do
		it.Parent = sf
		it.AnchorPoint = Vector2.zero
		it.Position = UDim2.new()
		it.Size = UDim2.fromScale(1, 1)
		it.LayoutOrder = i
		local lock = locks[it]
		if lock then
			lock.Parent = it
			lock.AnchorPoint = Vector2.zero
			lock.Position = UDim2.new()
			lock.Size = UDim2.fromScale(1, 1)
			lock.ZIndex = maxZ(it) + 1
		end
	end
	Fixups.FitScroll(sf, k)

	for _, fade in opts.fades or {} do
		local r = rectOf(fade)
		local s = rectOf(sf)
		fade.AnchorPoint = Vector2.zero
		placeAt(fade, window, { x = s.x, y = s.y + s.h - r.h, w = s.w - bar, h = r.h })
		fade.ZIndex = sf.ZIndex + 1
		fade.Active = false
	end
	return sf
end

local function named(parent: Instance, pattern: string): { GuiObject }
	local list: { GuiObject } = {}
	for _, c in parent:GetChildren() do
		if c:IsA("GuiObject") and c.Name:match(pattern) then table.insert(list, c) end
	end
	table.sort(list, function(a, b)
		return (tonumber(a.Name:match("%d+")) or 0) < (tonumber(b.Name:match("%d+")) or 0)
	end)
	return list
end

local function lockMap(window: Instance, items: { GuiObject }, prefix: string): { [GuiObject]: GuiObject }
	local map: { [GuiObject]: GuiObject } = {}
	for _, it in items do
		local n = it.Name:match("%d+")
		local lock = window:FindFirstChild(prefix .. (n or "") .. "Lock")
		if lock and lock:IsA("GuiObject") then map[it] = lock end
	end
	return map
end

local function relist(w: GuiObject, oldName: string, pattern: string, fadeName: string, k: number): number
	local old = w:FindFirstChild(oldName) :: GuiObject?
	if not old or old:GetAttribute("CellW") then return 0 end
	local items = named(old, pattern)
	local fade = old:FindFirstChild(fadeName) :: GuiObject?
	local r = rectOf(old)
	for _, it in items do placeAt(it, w, rectOf(it)) end
	if fade then placeAt(fade, w, rectOf(fade)) end
	old:Destroy()
	local sf = makeScroll(w, oldName, items, {}, { cols = 1, pad = 2 }, k)
	local p = rectOf(w)
	sf.Size = UDim2.fromScale(sf.Size.X.Scale, (r.y + r.h - sf.AbsolutePosition.Y) / p.h)
	if fade then
		local fh = fade.AbsoluteSize.Y
		fade.AnchorPoint = Vector2.zero
		placeAt(fade, w, { x = sf.AbsolutePosition.X, y = sf.AbsolutePosition.Y + sf.AbsoluteSize.Y - fh, w = sf.AbsoluteSize.X - 12 * k, h = fh })
		fade.ZIndex = sf.ZIndex + 1
		fade.Active = false
	end
	return #items
end

-- An inside outline on a box with a full-size texture picture ("Art") is drawn under the picture (children
-- always draw over their parent), so it disappears. Move the outline onto the picture, with the same corners.
function Fixups.LiftCoveredStrokes(folder: Instance): number
	local moved = 0
	for _, s in folder:GetDescendants() do
		if not (s:IsA("UIStroke") and s.ApplyStrokeMode == Enum.ApplyStrokeMode.Border) then continue end
		local host = s.Parent
		if not (host and host:IsA("GuiObject")) then continue end
		local inner = false
		pcall(function() inner = (s :: any).BorderStrokePosition == Enum.BorderStrokePosition.Inner end)
		if not inner then continue end
		local art = host:FindFirstChild("Art")
		if art and art:IsA("ImageLabel") and art.Size == UDim2.fromScale(1, 1) and art.Position == UDim2.new() and not art:FindFirstChildOfClass("UIStroke") then
			if not art:FindFirstChildOfClass("UICorner") then
				local corner = host:FindFirstChildOfClass("UICorner")
				if corner then corner:Clone().Parent = art end
			end
			s.Parent = art
			moved += 1
		end
	end
	return moved
end

-- Scroll lists measured at build time pick up a pixel of error per card. Put the exact design numbers back
-- (first card x, y, card w, h, gap x, gap y, columns, list name; from ui/studio/gridspec.js).
-- show(screen) must put the screen on a 1080p canvas (UIReview.Show).
local EXACT = {
	Loadout = { 730, 280, 160, 214, 12, 14, 5, "WeaponGrid" },
	Locker = { 730, 296, 214, 286, 14, 14, 4, "ItemGrid" },
	Settings = { 550, 254, 820, 72, 0, 14, 1, "SettingsList" },
	Mastery = { 742, 220, 900, 94, 0, 10, 1, "WeaponList" },
	ResultsEliminated = { 966, 292, 684, 110, 0, 12, 1, "MasteryList" },
	ResultsVictory = { 966, 292, 684, 110, 0, 12, 1, "MasteryList" },
}
function Fixups.ExactLists(folder: Instance, show: (string) -> ()): number
	local n = 0
	for name, v in EXACT do
		local sg = folder:FindFirstChild(name)
		if not sg then continue end
		show(name)
		task.wait()
		local c = sg:FindFirstChild("Canvas") :: GuiObject
		local k = c.AbsoluteSize.Y / 1080
		local sf = c:FindFirstChild(v[8], true) :: ScrollingFrame?
		if not sf then continue end
		local w = sf.Parent :: GuiObject
		local wx, wy = (w.AbsolutePosition.X - c.AbsolutePosition.X) / k, (w.AbsolutePosition.Y - c.AbsolutePosition.Y) / k
		local ww, wh = w.AbsoluteSize.X / k, w.AbsoluteSize.Y / k
		local pad = (sf:GetAttribute("Pad") :: number?) or 6
		local cols = v[7]
		sf:SetAttribute("CellW", v[3])
		sf:SetAttribute("CellH", v[4])
		sf:SetAttribute("GapX", v[5])
		sf:SetAttribute("GapY", v[6])
		sf.AnchorPoint = Vector2.zero
		sf.Position = UDim2.fromScale((v[1] - pad - wx) / ww, (v[2] - pad - wy) / wh)
		sf.Size = UDim2.fromScale((cols * v[3] + (cols - 1) * v[5] + 2 * pad + 12) / ww, sf.Size.Y.Scale)
		n += 1
	end
	return n
end

function Fixups.ApplyAll(folder: Instance): { string }
	local log: { string } = {}
	for _, d in folder:GetDescendants() do
		if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image:find(BG_IMAGE) then
			local host = d.Parent :: GuiObject
			d:Destroy()
			host.BackgroundColor3 = Color3.fromRGB(28, 22, 18)
			host.BackgroundTransparency = 0
			table.insert(log, "background picture removed: " .. host:GetFullName())
			-- the dark fade that sat on the picture would now be a hard black block
			local plate = host:FindFirstChild("Plate")
			if plate and plate:IsA("GuiObject") then
				plate.BackgroundTransparency = 1
				local g = plate:FindFirstChildOfClass("UIGradient")
				if g then g:Destroy() end
			end
		end
	end
	-- crate reveal rays: soft round picture (no square edges), tinted and spun in code
	local reveal = folder:FindFirstChild("CrateReveal")
	local rays = reveal and reveal:FindFirstChild("Rays", true)
	if rays and rays:IsA("ImageLabel") then
		rays.Image = RAYS_IMAGE
		rays.ImageColor3 = Color3.fromRGB(246, 226, 176)
		rays.ImageTransparency = 0.62
		rays.ScaleType = Enum.ScaleType.Fit
		if rays.AnchorPoint ~= Vector2.new(0.5, 0.5) then
			rays.Position = UDim2.fromScale(rays.Position.X.Scale + rays.Size.X.Scale / 2, rays.Position.Y.Scale + rays.Size.Y.Scale / 2)
			rays.AnchorPoint = Vector2.new(0.5, 0.5)
		end
	end
	for _, sg in folder:GetChildren() do
		if not sg:IsA("ScreenGui") then continue end
		local canvas = sg:FindFirstChild("Canvas") :: GuiObject?
		if not canvas then continue end
		canvas.ZIndex = 2
		for _, n in { "Scrim", "DarkScrim" } do
			local s = canvas:FindFirstChild(n)
			if s and s:IsA("GuiObject") then
				s.Parent = sg
				s.AnchorPoint = Vector2.zero
				s.Position = UDim2.new()
				s.Size = UDim2.fromScale(1, 1)
				s.ZIndex = if n == "Scrim" then 0 else 1
				table.insert(log, sg.Name .. "." .. n .. " covers the whole screen")
			end
		end
		local was = sg.Enabled
		sg.Enabled = true
		task.wait()
		local k = canvas.AbsoluteSize.Y / DESIGN_H
		local function window(n: string): GuiObject? return canvas:FindFirstChild(n) :: GuiObject? end
		if sg.Name == "Loadout" then
			local w = window("LoadoutWindow")
			if w and not w:FindFirstChild("WeaponGrid") then
				local items = named(w, "^Weapon%d+Button$")
				makeScroll(w, "WeaponGrid", items, lockMap(w, items, "Weapon"), { cols = 5 }, k)
				table.insert(log, "Loadout.WeaponGrid: " .. #items)
			end
		elseif sg.Name == "Locker" then
			local w = window("LockerWindow")
			if w and not w:FindFirstChild("ItemGrid") then
				local items = named(w, "^Armor%d+Button$")
				makeScroll(w, "ItemGrid", items, lockMap(w, items, "Armor"), { cols = 4 }, k)
				table.insert(log, "Locker.ItemGrid: " .. #items)
			end
		elseif sg.Name == "Settings" then
			local w = window("SettingsWindow")
			if w and not w:FindFirstChild("SettingsList") then
				local items = named(w, "^Setting%d+$")
				makeScroll(w, "SettingsList", items, {}, { cols = 1, pad = 4 }, k)
				table.insert(log, "Settings.SettingsList: " .. #items)
			end
		elseif sg.Name == "LockerTitles" then
			-- (2026-11-21) the TITLES tab: the design's 8 cards in "TitleList" become a 2-across scroll list; code fills it
			local w = window("LockerWindow")
			local old = w and w:FindFirstChild("TitleList") :: GuiObject?
			if w and old then
				local items = named(old, "^Title%d+Button$")
				local fade = old:FindFirstChild("TitleListFade") :: GuiObject?
				for _, it in items do placeAt(it, w, rectOf(it)) end
				for _, c in old:GetChildren() do
					if c:IsA("GuiObject") and c.Name:match("^Title%d+Lock$") then placeAt(c, w, rectOf(c)) end
				end
				if fade then placeAt(fade, w, rectOf(fade)) end
				old:Destroy()
				makeScroll(w, "TitleGrid", items, lockMap(w, items, "Title"), { cols = 2, fades = if fade then { fade } else nil }, k)
				table.insert(log, "LockerTitles.TitleGrid: " .. #items)
			end
		elseif sg.Name == "Mastery" then
			local w = window("MasteryWindow")
			if w then table.insert(log, "Mastery.WeaponList: " .. relist(w, "WeaponList", "^Weapon%d+Button$", "WeaponListFade", k)) end
		elseif sg.Name == "ResultsEliminated" or sg.Name == "ResultsVictory" then
			local w = window("ResultsWindow")
			if w then table.insert(log, sg.Name .. ".MasteryList: " .. relist(w, "MasteryList", "^Mastery%d+$", "MasteryFade", k)) end
		end
		sg.Enabled = was
	end
	table.insert(log, "outlines lifted over textures: " .. Fixups.LiftCoveredStrokes(folder))
	-- the small XP gain after "Level 12" / "Mastery 4" (11 px in the design; TextScaled keeps the ratio to TextSize)
	local gains = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("TextLabel") and d.RichText and (d.Name == "LevelText" or d.Name:match("^Mastery%dGain$")) and not d.Text:find("size=", 1, true) then
			d.Text = d.Text:gsub('<font color="#f3c75a">', '<font color="#f3c75a" size="11" weight="900">')
			d.TextSize = if d.Name == "LevelText" then 16 else 15
			gains += 1
		end
	end
	table.insert(log, "small XP gain text: " .. gains)
	-- every shop/locker tab label fully bright, as in the design (the open tab is the lighter gold)
	for _, d in folder:GetDescendants() do
		if d:IsA("TextLabel") and d.Name:match("Tab%u+Label$") then d.TextTransparency = 0 end
	end
	return log
end

return Fixups
