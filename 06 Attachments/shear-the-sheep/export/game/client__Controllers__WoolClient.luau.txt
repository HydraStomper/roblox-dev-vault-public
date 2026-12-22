--!strict
-- WoolClient: wool in the air. Owner, 2026-11-05: wool never lands. Each tuft that comes off flies straight to the back of whoever cut it,
-- and selling sends it streaming into the press. Balls are pooled and moved together, so a big cut costs almost nothing.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Signal = require(Shared:WaitForChild("Signal"))
local Fx = require(script.Parent.Fx)

local WoolClient = {}
WoolClient.Landed = Signal.new() -- my wool reached my back

local player = Players.LocalPlayer
local Assets = ReplicatedStorage:WaitForChild("Assets")
local holder: Folder
local free: { BasePart } = {}
local flying: { any } = {}
local FAR = CFrame.new(0, -2100, 0)
local Mutations: any
local MAX_FLYING = 50

local function color(m: number): Color3
	if m > 1 and Mutations then
		local list = Mutations.Colors[Config.Mutations[m].id]
		if list then return list[1] end
	end
	return Color3.fromRGB(255, 248, 232)
end

local function takePart(): BasePart
	local p = table.remove(free)
	if p then return p end
	local src = (Assets.Wool:FindFirstChild("WoolBall") :: Model):FindFirstChild("WoolBall") :: BasePart
	local c = src:Clone()
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.CastShadow = false
	c.Size = c.Size * 0.4
	c.Parent = holder
	return c
end

local function tint(p: BasePart, m: number)
	local sa = p:FindFirstChildOfClass("SurfaceAppearance")
	if sa then sa.Color = color(m) else p.Color = color(m) end
end

local function step()
	local now = os.clock()
	local list, cfs = {}, {}
	for i = #flying, 1, -1 do
		local f = flying[i]
		local k = (now - f.t0) / f.time
		local target = f.toPos or (f.to and f.to.Parent and f.to.Position + Vector3.new(0, 1.2, 0))
		if k >= 1 or not target then
			table.insert(list, f.part)
			table.insert(cfs, FAR)
			table.insert(free, f.part)
			table.remove(flying, i)
			if f.mine then
				Fx.Pickup()
				WoolClient.Landed:Fire()
			end
		else
			local p = f.from:Lerp(target, k * k)
			table.insert(list, f.part)
			table.insert(cfs, CFrame.new(p.X, p.Y + math.sin(k * math.pi) * f.arc, p.Z))
		end
	end
	if #list > 0 then workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
end

-- A tuft came off: its wool hops up and zips to the shearer.
function WoolClient.Fly(from: Vector3, userId: number, m: number)
	if #flying >= MAX_FLYING then return end
	local who = Players:GetPlayerByUserId(userId)
	local root = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local part = takePart()
	tint(part, m)
	table.insert(flying, { part = part, from = from, to = root, t0 = os.clock(), time = 0.34, arc = 3.5, mine = userId == player.UserId })
end

-- Selling: wool streams from the back into the press in a fast arc, 0.02 s apart, capped at one second.
function WoolClient.Stream(to: Vector3, n: number)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local count = math.clamp(n, 1, 40)
	local gap = math.min(0.02, 1 / count)
	for i = 1, count do
		task.delay((i - 1) * gap, function()
			local part = takePart()
			tint(part, 1)
			table.insert(flying, { part = part, from = root.Position + Vector3.new(0, 2, 0), toPos = to, t0 = os.clock(), time = 0.32, arc = 2.5 })
		end)
	end
end

function WoolClient.Init()
	holder = Instance.new("Folder")
	holder.Name = "ClientWool"
	holder.Parent = workspace
	local ok, m = pcall(function() return require(ReplicatedStorage:WaitForChild("Mutations", 10)) end)
	if ok then Mutations = m end
end

function WoolClient.Start()
	RunService.RenderStepped:Connect(step)
end

return WoolClient
