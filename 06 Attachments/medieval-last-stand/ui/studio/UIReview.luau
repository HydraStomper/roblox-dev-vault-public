--!strict
-- UIReview (DevTools, Edit mode only): show one imported screen in the editor viewport like a 1080p screen,
-- optionally zoomed (z = 2 shows a quarter at twice the size) so small strokes can be checked in a capture.
-- Applies the same fitting as UIScreenFit (9-slice corners, big text, scroll cells). Reset() puts everything back.
local CollectionService = game:GetService("CollectionService")
local R = {}
local folder = game.StarterGui:WaitForChild("Medieval Last Stand UI")

local function fit(sg: ScreenGui, k: number)
	for _, d in sg:GetDescendants() do
		if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and CollectionService:HasTag(d, "FigmaSlice") then
			d.SliceScale = ((d:GetAttribute("SliceScaleDesign") :: number?) or 1) * k
		elseif d:IsA("TextLabel") and CollectionService:HasTag(d, "FigmaBigText") then
			local lineH = d:GetAttribute("FigmaLineHeight") :: number?
			local scale = d:FindFirstChildOfClass("UIScale")
			if lineH and scale then d.TextSize = math.min(100, lineH * k / scale.Scale) end
		elseif d:IsA("ScrollingFrame") and CollectionService:HasTag(d, "FigmaScroll") then
			local function px(n: string): number return ((d:GetAttribute(n) :: number?) or 0) * k end
			local grid = d:FindFirstChildOfClass("UIGridLayout")
			if grid then
				grid.CellSize = UDim2.fromOffset(px("CellW"), px("CellH"))
				grid.CellPadding = UDim2.fromOffset(px("GapX"), px("GapY"))
			end
			local pad = d:FindFirstChildOfClass("UIPadding")
			if pad then
				local p = UDim.new(0, px("Pad"))
				pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = p, p, p, p
			end
		end
	end
end

function R.Reset()
	for _, sg in folder:GetChildren() do
		if not sg:IsA("ScreenGui") then continue end
		sg.Enabled = false
		local c = sg:FindFirstChild("Canvas") :: Frame?
		if c and c:GetAttribute("RevSize") ~= nil then
			c.Size = c:GetAttribute("RevSize") :: UDim2
			c.Position = c:GetAttribute("RevPos") :: UDim2
			c.AnchorPoint = c:GetAttribute("RevAnchor") :: Vector2
			c:SetAttribute("RevSize", nil)
			local a = sg:FindFirstChildOfClass("UIAspectRatioConstraint")
			if a then a.Parent = c end
		end
	end
end

-- qx, qy in 0..1: which part to show when zoomed (0,0 top-left, 1,1 bottom-right)
function R.Show(name: string, z: number?, qx: number?, qy: number?): string
	R.Reset()
	local sg = folder:FindFirstChild(name) :: ScreenGui
	local c = sg:FindFirstChild("Canvas") :: Frame
	local vp = workspace.CurrentCamera.ViewportSize
	local zoom = z or 1
	local H = math.floor(math.min(vp.Y, vp.X * 9 / 16) + 0.9) * zoom -- 1919 wide still counts as 1080p
	local W = H * 16 / 9
	c:SetAttribute("RevSize", c.Size)
	c:SetAttribute("RevPos", c.Position)
	c:SetAttribute("RevAnchor", c.AnchorPoint)
	local a = c:FindFirstChildOfClass("UIAspectRatioConstraint")
	if a then a.Parent = sg end -- parked on the ScreenGui, where it does nothing
	c.AnchorPoint = Vector2.zero
	c.Size = UDim2.fromOffset(W, H)
	local x = if zoom == 1 then (vp.X - W) / 2 else -(qx or 0) * (W - vp.X)
	local y = if zoom == 1 then (vp.Y - H) / 2 else -(qy or 0) * (H - vp.Y)
	c.Position = UDim2.fromOffset(x, y)
	fit(sg, H / 1080)
	sg.Enabled = true
	return string.format("%s viewport %dx%d canvas %dx%d k=%.3f", name, vp.X, vp.Y, W, H, H / 1080)
end

-- Print every element of every screen as "MLSR|screen|name|parent|x|y|w|h|visible|stroke|class" (design px)
-- for ui/studio/compare_rects.js. Ends with MLSR|END.
function R.Dump(only: string?)
	for _, sg in folder:GetChildren() do
		if not sg:IsA("ScreenGui") or (only and sg.Name ~= only) then continue end
		R.Show(sg.Name)
		task.wait(0.15)
		local c = sg:FindFirstChild("Canvas") :: Frame
		local k = c.AbsoluteSize.Y / 1080
		local o = c.AbsolutePosition
		local n = 0
		for _, d in c:GetDescendants() do
			if d:IsA("GuiObject") then
				local st = d:FindFirstChildOfClass("UIStroke")
				local sw = ""
				if st then
					local px = if st.StrokeSizingMode == Enum.StrokeSizingMode.ScaledSize then st.Thickness * math.min(d.AbsoluteSize.X, d.AbsoluteSize.Y) else st.Thickness
					sw = string.format("%.2f,%.2f,%s,%s", px / k, st.Transparency, if st.Enabled then "1" else "0", st.ApplyStrokeMode.Name)
				end
				local vis = d.Visible
				local p = d.Parent
				while vis and p and p:IsA("GuiObject") do
					vis = p.Visible
					p = p.Parent
				end
				print(string.format("MLSR|%s|%s|%s|%.1f|%.1f|%.1f|%.1f|%s|%s|%s", sg.Name, d.Name, (d.Parent :: Instance).Name, (d.AbsolutePosition.X - o.X) / k, (d.AbsolutePosition.Y - o.Y) / k, d.AbsoluteSize.X / k, d.AbsoluteSize.Y / k, if vis then "1" else "0", sw, d.ClassName))
				n += 1
				if n % 200 == 0 then task.wait() end
			end
		end
	end
	R.Reset()
	print("MLSR|END")
end

return R
