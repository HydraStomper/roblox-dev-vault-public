--!strict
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