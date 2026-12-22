--!strict
-- ViewmodelClient: what you hold in first person. A copy of your own arm and the tool, placed in front of the camera each frame. The real tool stays on your
-- character for everyone else and is hidden from you. Everything moves by code: idle sway, snip, hold-to-cut, equip, and a shake when the basket is full.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Store = require(Shared:WaitForChild("Store"))

local Viewmodel = {}

local player = Players.LocalPlayer
local Assets = ReplicatedStorage:WaitForChild("Assets")
local folder: Folder
local arm: Model? = nil
local tool: Model? = nil
local toolId = ""
local blades: { { part: BasePart, off: CFrame, sign: number } } = {}
local rest: { { part: BasePart, off: CFrame } } = {} -- every other part follows the root
local hinge = CFrame.identity
local shown = true
local equip = 0        -- 0 lowered, 1 in hand
local snipAt = -10
local shakeAt = -10
local holding = false
local lastLook = Vector3.zAxis
local swayX, swayY = 0, 0

-- Owner, Update 5: "fix placement for shears". Low in the right corner, seen from the side, blades leaning up and in, clear of the crosshair.
local HOLD = CFrame.new(1.55, -1.7, -2.8) * CFrame.Angles(math.rad(-22), math.rad(20), math.rad(32))
local TOOL_SIZE = 2.1 -- studs along its longest side, so every tool sits the same in the hand
local BOMB_SIZE = 1.15
local ARM_SIZE = 0.42
local SHOULDER = Vector3.new(2.1, -3, -0.2)

local function clearTool()
	if tool then tool:Destroy() end
	tool = nil
	table.clear(blades)
	table.clear(rest)
	toolId = ""
end

local function buildArm()
	if arm then arm:Destroy() end
	arm = nil
	local char = player.Character
	if not char then return end
	local m = Instance.new("Model")
	m.Name = "ViewArm"
	-- a Humanoid and the shirt go in first, or a cloned arm loses its clothing
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = m
	for _, c in char:GetChildren() do
		if c:IsA("Shirt") or c:IsA("BodyColors") then c:Clone().Parent = m end
	end
	for _, n in { "RightUpperArm", "RightLowerArm", "RightHand" } do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			local a = p.Archivable
			p.Archivable = true
			local c = p:Clone()
			p.Archivable = a
			c:ClearAllChildren()
			c.Anchored = true
			c.CanCollide = false
			c.CanQuery = false
			c.CanTouch = false
			c.CastShadow = false
			c.Massless = true
			c.Transparency = 0
			c.Size = c.Size * ARM_SIZE
			c.Parent = m
		end
	end
	m.Parent = folder
	arm = m
end

local function buildTool(id: string)
	clearTool()
	toolId = id
	local src = Assets.Tools:FindFirstChild(id) :: Model?
	if not src then return end
	local m = src:Clone()
	local e = m:GetExtentsSize()
	m:ScaleTo(m:GetScale() * (if id == "FluffBomb" then BOMB_SIZE else TOOL_SIZE) / math.max(e.X, e.Y, e.Z))
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
		end
	end
	local root = m.PrimaryPart or m:FindFirstChild("Root") :: BasePart
	local mark = root:FindFirstChild("Pivot") :: Attachment?
	hinge = if mark then root.CFrame:ToObjectSpace(mark.WorldCFrame) else CFrame.identity
	local sign = 1
	for _, p in m:GetChildren() do
		if p:IsA("MeshPart") and string.find(p.Name, "Blade") then
			table.insert(blades, { part = p, off = root.CFrame:ToObjectSpace(p.CFrame), sign = sign })
			sign = -sign
		elseif p:IsA("BasePart") and p ~= root then
			table.insert(rest, { part = p, off = root.CFrame:ToObjectSpace(p.CFrame) })
		end
	end
	m.Parent = folder
	tool = m
end

function Viewmodel.Snip()
	snipAt = os.clock()
end

function Viewmodel.Holding(on: boolean)
	holding = on
end

function Viewmodel.FullShake()
	shakeAt = os.clock()
end

-- cutscenes and the Barn view put it away
function Viewmodel.Show(on: boolean)
	shown = on
end

local function hideReal()
	local char = player.Character
	local held = char and char:FindFirstChildOfClass("Tool")
	if held then
		for _, d in held:GetDescendants() do
			if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end
		end
	end
end

local function step(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	hideReal()
	local slot = player:GetAttribute("Slot") or 1
	local want = if slot == 2 then "FluffBomb" else (Store.Run.tool or "RustyScissors")
	if want ~= toolId and (equip < 0.05 or toolId == "") then buildTool(want) end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local up = shown and want == toolId and hum ~= nil and hum.SeatPart == nil
	equip += ((if up then 1 else 0) - equip) * math.min(dt * 11, 1)
	-- put away all the way: lowered, it still peeked in at the bottom (owner, Update 5: riding the tractor)
	local away = not up and equip < 0.04
	local place = if away then nil else cam
	if folder.Parent ~= place then folder.Parent = place end
	local now = os.clock()
	-- the tool lags a little behind the camera
	local look = cam.CFrame.LookVector
	local right, top = cam.CFrame.RightVector, cam.CFrame.UpVector
	local delta = look - lastLook
	lastLook = look
	swayX += (math.clamp(delta:Dot(right) * 6, -0.5, 0.5) - swayX) * math.min(dt * 9, 1)
	swayY += (math.clamp(delta:Dot(top) * 6, -0.5, 0.5) - swayY) * math.min(dt * 9, 1)
	local bob = math.sin(now * 1.7) * 0.03
	local moving = hum ~= nil and hum.MoveDirection.Magnitude > 0.1
	local walk = if moving then math.sin(now * 9) * 0.07 else 0
	local since = now - snipAt
	local punch = if since < 0.16 then math.sin(since / 0.16 * math.pi) else 0
	local cutting = holding and since < 0.3
	local open = if since < 0.16 then math.sin(since / 0.16 * math.pi) * 0.62 else 0.16
	if cutting then open = math.abs(math.sin(now * 16)) * 0.5 + 0.08 end
	local shake = 0
	if now - shakeAt < 0.4 then shake = math.sin((now - shakeAt) * 50) * 0.16 * (1 - (now - shakeAt) / 0.4) end
	local cf = cam.CFrame
		* CFrame.new(-swayX * 0.6 + walk * 0.6 + shake, swayY * 0.6 + bob + math.abs(walk) * 0.5 - (1 - equip) * 2.4, -punch * 0.28)
		* HOLD * CFrame.Angles(math.rad(-punch * 14), swayX * 0.5, shake)
	if tool then
		local root = tool.PrimaryPart or tool:FindFirstChild("Root") :: BasePart
		root.CFrame = cf
		for _, b in blades do
			b.part.CFrame = cf * hinge * CFrame.Angles(0, 0, open * b.sign) * hinge:Inverse() * b.off
		end
		for _, r in rest do r.part.CFrame = cf * r.off end
	end	if arm then
		-- the arm runs from below the screen to the handles, along one straight line
		local hand = arm:FindFirstChild("RightHand") :: BasePart?
		local lower = arm:FindFirstChild("RightLowerArm") :: BasePart?
		local upper = arm:FindFirstChild("RightUpperArm") :: BasePart?
		local grip = cf.Position - cf.UpVector * 0.1
		local up = ((cam.CFrame * SHOULDER) - grip).Unit
		local function lay(p: BasePart?, from: number): number
			if not p then return from end
			p.CFrame = CFrame.lookAt(grip + up * (from + p.Size.Y / 2), grip + up * (from + p.Size.Y / 2) + up) * CFrame.Angles(math.rad(-90), 0, 0)
			return from + p.Size.Y
		end
		lay(upper, lay(lower, lay(hand, -0.05)))
	end
end
function Viewmodel.Init()
	folder = Instance.new("Folder")
	folder.Name = "ClientViewmodel"
	folder.Parent = workspace.CurrentCamera
end

function Viewmodel.Start()
	RunService:BindToRenderStep("StsViewmodel", Enum.RenderPriority.Camera.Value + 2, step)
	player.CharacterAdded:Connect(function()
		task.wait(1.2)
		buildArm()
	end)
	if player.Character then task.delay(1.2, buildArm) end
	local _ = Config
end

return Viewmodel
