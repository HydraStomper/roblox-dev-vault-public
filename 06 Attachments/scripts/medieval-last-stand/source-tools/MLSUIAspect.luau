--!strict
-- MLSUIAspect (EDIT TIME, owner 2026-11-21): every screen's Canvas fills the whole screen with NO aspect constraint;
-- the items under it carry their own UIAspectRatioConstraint instead (their design shape), so on a phone the HUD
-- reaches the screen edges and on a tablet nothing is squeezed. What it does, once per screen (Canvas attribute
-- AspectDone):
--   * removes the Canvas's UIAspectRatioConstraint; HUD screens get ScreenInsets DeviceSafeInsets (notches)
--   * every item under the Canvas (full-screen ones excepted) gets a UIAspectRatioConstraint and the attributes the
--     runtime layout (StarterPlayerScripts.UI.Layout) needs, all in design pixels (1920 x 1080):
--       DesignRect   the item's own box          GroupRect / GroupAnchor  the box of its group and which corner,
--                                                  edge or middle of the screen the group is pinned to
--   * groups: an item and its shadows; on HUD screens also items within GAP px of each other (a row of slots stays
--     a rigid row), and named groups (the phone's action pad)
--   * adds the phone HUD's shift lock button (owner) and centres the toast and level-up window in the design (they
--     were centred by code before)
-- Run: require(game.ServerStorage.DevTools.MLSUIAspect).Run()
local MLSUIAspect = {}

local W, H = 1920, 1080
local GAP = 30
local HUD = { LobbyHUD = true, MatchHUD = true, MatchHUDPhone = true, Spectate = true, Countdown = true }
local NAMED = {
	MatchHUDPhone = { ActionPad = { "AttackButton", "BlockButton", "HeavyButton", "CrouchButton", "JumpButton", "SprintButton", "ShiftLockButton" } },
} :: { [string]: { [string]: { string } } }

type Item = { o: GuiObject, x: number, y: number, w: number, h: number }

local function rectOf(o: GuiObject): (number, number, number, number)
	local w = o.Size.X.Scale * W + o.Size.X.Offset
	local h = o.Size.Y.Scale * H + o.Size.Y.Offset
	local x = o.Position.X.Scale * W + o.Position.X.Offset - o.AnchorPoint.X * w
	local y = o.Position.Y.Scale * H + o.Position.Y.Offset - o.AnchorPoint.Y * h
	return x, y, w, h
end

-- move an item (and its shadows) by dx, dy design px
local function shift(canvas: Instance, o: GuiObject, dx: number, dy: number)
	local list = { o }
	for _, c in canvas:GetChildren() do
		if c:GetAttribute("ShadowFor") == o.Name and c:IsA("GuiObject") then table.insert(list, c) end
	end
	for _, g in list do g.Position += UDim2.fromScale(dx / W, dy / H) end
end

local function centreX(canvas: Instance, name: string, y: number?)
	local o = canvas:FindFirstChild(name)
	if not (o and o:IsA("GuiObject")) then return end
	local x, top, w = rectOf(o)
	shift(canvas, o, W / 2 - (x + w / 2), if y then y - top else 0)
end

local function addShiftLock(root: Instance)
	local canvas = root:FindFirstChild("MatchHUDPhone") and root.MatchHUDPhone:FindFirstChild("Canvas")
	if not canvas or canvas:FindFirstChild("ShiftLockButton") then return end
	local src = canvas:FindFirstChild("CrouchButton") :: GuiObject
	local srcShadow = canvas:FindFirstChild("CrouchButtonShadow") :: GuiObject
	local b = src:Clone()
	b.Name = "ShiftLockButton"
	local icon = b:FindFirstChild("CrouchButtonIcon")
	local settingIcon = root:FindFirstChild("Setting3Icon", true)
	if icon and icon:IsA("ImageLabel") then
		icon.Name = "ShiftLockButtonIcon"
		if settingIcon and settingIcon:IsA("ImageLabel") then icon.Image = settingIcon.Image end
	end
	-- right column, above the jump button (design centre 1780, 500)
	local old = b.Position
	b.Position = UDim2.fromScale(1780 / W, 500 / H)
	b.Parent = canvas
	local s = srcShadow:Clone()
	s.Name = "ShiftLockButtonShadow"
	s:SetAttribute("ShadowFor", "ShiftLockButton")
	s.Position = srcShadow.Position + (b.Position - old)
	s.Parent = canvas
end

function MLSUIAspect.Run(): string
	local root = game:GetService("StarterGui"):FindFirstChild("Medieval Last Stand UI") :: Instance
	addShiftLock(root)
	local report = {}
	for _, sg in root:GetChildren() do
		if not sg:IsA("ScreenGui") then continue end
		local canvas = sg:FindFirstChild("Canvas")
		if not (canvas and canvas:IsA("GuiObject")) or canvas:GetAttribute("AspectDone") then continue end
		local a = canvas:FindFirstChildOfClass("UIAspectRatioConstraint")
		if a then a:Destroy() end
		canvas.Size = UDim2.fromScale(1, 1)
		canvas:SetAttribute("FigmaFrameWidth", W)
		if HUD[sg.Name] then sg.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end
		if sg.Name == "Popups" then
			-- notifications at the top middle, under the status bar and event banner; level-up window in the middle
			centreX(canvas, "ToastUnlock", 0.165 * H)
			centreX(canvas, "LevelUpWindow")
		end

		local items: { Item } = {}
		local shadows: { Item } = {}
		for _, c in canvas:GetChildren() do
			if not c:IsA("GuiObject") then continue end
			local x, y, w, h = rectOf(c)
			if w >= 1900 and h >= 1060 then continue end -- full-screen pieces stay full screen, no constraint
			local it = { o = c, x = x, y = y, w = w, h = h }
			if c:GetAttribute("ShadowFor") then table.insert(shadows, it) else table.insert(items, it) end
		end
		-- groups
		local parent: { number } = {}
		for i = 1, #items do parent[i] = i end
		local function find(i: number): number
			while parent[i] ~= i do i = parent[i] end
			return i
		end
		local function join(i: number, j: number) parent[find(i)] = find(j) end
		if HUD[sg.Name] then
			for i = 1, #items do
				for j = i + 1, #items do
					local p, q = items[i], items[j]
					local loose = p.w > 900 or q.w > 900 or p.o.Name:match("Window$") or q.o.Name:match("Window$")
					if not loose and p.x - GAP < q.x + q.w and q.x - GAP < p.x + p.w and p.y - GAP < q.y + q.h and q.y - GAP < p.y + p.h then
						join(i, j)
					end
				end
			end
		end
		for _, names in (NAMED[sg.Name] or {}) do
			local first: number? = nil
			for i, it in items do
				if table.find(names, it.o.Name) then
					if first then join(i, first) else first = i end
				end
			end
		end
		local byRoot: { [number]: { Item } } = {}
		local rootOf: { [string]: number } = {}
		for i, it in items do
			local r = find(i)
			byRoot[r] = byRoot[r] or {}
			table.insert(byRoot[r], it)
			rootOf[it.o.Name] = r
		end
		for _, s in shadows do
			local r = rootOf[s.o:GetAttribute("ShadowFor") :: string]
			if r then table.insert(byRoot[r], s) end
		end
		local groups = 0
		for _, members in byRoot do
			groups += 1
			local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
			for _, it in members do
				x0, y0 = math.min(x0, it.x), math.min(y0, it.y)
				x1, y1 = math.max(x1, it.x + it.w), math.max(y1, it.y + it.h)
			end
			local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
			local ax = if cx < W / 3 then 0 elseif cx > W * 2 / 3 then 1 else 0.5
			local ay = if cy < H / 3 then 0 elseif cy > H * 2 / 3 then 1 else 0.5
			for _, it in members do
				local o = it.o
				o:SetAttribute("DesignRect", Rect.new(it.x, it.y, it.x + it.w, it.y + it.h))
				o:SetAttribute("GroupRect", Rect.new(x0, y0, x1, y1))
				o:SetAttribute("GroupAnchor", Vector2.new(ax, ay))
				local ratio = o:FindFirstChildOfClass("UIAspectRatioConstraint") or Instance.new("UIAspectRatioConstraint")
				ratio.AspectRatio = it.w / math.max(1, it.h)
				ratio.AspectType = Enum.AspectType.FitWithinMaxSize
				ratio.DominantAxis = Enum.DominantAxis.Width
				ratio.Parent = o
			end
		end
		canvas:SetAttribute("AspectDone", true)
		table.insert(report, ("%s: %d items, %d groups"):format(sg.Name, #items + #shadows, groups))
	end
	return table.concat(report, "\n")
end

return MLSUIAspect
