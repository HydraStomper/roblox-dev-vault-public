--!strict
-- UIScreenFit: keeps the imported Medieval Last Stand screens right on every screen size.
--   Layout       (2026-11-21) the Canvas fills the screen; UI.Layout places every item and group (each item has its
--                own aspect constraint), and keeps the HUDs' top items clear of Roblox's top-bar buttons
--   FigmaSlice   window borders are 9-slice pictures; SliceScale is in screen pixels, so it follows the Canvas height
--   FigmaBigText labels over 60 design px have a fixed TextSize (Roblox caps text at 100 px); it follows the Canvas too
--   FigmaScroll  scroll lists keep cell size, gaps and padding in design px (attributes CellW, CellH, GapX, GapY, Pad)
-- FigmaSlice and FigmaBigText are set by FigmaUIBuilder (vault 06 Attachments/scripts/ui/FigmaUIBuilder.luau),
-- FigmaScroll by MLSUIFixups (vault 06 Attachments/medieval-last-stand/ui/studio/MLSUIFixups.luau).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")

local Layout = require(script.Parent:WaitForChild("UI"):WaitForChild("Layout"))
local HUD = { LobbyHUD = true, MatchHUD = true, MatchHUDPhone = true, Spectate = true, Countdown = true }

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local DESIGN_H = 1080

local function fitScreen(sg: ScreenGui)
	local canvas = sg:FindFirstChild("Canvas")
	if not (canvas and canvas:IsA("GuiObject")) then
		return
	end
	-- Boxes the top items must stay out of, in Canvas pixels: Roblox's top-bar buttons left and right of the free
	-- top-bar space (HUDs and the notifications), and for the notifications also the HUD's own top items on screen
	-- (on a small phone the match status bar moves down below the top bar)
	local function coreButtons(): { Rect }?
		if not HUD[sg.Name] and sg.Name ~= "Popups" then return nil end
		local list: { Rect } = {}
		local inset = GuiService.TopbarInset
		-- TopbarInset is in screen pixels; AbsolutePosition is measured from under the top bar (GetGuiInset)
		local at = canvas.AbsolutePosition + GuiService:GetGuiInset()
		if inset.Max.Y > 0 then
			local screenW = canvas.AbsoluteSize.X + at.X
			table.insert(list, Rect.new(-at.X, -at.Y, inset.Min.X - at.X, inset.Max.Y - at.Y))
			table.insert(list, Rect.new(inset.Max.X - at.X, -at.Y, screenW + 50, inset.Max.Y - at.Y))
		end
		if sg.Name == "Popups" then
			for name in HUD do
				local other = playerGui:FindFirstChild(name)
				local oc = other and other:FindFirstChild("Canvas")
				if not (other and other:IsA("ScreenGui") and other.Enabled and oc) then continue end
				for _, o in oc:GetChildren() do
					local a = o:GetAttribute("GroupAnchor")
					if o:IsA("GuiObject") and o.Visible and typeof(a) == "Vector2" and a.Y == 0 and not o:GetAttribute("ShadowFor") then
						local p = o.AbsolutePosition - canvas.AbsolutePosition
						table.insert(list, Rect.new(p.X, p.Y, p.X + o.AbsoluteSize.X, p.Y + o.AbsoluteSize.Y))
					end
				end
			end
		end
		return list
	end
	local function refit()
		-- one scale for the whole screen: the items keep their shape (k = the smaller of width and height)
		local k = Layout.Apply(canvas, coreButtons())
		if k <= 0 then
			return
		end
		for _, d in sg:GetDescendants() do
			if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and CollectionService:HasTag(d, "FigmaSlice") then
				d.SliceScale = ((d:GetAttribute("SliceScaleDesign") :: number?) or 1) * k
			elseif d:IsA("TextLabel") and CollectionService:HasTag(d, "FigmaBigText") then
				local lineH = d:GetAttribute("FigmaLineHeight") :: number?
				local scale = d:FindFirstChildOfClass("UIScale")
				if lineH and scale then
					d.TextSize = math.min(100, lineH * k / ((scale:GetAttribute("Base") :: number?) or scale.Scale))
				end
			elseif d:IsA("ScrollingFrame") and CollectionService:HasTag(d, "FigmaScroll") then
				local function px(name: string): number
					-- whole pixels, rounded (the layout floors otherwise, and the error adds up along a row)
					return math.round(((d:GetAttribute(name) :: number?) or 0) * k)
				end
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
				d.ScrollBarThickness = math.max(4, math.floor(6 * k + 0.5))
			end
		end
	end
	refit()
	canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(refit)
	-- the notifications look at the HUD each time they show
	if sg.Name == "Popups" then sg:GetPropertyChangedSignal("Enabled"):Connect(refit) end
	-- items added by code (the lobby's DAILY and WATCH buttons) get placed too
	canvas.ChildAdded:Connect(function(c)
		if c:GetAttribute("DesignRect") then task.defer(refit) end
	end)
end

-- Screens may sit in the "Medieval Last Stand UI" folder or (after UI/Screens lifts them out) right in PlayerGui.
local function consider(sg: Instance)
	if sg:IsA("ScreenGui") and sg:FindFirstChild("Canvas") and not sg:GetAttribute("Fitted") then
		sg:SetAttribute("Fitted", true)
		fitScreen(sg)
	end
end
for _, d in playerGui:GetDescendants() do
	consider(d)
end
playerGui.DescendantAdded:Connect(consider)
