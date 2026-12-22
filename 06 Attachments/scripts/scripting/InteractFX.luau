--!strict
-- InteractFX (CLIENT): make builds feel interactable. Highlight fade for hover/proximity and a squash-bounce on use.
local TweenService = game:GetService("TweenService")

local InteractFX = {}

-- Create a Highlight on target (Model/BasePart) that starts invisible. Returns it.
function InteractFX.MakeHighlight(target: Instance, color: Color3?): Highlight
	local h = Instance.new("Highlight")
	h.Name = "InteractHighlight"
	h.Adornee = target
	h.FillColor = color or Color3.new(1, 1, 1)
	h.OutlineColor = color or Color3.new(1, 1, 1)
	h.FillTransparency = 1
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = target
	return h
end

function InteractFX.SetHighlight(h: Highlight, shown: boolean)
	TweenService:Create(h, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
		FillTransparency = if shown then 0.75 else 1,
		OutlineTransparency = if shown then 0 else 1,
	}):Play()
end

-- Wire a ProximityPrompt so its parent object highlights while the prompt is shown. Returns a cleanup function.
function InteractFX.BindPrompt(prompt: ProximityPrompt, target: Instance, color: Color3?): () -> ()
	local h = InteractFX.MakeHighlight(target, color)
	local a = prompt.PromptShown:Connect(function() InteractFX.SetHighlight(h, true) end)
	local b = prompt.PromptHidden:Connect(function() InteractFX.SetHighlight(h, false) end)
	return function() a:Disconnect() b:Disconnect() h:Destroy() end
end

-- Squash then overshoot then settle. Works on BasePart (Size) and Model (ScaleTo).
function InteractFX.Squash(target: Instance, strength: number?)
	local s = strength or 0.1
	if target:IsA("BasePart") then
		local original = target.Size
		TweenService:Create(target, TweenInfo.new(0.06, Enum.EasingStyle.Quad), { Size = original * (1 - s) }):Play()
		task.delay(0.06, function()
			TweenService:Create(target, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = original }):Play()
		end)
	elseif target:IsA("Model") then
		local model = target
		local base = model:GetScale()
		local v = Instance.new("NumberValue")
		v.Value = base
		local conn = v.Changed:Connect(function(x) model:ScaleTo(x) end)
		local t1 = TweenService:Create(v, TweenInfo.new(0.06, Enum.EasingStyle.Quad), { Value = base * (1 - s) })
		local t2 = TweenService:Create(v, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = base })
		t1.Completed:Once(function() t2:Play() end)
		t2.Completed:Once(function() conn:Disconnect() v:Destroy() end)
		t1:Play()
	end
end

return InteractFX
