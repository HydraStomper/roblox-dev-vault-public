--!strict
-- SparkleServer: Task A, Phase 2, shearing with a little skill, kept simple for kids (owner, 2026-11-08). When you stand by a sheep, one of its tufts
-- sparkles, and every few seconds the sparkle hops to another tuft. Snip the sparkle and the wool round it pops off at once (ShearServer does the pop).
-- The sheep's G attribute is the sparkling tuft (0 = none). Config.Test.Sparkle = false turns it off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Flock = require(script.Parent.FlockServer)
local RunManager = require(script.Parent.RunManager)

local Sparkle = {}

local gold: { [number]: number } = {} -- sheep id -> tuft index
local moveAt: { [number]: number } = {}
local RS = Random.new()

local function near(pos: Vector3, range: number): boolean
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z).Magnitude < range then return true end
	end
	return false
end

local function set(s: Flock.Sheep, i: number)
	gold[s.id] = if i > 0 then i else nil
	s.cfg:SetAttribute("G", i)
end

-- a new live tuft, best one a kid can reach from the ground, never the same one twice in a row
local function pick(s: Flock.Sheep)
	local list = Flock.Offsets[s.t]
	local low, any = {}, {}
	for i = 1, s.tufts do
		if buffer.readu8(s.hp, i - 1) > 0 and i ~= gold[s.id] then
			table.insert(any, i)
			if list[i].Y <= Config.ReachUp + 2 then table.insert(low, i) end
		end
	end
	local from = if #low > 0 then low else any
	set(s, if #from > 0 then from[RS:NextInteger(1, #from)] else 0)
end

function Sparkle.Gold(s: Flock.Sheep): number
	return gold[s.id] or 0
end

-- the sparkle was snipped: it goes, and comes back on another tuft after a short pause
function Sparkle.Popped(s: Flock.Sheep)
	set(s, 0)
	moveAt[s.id] = os.clock() + Config.Sparkle.gap
end

local function tick(now: number)
	for p = 1, 8 do
		if RunManager.IsOpen(p) and RunManager.Run.left[p] > 0 then
			for _, s in Flock.ByPasture[p] or {} do
				local on = s.left > 0 and s.id ~= Config.MegaId and near(Flock.PosV(s), Config.Wander.stopRange + s.radius + 6)
				if not on then
					if gold[s.id] then set(s, 0) end
				elseif now >= (moveAt[s.id] or 0) then
					pick(s)
					moveAt[s.id] = now + Config.Sparkle.move
				elseif gold[s.id] and buffer.readu8(s.hp, gold[s.id] - 1) == 0 then
					pick(s) -- its tuft came off another way
				end
			end
		end
	end
end

function Sparkle.Init() end

function Sparkle.Start()
	if not Config.Test.Sparkle then return end
	local function go()
		task.spawn(function()
			while true do
				task.wait(0.25)
				tick(os.clock())
			end
		end)
	end
	if RunManager.Run.begun then go() else RunManager.Started:Connect(go) end
end

return Sparkle
