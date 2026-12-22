--!strict
-- GuideController (CLIENT, 2026-11-20): "where do I go?" for kids. While you stand in a zone that is closing or
-- closed (or outside the final circle), a big yellow arrow around the middle of the screen points to the safe
-- middle of the map, with "RUN THIS WAY!" under it. It pulses so it is impossible to miss, and it goes away the
-- moment you are safe. (Found in the child playtest: "LEAVE THE ZONE!" said what, never where.)
-- (2026-11-20) What will I open? When an "E" prompt shows for a crate, a drop or an armory weapon, that one thing
-- glows gold (through walls and leaves too) and pulses, so a kid always knows which crate the E is for.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapInfo = require(Shared:WaitForChild("MapInfo"))

local GuideController = {}

local player = Players.LocalPlayer
-- (2026-11-21) the design's colours (Figma GameFeedback): a gold arrow with a dark outline, the words on a crimson plate
local YELLOW = Color3.fromRGB(246, 220, 156)
local GOLD_LOW = Color3.fromRGB(217, 162, 58)
local OUTLINE = Color3.fromRGB(26, 19, 12)
local Style = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Style"))
local function goldFill(f: Frame)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(YELLOW, GOLD_LOW)
	g.Parent = f
end

local gui: ScreenGui
local pivot: Frame -- rotates around the middle of the screen
local label: TextLabel

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "ZoneGuide"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 6
	g.Enabled = false
	-- a square in the middle of the screen; the arrow sits near its top edge, so turning it aims the arrow
	local p = Instance.new("Frame")
	p.Name = "Pivot"
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Position = UDim2.fromScale(0.5, 0.5)
	p.Size = UDim2.fromScale(0.5, 0.5)
	p.BackgroundTransparency = 1
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = p
	p.Parent = g
	local arrow = Instance.new("Frame")
	arrow.Name = "Arrow"
	arrow.AnchorPoint = Vector2.new(0.5, 0)
	arrow.Position = UDim2.fromScale(0.5, 0)
	arrow.Size = UDim2.fromScale(0.28, 0.38)
	arrow.BackgroundTransparency = 1
	arrow.Parent = p
	-- the head: a square turned 45 degrees, the shaft below it
	local head = Instance.new("Frame")
	head.AnchorPoint = Vector2.new(0.5, 0.5)
	head.Position = UDim2.fromScale(0.5, 0.32)
	head.Size = UDim2.fromScale(0.62, 0.62)
	head.Rotation = 45
	head.BackgroundColor3 = YELLOW
	goldFill(head)
	head.Parent = arrow
	local hr = Instance.new("UIAspectRatioConstraint")
	hr.Parent = head
	local hs = Instance.new("UIStroke")
	hs.Thickness = 4
	hs.Color = OUTLINE
	hs.Parent = head
	local hc = Instance.new("UICorner")
	hc.CornerRadius = UDim.new(0.18, 0)
	hc.Parent = head
	local shaft = Instance.new("Frame")
	shaft.AnchorPoint = Vector2.new(0.5, 0)
	shaft.Position = UDim2.fromScale(0.5, 0.4)
	shaft.Size = UDim2.fromScale(0.34, 0.6)
	shaft.BackgroundColor3 = YELLOW
	goldFill(shaft)
	shaft.ZIndex = 2
	shaft.Parent = arrow
	local ss = Instance.new("UIStroke")
	ss.Thickness = 4
	ss.Color = OUTLINE
	ss.Parent = shaft
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0.25, 0)
	sc.Parent = shaft
	local scale = Instance.new("UIScale")
	scale.Parent = arrow
	local t = Instance.new("TextLabel")
	t.Name = "RunText"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.74)
	t.Size = UDim2.fromScale(0.5, 0.07)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Text = "RUN THIS WAY!"
	t.TextColor3 = YELLOW
	Style.Text(t, true, 2)
	t.Parent = g
	-- the crimson plate behind the words (copied from an imported screen once they exist)
	task.defer(function()
		local plate = Style.Plate("Crimson")
		for _ = 1, 30 do
			if plate then break end
			task.wait(0.5)
			plate = Style.Plate("Crimson")
		end
		if not plate then return end
		plate.Name = "RunPlate"
		plate.Position = t.Position
		plate.Size = UDim2.fromScale(t.Size.X.Scale * 1.1, t.Size.Y.Scale * 1.45)
		plate.ZIndex = 0
		t.ZIndex = 2
		plate.Parent = t.Parent
	end)
	g.Parent = player:WaitForChild("PlayerGui")
	gui, pivot, label = g, p, t
end

-- Is where you stand dangerous right now? (Warning or Closed quadrant, or outside the final circle.)
local function inDanger(match: Instance, position: Vector3): boolean
	-- sudden death: everywhere hurts, there is nowhere to run to
	if match:GetAttribute("Sudden") == true then return false end
	local zone, distance = MapInfo.ZoneAt(position)
	if zone ~= "Center" then
		local state = match:GetAttribute("Zone_" .. zone)
		if state == "Warning" or state == "Closed" then return true end
	end
	-- the final circle: every quadrant closed and you are outside the safe radius
	local allClosed = true
	for _, q in MapInfo.Quadrants do
		if match:GetAttribute("Zone_" .. q) ~= "Closed" then allClosed = false end
	end
	local safe = match:GetAttribute("SafeRadius")
	return allClosed and type(safe) == "number" and distance > safe
end

local glow: Highlight? = nil
local function targetOf(prompt: ProximityPrompt): Instance?
	local p = prompt.Parent
	if not p then return nil end
	local model = p:FindFirstAncestorOfClass("Model")
	local map = workspace:FindFirstChild("Map")
	-- the crate's own model (not the whole map), or the part itself
	if model and model ~= map and model.Parent ~= map then return model end
	return p
end
local function highlight(prompt: ProximityPrompt)
	if glow then glow:Destroy() end
	local target = targetOf(prompt)
	if not target then return end
	local h = Instance.new("Highlight")
	h.Name = "OpenThis"
	h.FillColor = Color3.fromRGB(255, 214, 70)
	h.OutlineColor = Color3.fromRGB(255, 250, 220)
	h.FillTransparency = 0.55
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Adornee = target
	h.Parent = target
	glow = h
	local t = TweenService:Create(h, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { FillTransparency = 0.85 })
	t:Play()
	prompt.AncestryChanged:Once(function()
		if glow == h then glow = nil end
		h:Destroy()
	end)
end

function GuideController.Start()
	build()
	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		if prompt.KeyboardKeyCode == Enum.KeyCode.E then highlight(prompt) end
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		if glow and glow.Parent == targetOf(prompt) then
			glow:Destroy()
			glow = nil
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function()
		if glow then
			glow:Destroy()
			glow = nil
		end
	end)
	local match = ReplicatedStorage:WaitForChild("Match")
	local clock = 0
	RunService.RenderStepped:Connect(function(dt: number)
		clock += dt
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local show = false
		if root and root:IsA("BasePart") and player:GetAttribute("InMatch") == true and match:GetAttribute("State") == "Playing" then
			show = inDanger(match, root.Position)
			if show then
				local camera = workspace.CurrentCamera
				local toward = MapInfo.Origin() - root.Position
				local d = camera.CFrame:VectorToObjectSpace(toward * Vector3.new(1, 0, 1))
				pivot.Rotation = math.deg(math.atan2(d.X, -d.Z))
				local s = 1 + 0.1 * math.sin(clock * 9)
				local arrowScale = pivot:FindFirstChild("Arrow") and (pivot :: any).Arrow:FindFirstChildOfClass("UIScale")
				if arrowScale then arrowScale.Scale = s end
				label.Rotation = math.sin(clock * 9) * 3
			end
		end
		if gui.Enabled ~= show then gui.Enabled = show end
	end)
end

return GuideController
