-- PhoneProbe (EDIT TIME): shows a screen laid out at a given size in the Studio viewport, to review phone layouts.
--   require(game.ServerStorage.DevTools.PhoneProbe).Show("MatchHUDPhone", 844, 390)   .Hide()
local PhoneProbe = {}
local UI = game:GetService("StarterPlayer").StarterPlayerScripts.UI

function PhoneProbe.Hide()
	local old = game:GetService("StarterGui"):FindFirstChild("PhoneProbe")
	if old then old:Destroy() end
end

function PhoneProbe.Show(screens: { string }, w: number, h: number, topbar: Vector2?): Frame
	PhoneProbe.Hide()
	local clone = UI.Layout:Clone()
	clone.Name = "LayoutProbeCopy"
	clone.Parent = UI
	local Layout = require(clone)
	clone:Destroy()
	local root = game:GetService("StarterGui")["Medieval Last Stand UI"]
	local probe = Instance.new("ScreenGui")
	probe.Name = "PhoneProbe"
	probe.DisplayOrder = 100
	probe.IgnoreGuiInset = true
	probe.Parent = game:GetService("StarterGui")
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(w, h)
	frame.Position = UDim2.fromOffset(10, 10)
	frame.BackgroundColor3 = Color3.fromRGB(70, 110, 70)
	frame.ClipsDescendants = true
	frame.Parent = probe
	local tb = topbar or Vector2.new(120, 48)
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromOffset(tb.X, tb.Y)
	bar.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	bar.BackgroundTransparency = 0.3
	bar.ZIndex = 50
	bar.Parent = frame
	for i, name in screens do
		local sg = root[name]
		local holder = Instance.new("Frame")
		holder.Name = name
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromScale(1, 1)
		holder.ZIndex = i
		holder.Parent = frame
		for _, c in sg:GetChildren() do
			if c:IsA("GuiObject") then
				local copy = c:Clone()
				copy.Parent = holder
			end
		end
		local canvas = holder:FindFirstChild("Canvas")
		task.wait()
		if canvas then
			local avoid = if sg.ScreenInsets == Enum.ScreenInsets.DeviceSafeInsets or name == "Popups" then { Rect.new(0, 0, tb.X, tb.Y) } else nil
			Layout.Apply(canvas, avoid)
		end
	end
	return frame
end

return PhoneProbe
