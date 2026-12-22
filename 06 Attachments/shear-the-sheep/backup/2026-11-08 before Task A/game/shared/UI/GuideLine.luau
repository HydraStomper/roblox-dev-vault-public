--!strict
-- GuideLine: the floor arrow. Glowing chevrons on the ground (owner, Update 4: plain yellow, no outline) in a straight line from the player to a goal
-- (owner, Update 5: "make the arrows linear"), sliding toward it, and a pin over the goal. Each chevron points at the goal and lies flat on the slope under
-- it. The run and the lobby both use it. Set(nil) hides it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local IconMap = require(Shared:WaitForChild("IconMap"))

local GuideLine = {}

local player = Players.LocalPlayer
local COUNT = 12
local GAP = 6 -- studs between chevrons
local START = 5 -- the first chevron sits this far ahead of the player
local SPEED = 7 -- studs a second the chevrons slide
local ARM_LEN, ARM_W = 3.2, 0.7
local YELLOW = Color3.fromRGB(255, 234, 0)
local chevrons: { { a: Part, b: Part } } = {}
local goal: Vector3? = nil
local lift = 8
local rayParams = RaycastParams.new()
local pinPart: Part
local pinGui: BillboardGui
local pinImage: ImageLabel

local route: { Vector3 } = {} -- the player, then the goal

function GuideLine.Set(at: Vector3?, height: number?)
	goal = at
	lift = height or 8
end

local function hide()
	for _, c in chevrons do
		c.a.Transparency = 1
		c.b.Transparency = 1
	end
end

-- the line to draw this frame: from the player, on through the route points after the one nearest them
local line: { Vector3 } = {}
local function lineFrom(me: Vector3): number
	table.clear(line)
	local pts = route
	if #pts < 2 then return 0 end
	local first, best = 1, math.huge
	for i = 1, #pts - 1 do
		local d = (Vector3.new(pts[i].X, 0, pts[i].Z) - Vector3.new(me.X, 0, me.Z)).Magnitude
		if d < best then first, best = i, d end
	end
	table.insert(line, me)
	for i = first + 1, #pts do table.insert(line, pts[i]) end
	local total = 0
	for i = 2, #line do total += Vector3.new(line[i].X - line[i - 1].X, 0, line[i].Z - line[i - 1].Z).Magnitude end
	return total
end

-- a point k studs along the line, and the way forward there
local function along(k: number): (Vector3?, Vector3?)
	local left = k
	for i = 2, #line do
		local a, b = line[i - 1], line[i]
		local seg = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local len = seg.Magnitude
		if len > 0.01 then
			if left <= len then return a + (b - a) * (left / len), seg.Unit end
			left -= len
		end
	end
	return nil, nil
end

local function draw()
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not goal or not r then
		hide()
		pinGui.Enabled = false
		return
	end
	local me = r.Position
	route = { me, goal }
	local len = lineFrom(me)
	local t = (os.clock() * SPEED) % GAP
	for i, c in chevrons do
		local k = START + (i - 1) * GAP + t
		local at, dir = nil, nil
		if k < len - 4 then at, dir = along(k) end
		if not at or not dir then
			c.a.Transparency = 1
			c.b.Transparency = 1
		else
			local hit = workspace:Raycast(at + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), rayParams)
			local spot = if hit then hit.Position + hit.Normal * 0.12 else at - Vector3.new(0, 2.8, 0)
			local up = if hit and hit.Normal.Y > 0.5 then hit.Normal else Vector3.yAxis
			local fwd = (dir - up * dir:Dot(up)).Unit
			-- the tip points along the path: the arms run back from it at 45 degrees, like >
			local base = CFrame.fromMatrix(spot, fwd:Cross(up), up, -fwd)
			c.a.CFrame = base * CFrame.Angles(0, math.rad(45), 0) * CFrame.new(0, 0, ARM_LEN / 2 - ARM_W / 2)
			c.b.CFrame = base * CFrame.Angles(0, math.rad(-45), 0) * CFrame.new(0, 0, ARM_LEN / 2 - ARM_W / 2)
			-- each fades in at the start of the line and out at its end
			local edge = math.min((k - START) / 5, (COUNT * GAP + START - k) / 7, (len - 4 - k) / 5, 1)
			local tr = 1 - math.clamp(edge, 0, 1) * 0.95
			c.a.Transparency = tr
			c.b.Transparency = tr
		end
	end
	pinGui.Enabled = (goal - me).Magnitude > 26 -- up close the chevrons are enough
	pinPart.CFrame = CFrame.new(goal + Vector3.new(0, lift + math.sin(os.clock() * 5) * 1.2, 0))
end

local function arm(folder: Instance): Part
	local p = Instance.new("Part")
	p.Name = "Arm"
	p.Size = Vector3.new(ARM_W, 0.12, ARM_LEN)
	p.Material = Enum.Material.Neon
	p.Color = YELLOW
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Parent = folder
	return p
end

function GuideLine.Start(ground: { Instance })
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = ground
	local folder = Instance.new("Folder")
	folder.Name = "ClientGuide"
	folder.Parent = workspace
	for i = 1, COUNT do
		chevrons[i] = { a = arm(folder), b = arm(folder) }
	end
	pinPart = Instance.new("Part")
	pinPart.Name = "Pin"
	pinPart.Size = Vector3.one
	pinPart.Transparency = 1
	pinPart.Anchored = true
	pinPart.CanCollide = false
	pinPart.CanQuery = false
	pinPart.CanTouch = false
	pinPart.Parent = folder
	pinGui = Instance.new("BillboardGui")
	pinGui.Size = UDim2.fromScale(6, 6)
	pinGui.AlwaysOnTop = true
	pinGui.LightInfluence = 0
	pinGui.Enabled = false
	pinGui.Adornee = pinPart
	pinGui.Parent = pinPart
	pinImage = Instance.new("ImageLabel")
	pinImage.BackgroundTransparency = 1
	pinImage.Size = UDim2.fromScale(1, 1)
	pinImage.Image = IconMap.LocationPin or ""
	pinImage.Parent = pinGui
	RunService.Heartbeat:Connect(draw)
end

return GuideLine
