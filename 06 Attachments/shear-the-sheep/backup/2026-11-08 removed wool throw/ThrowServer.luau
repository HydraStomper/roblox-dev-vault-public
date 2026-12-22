--!strict
-- ThrowServer: Task A, Phase 3, a TEST (owner, 2026-11-08: "have it as a test but save the old version", keep it only if they like it).
-- Look at a Wool Press and tap: a ball of your wool flies in and sells, like a basketball shot. Walking onto the press pad still works too.
-- A throw that misses lands on the grass: walk over it to take it back, or it rolls back to you by itself after a few seconds. Only the
-- thrower can pick it up. This is the one place wool can lie on the ground, which the owner agreed to test.
-- Config.Test.Throw = false turns it off: no throws, wool never drops, as before.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))
local RunManager = require(script.Parent.RunManager)
local Economy = require(script.Parent.EconomyServer)

local Throw = {}

type Press = { p: number, cf: CFrame, size: Vector3, top: Vector3 }
type Drop = { part: BasePart, owner: number, bags: { [string]: number }, n: number, at: number }

local presses: { Press } = {}
local drops: { Drop } = {}
local lastAt: { [Player]: number } = {}
local folder: Folder
local rayParams = RaycastParams.new()

-- how far a point is from the press body (0 inside)
local function away(press: Press, q: Vector3): number
	local l = press.cf:PointToObjectSpace(q)
	local h = press.size / 2
	local e = Vector3.new(math.max(math.abs(l.X) - h.X, 0), math.max(math.abs(l.Y) - h.Y, 0), math.max(math.abs(l.Z) - h.Z, 0))
	return e.Magnitude
end

-- takes up to n wool out of a player's bags, best wool first, so a ball sells for what it holds
local function take(rp: any, n: number): ({ [string]: number }, number)
	local keys = {}
	for k in rp.bags do table.insert(keys, k) end
	table.sort(keys, function(a, b)
		local pa, ma = string.match(a, "(%d+)|(%d+)")
		local pb, mb = string.match(b, "(%d+)|(%d+)")
		return Config.Pastures[tonumber(pa) :: number].coins * Config.Mutations[tonumber(ma) :: number].mult
			> Config.Pastures[tonumber(pb) :: number].coins * Config.Mutations[tonumber(mb) :: number].mult
	end)
	local out, got = {}, 0
	for _, k in keys do
		if got >= n then break end
		local have = rp.bags[k]
		local use = math.min(have, n - got)
		out[k] = use
		got += use
		rp.bags[k] = if have - use > 0 then have - use else nil
	end
	rp.carry -= got
	return out, got
end

local function giveBack(player: Player, bags: { [string]: number }, n: number)
	local rp = RunManager.RP(player)
	if not rp then return end
	for k, v in bags do rp.bags[k] = (rp.bags[k] or 0) + v end
	rp.carry += n
	RunManager.CarryChanged(player)
end

local function bestOf(bags: { [string]: number }): number
	local best = 1
	for k in bags do
		local m = tonumber(string.match(k, "|(%d+)")) :: number
		if m > best then best = m end
	end
	return best
end

local function groundAt(q: Vector3): Vector3
	local hit = workspace:Raycast(q + Vector3.new(0, 60, 0), Vector3.new(0, -200, 0), rayParams)
	return if hit then hit.Position else q
end

-- a miss lands on the grass just beside the press, on the side it was thrown at, so it never ends up inside the Barn next door
local function beside(press: Press, q: Vector3): Vector3
	local l = press.cf:PointToObjectSpace(q)
	local h = press.size / 2 + Vector3.new(4, 0, 4)
	local x, z = math.clamp(l.X, -h.X, h.X), math.clamp(l.Z, -h.Z, h.Z)
	if math.abs(x) < h.X and math.abs(z) < h.Z then
		if h.X - math.abs(x) < h.Z - math.abs(z) then x = if x < 0 then -h.X else h.X else z = if z < 0 then -h.Z else h.Z end
	end
	return groundAt(press.cf:PointToWorldSpace(Vector3.new(x, 0, z)))
end

local function makeDrop(player: Player, at: Vector3, bags: { [string]: number }, n: number)
	local src = (ReplicatedStorage.Assets.Wool:FindFirstChild("WoolBall") :: Model):FindFirstChild("WoolBall") :: BasePart
	local part = src:Clone()
	part.Name = "WoolDrop"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	local size = 1.6 + math.min(n, 60) / 25
	part.Size = part.Size.Unit * size * math.sqrt(3)
	part.CFrame = CFrame.new(at + Vector3.new(0, size * 0.5, 0))
	part:SetAttribute("Owner", player.UserId)
	part:SetAttribute("N", n)
	part:SetAttribute("M", bestOf(bags))
	part.Parent = folder
	table.insert(drops, { part = part, owner = player.UserId, bags = bags, n = n, at = os.clock() })
end

local function onThrow(player: Player, q: Vector3)
	local rp = RunManager.RP(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rp or not root or rp.carry <= 0 or rp.equipped ~= 1 then return end
	local now = os.clock()
	if now - (lastAt[player] or 0) < Config.Throw.gap * 0.8 then return end
	if (q - root.Position).Magnitude > Config.Throw.range + 8 then return end
	-- the tutorial keeps its rule: sell a full basket
	if Economy.Learning(player) and rp.carry < math.min(Config.TutorialWool, (player:GetAttribute("CarryMax") or 0) :: number) then
		Remotes.Get("Toast"):FireClient(player, "Fill your basket first!", "warn")
		return
	end
	-- which press: the nearest open one
	local press, d = nil, math.huge
	for _, pr in presses do
		if RunManager.IsOpen(pr.p) then
			local a = away(pr, q)
			if a < d then press, d = pr, a end
		end
	end
	if not press then return end
	lastAt[player] = now
	local per = math.max(Config.Throw.per, math.ceil(((player:GetAttribute("CarryBack") or Config.Throw.per) :: number) / Config.Throw.parts))
	local bags, n = take(rp, per)
	if n <= 0 then return end
	RunManager.CarryChanged(player)
	local score = d <= Config.Throw.catch
	local land = if score then press.top else beside(press, q)
	local from = root.Position + Vector3.new(0, 2.5, 0)
	local time = math.clamp((land - from).Magnitude / 55, 0.4, 1.1)
	for _, plr in Players:GetPlayers() do
		Remotes.Get("WoolThrown"):FireClient(plr, from, land, n, time, player.UserId, score, bestOf(bags), "throw")
	end
	require(script.Parent.NoRewardsServer).Count(player, if score then "scores" else "misses")
	task.delay(time, function()
		if score then
			Economy.Pay(player, bags, press.p)
		elseif player.Parent then
			makeDrop(player, land, bags, n)
		end
	end)
end

-- dropped wool comes back: the thrower walks over it, or after a while it rolls back by itself
local function dropLoop()
	local now = os.clock()
	for i = #drops, 1, -1 do
		local d = drops[i]
		local plr = Players:GetPlayerByUserId(d.owner)
		local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local close = root ~= nil and (root.Position - d.part.Position).Magnitude <= Config.Throw.grab
		if not plr then
			d.part:Destroy()
			table.remove(drops, i)
		elseif close or now - d.at >= Config.Throw.back then
			giveBack(plr :: Player, d.bags, d.n)
			if root then
				for _, other in Players:GetPlayers() do
					Remotes.Get("WoolThrown"):FireClient(other, d.part.Position, root.Position, d.n, if close then 0.25 else 0.8, d.owner, false, d.part:GetAttribute("M") or 1, "back")
				end
			end
			d.part:Destroy()
			table.remove(drops, i)
		end
	end
end

function Throw.Init() end

function Throw.Start()
	if not Config.Test.Throw then return end
	folder = Instance.new("Folder")
	folder.Name = "WoolDrops"
	folder.Parent = workspace
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = { workspace.Farm.Ground }
	for p, def in Config.Pastures do
		local work = workspace.Farm:FindFirstChild(def.folder) and workspace.Farm[def.folder]:FindFirstChild("Working")
		local m = work and work:FindFirstChild("Press" .. p) :: Model?
		if m then
			local cf, size = m:GetBoundingBox()
			table.insert(presses, { p = p, cf = cf, size = size, top = cf.Position + Vector3.new(0, size.Y * 0.5 - 1, 0) })
		end
	end
	task.spawn(function()
		while true do
			task.wait(0.2)
			dropLoop()
		end
	end)
	Players.PlayerRemoving:Connect(function(p) lastAt[p] = nil end)
	RemoteGuard.Bind(Remotes.Get("ThrowWool"), {
		minInterval = 0,
		validate = function(_, q) return RemoteGuard.IsVector3(q) end,
		handler = onThrow,
	})
end

return Throw
