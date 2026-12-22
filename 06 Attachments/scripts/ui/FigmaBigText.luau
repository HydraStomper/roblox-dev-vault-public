--!strict
-- FigmaBigText: keeps large imported labels at their Figma size on every screen.
-- Roblox caps text at 100 px (TextScaled too, even after a UIScale), so FigmaUIBuilder builds labels taller than
-- 60 design px with a fixed TextSize for a 1080p screen, a box shrunk k times and a UIScale of k, tagged
-- "FigmaBigText" with the design line height in the "FigmaLineHeight" attribute.
-- Call FigmaBigText.Watch(screenGui) once per imported ScreenGui on the client; it rescales TextSize whenever the
-- screen size changes. Without it the labels stay at their 1080p size.
local CollectionService = game:GetService("CollectionService")

local FigmaBigText = {}

local function fit(label: TextLabel, canvas: GuiObject)
	local designH = canvas:GetAttribute("FigmaFrameHeight")
	local lineH = label:GetAttribute("FigmaLineHeight")
	local scale = label:FindFirstChildOfClass("UIScale")
	if typeof(designH) ~= "number" or typeof(lineH) ~= "number" or scale == nil or canvas.AbsoluteSize.Y <= 0 then
		return
	end
	local screenScale = canvas.AbsoluteSize.Y / designH
	label.TextSize = math.min(100, lineH * screenScale / scale.Scale)
end

function FigmaBigText.Watch(screenGui: ScreenGui): RBXScriptConnection?
	local canvas = screenGui:FindFirstChild("Canvas")
	if canvas == nil or not canvas:IsA("GuiObject") then
		return nil
	end
	local function refit()
		for _, d in screenGui:GetDescendants() do
			if d:IsA("TextLabel") and CollectionService:HasTag(d, "FigmaBigText") then
				fit(d, canvas)
			end
		end
	end
	refit()
	return canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
end

return FigmaBigText
