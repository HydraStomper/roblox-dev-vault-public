--!strict
-- Scene: lobby only (owner, 2026-11-09). Classes and the Cosmetic Shop take you to their own place, like Make a Burger's staff room:
-- the screen swishes black, the camera is now at a stage in the sky (workspace.Showroom), the screen opens on it and the window pops up.
-- Leaving swishes back. Your character stays on the pad, so walking off afterwards works as usual.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Kit = require(script.Parent.Kit)

local Scene = {}

local player = Players.LocalPlayer
local current: string? = nil
local busy = false
local cover: Frame? = nil
local avatar: Model? = nil
local avatarBase: CFrame? = nil
local avatarAngle = 0
local spinToken = 0
local shakePower, shakeUntil, shakeLength = 0, 0, 1
local spinConn: RBXScriptConnection? = nil
local onLeave: (() -> ())? = nil

local STAGES = { Classes = "ClassStage", CosmeticShop = "ShopStage" }

-- your character waits on the pad while you are on a stage (this game has no PlayerModule to switch off, so walking and jumping pause)
local saved: { walk: number, jump: number, power: number }? = nil
local function controls(on: boolean)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if not on then
		saved = { walk = hum.WalkSpeed, jump = hum.JumpHeight, power = hum.JumpPower }
		hum.WalkSpeed = 0
		hum.JumpHeight = 0
		hum.JumpPower = 0
	elseif saved then
		hum.WalkSpeed = saved.walk
		hum.JumpHeight = saved.jump
		hum.JumpPower = saved.power
		saved = nil
	end
end

-- the black swish: a wide slanted bar sweeps in from the left, holds, and sweeps out to the right
local function swishGui(): Frame
	if cover and cover.Parent then return cover :: Frame end
	local g = Instance.new("ScreenGui")
	g.Name = "Swish"
	g.IgnoreGuiInset = true
	g.DisplayOrder = 200
	g.ResetOnSpawn = false
	g.Parent = player:WaitForChild("PlayerGui")
	local f = Instance.new("Frame")
	f.Name = "Bar"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromScale(2.6, 3)
	f.Rotation = 14
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.Position = UDim2.fromScale(-1.6, 0.5)
	f.Parent = g
	cover = f
	return f
end

local function swish(middle: () -> ())
	local f = swishGui()
	f.Position = UDim2.fromScale(-1.6, 0.5)
	local inn = TweenService:Create(f, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5, 0.5) })
	inn:Play()
	inn.Completed:Wait()
	middle()
	task.wait(0.15)
	local out = TweenService:Create(f, TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(2.6, 0.5) })
	out:Play()
	out.Completed:Wait()
end

local function stage(name: string): Model?
	local room = workspace:FindFirstChild("Showroom")
	return room and room:FindFirstChild(STAGES[name] or "") :: Model?
end

-- Your own farmer on the podium, playing their idle. Made again when your class (and so your hat) changes.
function Scene.ShowAvatar()
	if avatar then
		avatar:Destroy()
		avatar = nil
	end
	local st = stage("Classes")
	local pod = st and st:FindFirstChild("Podium")
	local spot = pod and pod:FindFirstChild("Stand") :: Attachment?
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not spot or not char or not hum then return end
	char.Archivable = true
	local c = char:Clone()
	char.Archivable = false
	for _, d in c:GetDescendants() do
		if d:IsA("LuaSourceContainer") and d.Name ~= "Animate" then d:Destroy() end
		if d:IsA("BillboardGui") then d:Destroy() end
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	local animate = c:FindFirstChild("Animate")
	if animate then animate:Destroy() end
	local h = c:FindFirstChildOfClass("Humanoid") :: Humanoid
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local root = c:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	local stand = spot.WorldPosition
	local cam = st and st:FindFirstChild("Camera") :: BasePart?
	local face = if cam then Vector3.new(cam.Position.X, stand.Y, cam.Position.Z) else stand + Vector3.new(0, 0, 1)
	local lift = h.HipHeight + root.Size.Y / 2
	avatarBase = CFrame.lookAt(stand + Vector3.new(0, lift, 0), face + Vector3.new(0, lift, 0))
	avatarAngle = 0
	spinToken += 1
	c:PivotTo(avatarBase :: CFrame)
	c.Name = "PodiumFarmer"
	c.Parent = st
	-- the idle the real character uses
	local src = char:FindFirstChild("Animate")
	local idle = src and src:FindFirstChild("idle")
	local anim = idle and idle:FindFirstChildOfClass("Animation")
	local animator = h:FindFirstChildOfClass("Animator")
	if anim and animator then
		local track = animator:LoadAnimation(anim)
		track.Looped = true
		track:Play()
	end
	avatar = c
end

function Scene.Current(): string?
	return current
end

-- ---- the class spin's show on the stage (owner, 2026-11-09: "make the classes spinning animation cool")
-- The farmer turns faster and faster while the spin rolls, then slows and stops facing you.
function Scene.SpinAvatar(on: boolean)
	spinToken += 1
	local mine = spinToken
	local a = avatar
	if not a or not avatarBase then return end
	local base = avatarBase :: CFrame
	task.spawn(function()
		if on then
			local speed = 0
			while mine == spinToken and avatar == a do
				local dt = RunService.RenderStepped:Wait()
				speed = math.min(speed + dt * 30, 18)
				avatarAngle += speed * dt
				a:PivotTo(base * CFrame.Angles(0, avatarAngle, 0))
			end
		else
			local from = avatarAngle
			local to = (math.floor(from / (2 * math.pi)) + 2) * 2 * math.pi
			local t0 = os.clock()
			local len = 0.9
			while mine == spinToken and avatar == a do
				RunService.RenderStepped:Wait()
				local k = math.min((os.clock() - t0) / len, 1)
				avatarAngle = from + (to - from) * (1 - (1 - k) ^ 3)
				a:PivotTo(base * CFrame.Angles(0, avatarAngle, 0))
				if k >= 1 then break end
			end
			avatarAngle = 0
		end
	end)
end

-- A burst of sparkles and a column of light on the podium in the class's colour. big: more of it, for Epic and Legendary.
function Scene.Burst(color: Color3, big: boolean)
	local st = stage("Classes")
	local pod = st and st:FindFirstChild("Podium")
	local spot = pod and pod:FindFirstChild("Stand") :: Attachment?
	if not st or not spot then return end
	local at = spot.WorldPosition
	local holder = Instance.new("Part")
	holder.Name = "Burst"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.Transparency = 1
	holder.Size = Vector3.new(1, 1, 1)
	holder.CFrame = CFrame.new(at + Vector3.new(0, 3, 0))
	holder.Parent = st
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, if big then 1.1 else 0.8), NumberSequenceKeypoint.new(1, 0) })
	pe.Speed = NumberRange.new(10, if big then 22 else 15)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(0.6, 1.3)
	pe.Drag = 3
	pe.Acceleration = Vector3.new(0, -6, 0)
	pe.Rate = 0
	pe.Parent = holder
	pe:Emit(if big then 110 else 45)
	local beam = Instance.new("Part")
	beam.Name = "Beam"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Shape = Enum.PartType.Cylinder
	beam.Transparency = 0.25
	beam.Size = Vector3.new(40, 4.5, 4.5)
	beam.CFrame = CFrame.new(at + Vector3.new(0, 20, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	beam.Parent = holder
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 22
	light.Brightness = if big then 8 else 5
	light.Parent = holder
	TweenService:Create(beam, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.new(40, 9, 9) }):Play()
	TweenService:Create(light, TweenInfo.new(0.9), { Brightness = 0 }):Play()
	task.delay(1.8, function() holder:Destroy() end)
end

-- The camera shakes for a moment (Epic and Legendary).
function Scene.Shake(power: number, seconds: number)
	shakePower, shakeLength = power, seconds
	shakeUntil = os.clock() + seconds
end

-- Go to a stage and open its window. leave runs when the player comes back (to tidy what the window put on the stage).
function Scene.Open(name: string, leave: (() -> ())?)
	if busy or current then return end
	local st = stage(name)
	local cam = st and st:FindFirstChild("Camera") :: BasePart?
	if not cam then
		Kit.Open(name)
		return
	end
	busy = true
	onLeave = leave
	controls(false)
	swish(function()
		current = name
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = cam.CFrame
		local hud = player.PlayerGui:FindFirstChild("LobbyHUD") :: ScreenGui?
		if hud then hud.Enabled = false end
		if name == "Classes" then Scene.ShowAvatar() end
		Kit.Open(name)
		-- a gentle drift so the stage feels alive
		local t0 = os.clock()
		local base = cam.CFrame
		spinConn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			local left = shakeUntil - os.clock()
			local s = if left > 0 then shakePower * left / shakeLength else 0
			local jx = (math.random() - 0.5) * s
			local jy = (math.random() - 0.5) * s
			camera.CFrame = base * CFrame.new(math.sin(t * 0.35) * 0.35 + jx, math.sin(t * 0.5) * 0.12 + jy, 0)
		end)
	end)
	busy = false
end

function Scene.Close()
	if busy or not current then return end
	busy = true
	local name = current :: string
	swish(function()
		if spinConn then
			spinConn:Disconnect()
			spinConn = nil
		end
		if Kit.IsOpen(name) then Kit.Close(name) end
		Kit.Gui(name).Enabled = false
		if avatar then
			avatar:Destroy()
			avatar = nil
		end
		if onLeave then onLeave() end
		onLeave = nil
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then camera.CameraSubject = hum end
		local hud = player.PlayerGui:FindFirstChild("LobbyHUD") :: ScreenGui?
		if hud then hud.Enabled = true end
		current = nil
	end)
	controls(true)
	busy = false
end

return Scene
