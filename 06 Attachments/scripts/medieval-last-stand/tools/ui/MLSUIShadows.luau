--!strict
-- MLSUIShadows (ServerStorage.DevTools, Edit mode): adds the design's soft effects that the Figma-style import drops.
--   drop shadows (CSS box-shadow with blur) -> a 9-slice soft shadow picture behind the element
--   the gold glow on picked cards          -> the same picture tinted gold
--   the countdown digit's hard red shadow  -> a copy of the label, offset down, dark red
-- Input: the lines of ui/studio/shadows.txt ("Screen|name|parent|box|x,y,blur,spread,hex,alpha;...").
-- A shadow is a sibling drawn just under its element and named <element>Shadow with attribute ShadowFor, or, for a
-- see-through container (a window), its first child. UI/Screens keeps sibling shadows moving and hiding with
-- their element at run time. Elements inside scroll lists get none (the list would clip them and lay them out).
-- Run with the screen shown at 1080p (UIReview.Show) so absolute sizes are design pixels.
local CollectionService = game:GetService("CollectionService")

local Shadows = {}

local IMAGE = "rbxassetid://139412262039391" -- ui/make_shadow.js: 257 px, element edge 64 px in, blur 64 px
local TEX_BLUR = 64

local function hex(s: string): Color3
	return Color3.fromRGB(tonumber(s:sub(1, 2), 16) or 0, tonumber(s:sub(3, 4), 16) or 0, tonumber(s:sub(5, 6), 16) or 0)
end

type Shadow = { x: number, y: number, blur: number, spread: number, color: Color3, alpha: number }

local function parse(list: string): { Shadow }
	local out: { Shadow } = {}
	for _, part in list:split(";") do
		local v = part:split(",")
		table.insert(out, { x = tonumber(v[1]) or 0, y = tonumber(v[2]) or 0, blur = tonumber(v[3]) or 0, spread = tonumber(v[4]) or 0, color = hex(v[5]), alpha = tonumber(v[6]) or 1 })
	end
	return out
end

local function inScrollList(o: Instance): boolean
	local p = o.Parent
	while p and not p:IsA("ScreenGui") do
		if p:IsA("ScrollingFrame") then return true end
		p = p.Parent
	end
	return false
end

local function softImage(name: string, s: Shadow, k: number): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.Image = IMAGE
	img.ImageColor3 = s.color
	img.ImageTransparency = 1 - s.alpha
	img.ScaleType = Enum.ScaleType.Slice
	img.SliceCenter = Rect.new(128, 128, 129, 129)
	img:SetAttribute("SliceScaleDesign", s.blur / TEX_BLUR)
	img.SliceScale = s.blur / TEX_BLUR * k
	CollectionService:AddTag(img, "FigmaSlice")
	img.Active = false
	return img
end

-- rect (absolute px) -> Position/Size in scale of `parent`
local function place(o: GuiObject, parent: GuiObject, x: number, y: number, w: number, h: number)
	local p, ps = parent.AbsolutePosition, parent.AbsoluteSize
	o.AnchorPoint = Vector2.zero
	o.Position = UDim2.fromScale((x - p.X) / ps.X, (y - p.Y) / ps.Y)
	o.Size = UDim2.fromScale(w / ps.X, h / ps.Y)
end

local function minChildZ(o: Instance): number
	local z = math.huge
	for _, c in o:GetChildren() do
		if c:IsA("GuiObject") then z = math.min(z, c.ZIndex) end
	end
	return if z == math.huge then 1 else z
end

local function boxShadows(el: GuiObject, list: { Shadow }, k: number): number
	local parent = el.Parent :: GuiObject
	local ap, as = el.AbsolutePosition, el.AbsoluteSize
	local container = el.ClassName == "Frame" and el.BackgroundTransparency >= 1 and minChildZ(el) > 1
	local made = 0
	for i, s in list do
		if s.blur <= 0 then continue end
		local grow = (s.blur + s.spread) * k
		local x, y = ap.X + s.x * k - grow, ap.Y + s.y * k - grow
		local w, h = as.X + 2 * grow, as.Y + 2 * grow
		local name = el.Name .. "Shadow" .. (if i > 1 then tostring(i) else "")
		local img = softImage(name, s, k)
		if container then
			-- a see-through container (window): the shadow is its lowest child, so it moves and scales with it
			img.ZIndex = minChildZ(el) - 1
			place(img, el, x, y, w, h)
			img.Parent = el
		else
			img.ZIndex = math.max(0, el.ZIndex - 1)
			place(img, parent, x, y, w, h)
			img:SetAttribute("ShadowFor", el.Name)
			img:SetAttribute("ShadowDelta", img.Position - el.Position)
			img.Visible = el.Visible
			img.Parent = parent
		end
		made += 1
	end
	return made
end

local function textShadow(el: TextLabel, list: { Shadow }, k: number): number
	for _, s in list do
		if s.blur == 0 and (s.x ~= 0 or s.y ~= 0) then
			local copy = el:Clone()
			copy.Name = el.Name .. "Shadow"
			for _, d in copy:GetChildren() do
				if d:IsA("UIStroke") then d:Destroy() end
			end
			copy.TextColor3 = s.color
			copy.TextTransparency = 1 - s.alpha
			copy.ZIndex = math.max(0, el.ZIndex - 1)
			local parent = el.Parent :: GuiObject
			local ps = parent.AbsoluteSize
			copy.Position = el.Position + UDim2.fromScale(s.x * k / ps.X, s.y * k / ps.Y)
			copy:SetAttribute("ShadowFor", el.Name)
			copy:SetAttribute("ShadowDelta", copy.Position - el.Position)
			copy.Parent = parent
			return 1
		end
	end
	return 0
end

-- Remove every shadow this module made (to run it again).
function Shadows.Clear(folder: Instance): number
	local n = 0
	for _, d in folder:GetDescendants() do
		if (d:IsA("ImageLabel") and d.Image == IMAGE) or (d:IsA("TextLabel") and d:GetAttribute("ShadowFor")) then
			d:Destroy()
			n += 1
		end
	end
	return n
end

-- lines: the text of shadows.txt; show(screen) puts that screen on a 1080p canvas and returns k
function Shadows.Apply(folder: Instance, lines: string, show: (string) -> number): { string }
	local log: { string } = {}
	local byScreen: { [string]: { { string } } } = {}
	for _, line in lines:split("\n") do
		local f = line:split("|")
		if #f >= 5 then
			byScreen[f[1]] = byScreen[f[1]] or {}
			table.insert(byScreen[f[1]], f)
		end
	end
	for screen, rows in byScreen do
		local sg = folder:FindFirstChild(screen)
		if not sg then continue end
		local k = show(screen)
		task.wait()
		local made, skipped = 0, 0
		for _, f in rows do
			local el: GuiObject? = nil
			for _, d in sg:GetDescendants() do
				if d.Name == f[2] and d:IsA("GuiObject") and (d.Parent and (d.Parent.Name == f[3] or (f[3] == screen and d.Parent.Name == "Canvas"))) then
					el = d
					break
				end
			end
			if not el or inScrollList(el) or el.Rotation ~= 0 then
				skipped += 1
				continue
			end
			if f[4] == "text" and el:IsA("TextLabel") then
				made += textShadow(el, parse(f[5]), k)
			else
				made += boxShadows(el, parse(f[5]), k)
			end
		end
		table.insert(log, string.format("%s: %d shadows, %d skipped", screen, made, skipped))
	end
	return log
end

return Shadows
