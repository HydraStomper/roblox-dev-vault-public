--!strict
-- ThrowClient: Task A, Phase 3, a TEST (owner, 2026-11-08). With wool on your back and the shears out, look at a Wool Press: it lights up.
-- Tap and a wool ball flies in an arc. Close enough to the press is a "Swish!" and a sale. A little off lands on the grass beside it:
-- walk over the ball to take it back, or it rolls back to you. Looking far away from a press never throws, so random taps lose nothing.
-- Config.Test.Throw = false turns it off.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Fx = require(script.Parent.Fx)
local ViewmodelClient = require(script.Parent.ViewmodelClient)

local ThrowClient = {}
ThrowClient.On = false -- the press is lit: a tap throws instead of snipping

type Press = { p: number, model: Model, cf: CFrame, size: Vector3 }

local player = Players.LocalPlayer
local presses: { Press } = {}
local highlight: Highlight
local lastThrow = 0
local flying: { any } = {}
local Mutations: any
local NEAR = 2.2 -- a throw is allowed out to this many catch sizes from the press; inside one catch size it goes in

local function away(press: Press, q: Vector3): number
	local l = press.cf:PointToObjectSpace(q)
	local h = press.size / 2
	return Vector3.new(math.max(math.abs(l.X) - h.X, 0), math.max(math.abs(l.Y) - h.Y, 0), math.max(math.abs(l.Z) - h.Z, 0)).Magnitude
end

local function canThrow(): boolean
	if not Config.Test.Throw or #presses == 0 then return false end
	if ((player:GetAttribute("Carry") or 0) :: number) <= 0 or (player:GetAttribute("Slot") or 1) ~= 1 then return false end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and not hum.Sit
end

-- the press you are looking at, the point to throw at, and how far that point is from the press body
local function target(at: Vector2): (Press?, Vector3?, number)
	local cam = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not cam or not root then return nil, nil, math.huge end
	local state = ReplicatedStorage:FindFirstChild("RunState")
	local ray = cam:ViewportPointToRay(at.X, at.Y)
	local best, bq, bd = nil, nil, math.huge
	for _, pr in presses do
		if state and state:GetAttribute("Open" .. pr.p) and (pr.cf.Position - root.Position).Magnitude < Config.Throw.range + pr.size.Magnitude / 2 then
			local along = (pr.cf.Position - ray.Origin):Dot(ray.Direction)
			if along > 0 then
				local q = ray.Origin + ray.Direction * along
				local d = away(pr, q)
				if d < bd then best, bq, bd = pr, q, d end
			end
		end
	end
	return best, bq, bd
end

-- Called ten times a second by ShearClient while the shears are out. Lights the press you could throw at. nil switches it off.
function ThrowClient.Hover(at: Vector2?): boolean
	local press: Press?, d = nil, math.huge
	if at and canThrow() then
		local p, _, dist = target(at)
		press, d = p, dist
	end
	local on = press ~= nil and d <= Config.Throw.catch * NEAR
	ThrowClient.On = on
	highlight.Adornee = if on and press then press.model else nil
	if on then
		-- white when it will go in, orange when it is a bit off
		local good = d <= Config.Throw.catch
		highlight.OutlineColor = if good then Color3.new(1, 1, 1) else Color3.fromRGB(255, 170, 40)
		highlight.FillTransparency = if good then 0.75 else 0.9
	end
	return on
end

function ThrowClient.Try(at: Vector2): boolean
	if not canThrow() or os.clock() - lastThrow < Config.Throw.gap then return false end
	local press, q, d = target(at)
	if not press or not q or d > Config.Throw.catch * NEAR then return false end
	lastThrow = os.clock()
	Remotes.Get("ThrowWool"):FireServer(q)
	ViewmodelClient.Snip()
	Fx.Sound("UIOpen", { pitch = 1.3 })
	return true
end

-- ---- the ball in the air
local function colour(m: number): Color3
	if m > 1 and Mutations then
		local list = Mutations.Colors[Config.Mutations[m].id]
		if list then return list[1] end
	end
	return Color3.fromRGB(255, 248, 232)
end

local function swishText(at: Vector3)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(10, 3.5)
	g.StudsOffsetWorldSpace = at + Vector3.new(0, 4, 0)
	g.LightInfluence = 0
	g.AlwaysOnTop = true
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(120, 255, 120)
	l.Text = "Swish!"
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Parent = l
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3
	sc.Parent = l
	l.Parent = g
	g.Parent = workspace:FindFirstChild("ClientWool") or workspace
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(g, TweenInfo.new(1.1), { StudsOffsetWorldSpace = at + Vector3.new(0, 8, 0) }):Play()
	task.delay(0.8, function() TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1 }):Play() end)
	task.delay(1.15, function() g:Destroy() end)
end

local function onThrown(from: Vector3, to: Vector3, n: number, time: number, by: number, score: boolean, m: number, kind: string)
	local mine = by == player.UserId
	if mine and kind == "throw" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then from = root.Position + Vector3.new(0, 2.5, 0) end
	end
	local src = (ReplicatedStorage.Assets.Wool:FindFirstChild("WoolBall") :: Model):FindFirstChild("WoolBall") :: BasePart
	local ball = src:Clone()
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = false
	local size = 1.6 + math.min(n, 60) / 25
	ball.Size = ball.Size.Unit * size * math.sqrt(3)
	local sa = ball:FindFirstChildOfClass("SurfaceAppearance")
	if sa then sa.Color = colour(m) else ball.Color = colour(m) end
	ball.CFrame = CFrame.new(from)
	ball.Parent = workspace:FindFirstChild("ClientWool") or workspace
	local dist = (to - from).Magnitude
	local arc = if kind == "back" then 3 else math.clamp(dist * 0.3, 5, 24)
	table.insert(flying, { ball = ball, from = from, to = to, t0 = os.clock(), time = time, arc = arc, score = score, mine = mine, kind = kind, spin = math.random() * 6 })
end

local function step()
	local now = os.clock()
	for i = #flying, 1, -1 do
		local f = flying[i]
		local k = math.min((now - f.t0) / f.time, 1)
		local p = f.from:Lerp(f.to, k)
		f.ball.CFrame = CFrame.new(p + Vector3.new(0, math.sin(k * math.pi) * f.arc, 0)) * CFrame.Angles(k * 9 + f.spin, k * 5, 0)
		if k >= 1 then
			f.ball:Destroy()
			table.remove(flying, i)
			if f.kind == "back" then
				if f.mine then Fx.Pickup() end
			elseif f.score then
				Fx.Swish(f.to)
				if f.mine then swishText(f.to) end
			else
				Fx.ThrowMiss(f.to)
			end
		end
	end
end

function ThrowClient.Init()
	highlight = Instance.new("Highlight")
	highlight.Name = "PressAim"
	highlight.FillColor = Color3.new(1, 1, 1)
	highlight.FillTransparency = 0.75
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = player:WaitForChild("PlayerGui")
	local ok, m = pcall(function() return require(ReplicatedStorage:WaitForChild("Mutations", 10)) end)
	if ok then Mutations = m end
end

function ThrowClient.Start()
	if not Config.Test.Throw then return end
	for p, def in Config.Pastures do
		local pf = workspace:WaitForChild("Farm"):FindFirstChild(def.folder)
		local work = pf and pf:FindFirstChild("Working")
		local m = work and work:FindFirstChild("Press" .. p) :: Model?
		if m then
			local cf, size = m:GetBoundingBox()
			table.insert(presses, { p = p, model = m, cf = cf, size = size })
		end
	end
	Remotes.Get("WoolThrown").OnClientEvent:Connect(onThrown)
	RunService.RenderStepped:Connect(step)
end

return ThrowClient
