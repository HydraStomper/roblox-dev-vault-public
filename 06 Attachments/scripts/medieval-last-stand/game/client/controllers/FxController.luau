--!strict
-- FxController (CLIENT): shows what the server reports. Hit sparks, block sparks, knockout bursts,
-- reactions on your own character, and the zone visuals (warning tint, closed tint, zone walls).
-- Your own hits ("Dealt"): damage numbers, a white flash on the target, hit-stop and a camera tap.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local MapInfo = require(Shared:WaitForChild("MapInfo"))
local Kit = ReplicatedStorage:WaitForChild("WeaponKit")
local WeaponVFX = require(Kit:WaitForChild("WeaponVFX"))
local GameVFX = require(Kit:WaitForChild("GameVFX"))
local RigController = require(script.Parent.RigController)
local CameraController = require(script.Parent.CameraController)
local SoundController = require(script.Parent.SoundController)

local FxController = {}

local player = Players.LocalPlayer
local WARNING_COLOR = Color3.fromRGB(255, 150, 60)
local CLOSED_COLOR = Color3.fromRGB(120, 60, 235)
local SAFE_COLOR = Color3.fromRGB(255, 215, 90)

local match: Instance
local zoneFolder: Folder
local visuals: { [string]: { any } } = {}

local function clear(key: string)
	local items = visuals[key]
	if not items then return end
	visuals[key] = nil
	for _, item in items do
		if typeof(item) == "thread" then
			pcall(task.cancel, item)
		elseif typeof(item) == "Instance" then
			item:Destroy()
		else
			item:Destroy() -- a GameVFX handle
		end
	end
end

local function flat(name: string, size: Vector3, cframe: CFrame, color: Color3, transparency: number, round: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Transparency = transparency
	if round then p.Shape = Enum.PartType.Cylinder end
	p.Size = size
	p.CFrame = cframe
	p.Parent = zoneFolder
	return p
end

local function showQuadrant(quadrant: string, state: string)
	clear(quadrant)
	if state ~= "Warning" and state ~= "Closed" then return end
	local half = MapInfo.Half()
	local center = MapInfo.QuadrantCenter(quadrant)
	local items: { any } = {}
	visuals[quadrant] = items
	if state == "Warning" then
		table.insert(items, flat("ZoneWarning", Vector3.new(half, 0.4, half), CFrame.new(center + Vector3.new(0, 0.5, 0)), WARNING_COLOR, 0.6))
		table.insert(items, task.spawn(function()
			while true do
				GameVFX.ZoneWarning(center, 45, WARNING_COLOR)
				task.wait(2.5)
			end
		end))
		return
	end
	table.insert(items, flat("ZoneClosed", Vector3.new(half, 0.4, half), CFrame.new(center + Vector3.new(0, 0.5, 0)), CLOSED_COLOR, 0.35))
	-- glowing walls along the two roads that border this quadrant
	local origin, radius = MapInfo.Origin(), MapInfo.CenterRadius()
	local sign = MapInfo.Signs[quadrant]
	local length = half - radius
	local middle = radius + length / 2
	table.insert(items, GameVFX.ZoneWall(CFrame.new(origin + Vector3.new(0, 14, sign.Y * middle)) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(length, 28, 1), CLOSED_COLOR))
	table.insert(items, GameVFX.ZoneWall(CFrame.new(origin + Vector3.new(sign.X * middle, 14, 0)), Vector3.new(length, 28, 1), CLOSED_COLOR))
end

local function showCenter()
	clear("Center")
	local safe = (match:GetAttribute("SafeRadius") :: number?) or MapInfo.CenterRadius()
	local radius = MapInfo.CenterRadius()
	if safe >= radius then return end
	local origin = MapInfo.Origin()
	local upright = CFrame.Angles(0, 0, math.rad(90))
	visuals.Center = {
		flat("PlazaClosed", Vector3.new(0.3, radius * 2, radius * 2), CFrame.new(origin + Vector3.new(0, 0.55, 0)) * upright, CLOSED_COLOR, 0.35, true),
		flat("SafeSpot", Vector3.new(0.3, safe * 2, safe * 2), CFrame.new(origin + Vector3.new(0, 0.75, 0)) * upright, SAFE_COLOR, 0.2, true),
	}
end

------------------------------------------------------------------------------------------------
-- Your hits (Fx "Dealt", sent only to the hitter, 2026-11-20): every hit you land pays off at once.
--   a number pops out of the target (bigger and warmer for bigger hits, a red "KO!" for a knockout), the target
--   flashes white, your own swing freezes for a few frames (hit-stop), the camera taps, and a knockout rings a bell.
------------------------------------------------------------------------------------------------
local TweenService = game:GetService("TweenService")
local HIT_FONT = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Heavy)
local HIT_COLORS = {
	{ 0, Color3.fromRGB(255, 255, 255) },
	{ 18, Color3.fromRGB(246, 220, 156) },
	{ 30, Color3.fromRGB(243, 199, 90) },
	{ 45, Color3.fromRGB(255, 150, 80) },
}

local function popNumber(head: BasePart, text: string, color: Color3, size: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "HitNumber"
	gui.Adornee = head
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(3.2 * size, 1.6 * size)
	gui.StudsOffsetWorldSpace = Vector3.new((math.random() - 0.5) * 1.6, 1.6 + math.random() * 0.4, 0)
	gui.MaxDistance = 120
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = HIT_FONT -- the design heading font (Figma GameFeedback, 2026-11-21)
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3.5
	stroke.Color = Color3.fromRGB(26, 19, 12)
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = label
	gui.Parent = player:WaitForChild("PlayerGui")
	-- pop in with an overshoot, hold, float up and fade
	TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 }):Play()
	task.delay(0.16, function()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
	end)
	task.delay(0.35, function()
		local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(gui, info, { StudsOffsetWorldSpace = gui.StudsOffsetWorldSpace + Vector3.new(0, 1.4, 0) }):Play()
		TweenService:Create(label, info, { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, info, { Transparency = 1 }):Play()
	end)
	task.delay(0.85, function() gui:Destroy() end)
end

local function flash(model: Model)
	local h = Instance.new("Highlight")
	h.Name = "HitFlash"
	h.FillColor = Color3.new(1, 1, 1)
	h.FillTransparency = 0.25
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	TweenService:Create(h, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { FillTransparency = 1 }):Play()
	task.delay(0.18, function() h:Destroy() end)
end

-- freeze your own action animations for a moment, then let them go on at their own speed
local frozen = false
local function hitStop(seconds: number)
	if frozen then return end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	local held = {}
	for _, track in animator:GetPlayingAnimationTracks() do
		if track.Priority.Value >= Enum.AnimationPriority.Action.Value then
			table.insert(held, { track, track.Speed })
			track:AdjustSpeed(0.03)
		end
	end
	if #held == 0 then return end
	frozen = true
	task.delay(seconds, function()
		for _, h in held do
			if h[1].IsPlaying then h[1]:AdjustSpeed(h[2]) end
		end
		frozen = false
	end)
end

local function dealt(model: Instance?, amount: number, knocked: boolean)
	if not (model and model:IsA("Model")) then return end
	local head = model:FindFirstChild("Head")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not (head and head:IsA("BasePart")) then return end
	local color = HIT_COLORS[1][2]
	for _, c in HIT_COLORS do
		if amount >= c[1] then color = c[2] end
	end
	local size = math.clamp(0.8 + amount / 60, 0.8, 1.4)
	if knocked then
		popNumber(head, "KO!", Color3.fromRGB(255, 90, 74), 1.7) -- the design's red KO!
		SoundController.Play("Go", 1.15)
		CameraController.Recoil(1.6)
	else
		popNumber(head, tostring(math.max(1, math.floor(amount + 0.5))), color, size)
		CameraController.Recoil(0.45)
	end
	flash(model)
	-- hit-stop only for close (melee) hits: arrows land far away after the bow already moved on
	local mine = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if mine and mine:IsA("BasePart") and root and root:IsA("BasePart") and (mine.Position - root.Position).Magnitude < 14 then
		hitStop(if knocked or amount >= 30 then 0.09 else 0.055)
	end
end

function FxController.Init()
	match = ReplicatedStorage:WaitForChild("Match")
	local folder = Instance.new("Folder")
	folder.Name = "ZoneFX"
	folder.Parent = workspace
	zoneFolder = folder
end

function FxController.Start()
	Remotes.Get("Fx").OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any)
		if kind == "Hit" then
			WeaponVFX.Hit(a, b, c, d)
		elseif kind == "Block" then
			WeaponVFX.Block(a, b)
		elseif kind == "Death" then
			GameVFX.DeathBurst(a)
		elseif kind == "React" then
			if a == player.Character then RigController.React(b) end
		elseif kind == "Heal" then
			if typeof(a) == "Instance" then
				if b == "Potion" then GameVFX.PotionSparkle(a) end
				GameVFX.HealGlow(a, 1.2)
			end
		elseif kind == "Dealt" then
			dealt(a, b, c == true)
		elseif kind == "CrateOpen" then
			GameVFX.CrateOpen(a, "Common")
		end
	end)

	for _, quadrant in MapInfo.Quadrants do
		local attribute = "Zone_" .. quadrant
		match:GetAttributeChangedSignal(attribute):Connect(function()
			showQuadrant(quadrant, (match:GetAttribute(attribute) :: string?) or "Open")
		end)
		showQuadrant(quadrant, (match:GetAttribute(attribute) :: string?) or "Open")
	end
	match:GetAttributeChangedSignal("SafeRadius"):Connect(showCenter)
	showCenter()
end

return FxController
