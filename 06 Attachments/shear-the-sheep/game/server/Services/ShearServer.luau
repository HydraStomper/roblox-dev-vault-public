--!strict
-- ShearServer: validates shear requests (range, rate, tool), applies damage, gives wool. The client already played the feedback.
-- Also owns the hand tools: shears in slot 1, Fluff Bomb in slot 2. Cut wool goes straight to the cutter (WoolServer).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Stats = require(Shared:WaitForChild("Stats"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))
local RunManager = require(script.Parent.RunManager)
local Flock = require(script.Parent.FlockServer)
local Progression = require(script.Parent.ProgressionServer)
local Looks = require(script.Parent.LooksServer)
local Wool = require(script.Parent.WoolServer)
local Sparkle = require(script.Parent.SparkleServer)

local Shear = {}

local bucket: { [Player]: { n: number, t: number } } = {}
local bombAt: { [Player]: number } = {}

local function root(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function nearby(pos: Vector3, range: number): { Player }
	local out = {}
	for _, plr in Players:GetPlayers() do
		local r = root(plr)
		if r and (r.Position - pos).Magnitude <= range then table.insert(out, plr) end
	end
	return out
end

-- ---- tools
function Shear.GiveTools(player: Player)
	local rp = RunManager.RP(player)
	local char = player.Character
	local bag = player:FindFirstChildOfClass("Backpack")
	if not rp or not char or not bag then return end
	for _, holder in { bag, char } do
		for _, t in holder:GetChildren() do
			if t:IsA("Tool") then t:Destroy() end
		end
	end
	local src = ReplicatedStorage.Assets.GameTools
	local function give(name: string, slot: number)
		local t = src:FindFirstChild(name)
		if not t then return end
		local c = t:Clone()
		c:SetAttribute("Slot", slot)
		c.CanBeDropped = false
		local tool = c :: any
		tool:ScaleTo(Config.PlayerScale) -- the hands that hold it are bigger too
		tool.Grip = tool.Grip.Rotation + tool.Grip.Position * Config.PlayerScale
		if slot == 1 then Looks.Tool(player, c :: Tool) end
		c.Parent = bag
	end
	give(rp.tool, 1)
	if rp.helpers.FluffBomb then give("FluffBomb", 2) end
	Shear.EquipSlot(player, if rp.equipped == 0 then 1 else rp.equipped)
	local hat = Config.ClassIndex[player:GetAttribute("Class") or "Farmhand"]
	Shear.Dress(player, hat and Config.Classes[hat].id or "Farmhand")
end

function Shear.EquipSlot(player: Player, slot: number)
	local rp = RunManager.RP(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local bag = player:FindFirstChildOfClass("Backpack")
	if not rp or not hum or not bag or not char then return end
	local tool: Tool? = nil
	for _, holder in { bag, char } do
		for _, t in holder:GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("Slot") == slot then tool = t end
		end
	end
	if not tool then return end
	hum:UnequipTools()
	hum:EquipTool(tool)
	rp.equipped = slot
	player:SetAttribute("Slot", slot)
end

-- The main tool's skin and trail, on the tool the player already holds
local function retool(player: Player)
	local bag = player:FindFirstChildOfClass("Backpack")
	for _, holder in { bag, player.Character } do
		for _, t in if holder then holder:GetChildren() else {} do
			if t:IsA("Tool") and t:GetAttribute("Slot") == 1 then Looks.Tool(player, t) end
		end
	end
end

-- Hat and apron come from LooksServer, the carrier goes on the back. All are worn accessories.
function Shear.Dress(player: Player, class: string)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local rp = RunManager.RP(player)
	if not hum or not rp then return end
	Looks.Dress(player, class, if rp.carrier ~= "Hands" then ReplicatedStorage.Assets.GameCarriers:FindFirstChild(rp.carrier) else nil)
end

-- ---- damage
local function tuftOff(s: Flock.Sheep, i: number, player: Player)
	s.left -= 1
	s.cfg:SetAttribute("W", s.left)
	local pos = Flock.PosV(s)
	if s.id == Config.MegaId then
		-- nobody walks down off the Mega Ram to sell: its wool pays on the spot
		RunManager.AddCoins(player, Config.Pastures[s.p].coins)
		require(script.Parent.MegaServer).Cut(player) -- its wool grows back while nobody cuts it, and enough cuts make it turn round
	else
		Wool.Give(player, s.p, s.m)
		require(script.Parent.AnalyticsServer).Onboarding(player, "First wool")
	end
	for _, plr in nearby(pos, 120) do Remotes.Get("TuftOff"):FireClient(plr, s.id, i, player.UserId) end
	if s.left == 0 then
		local mut = Config.Mutations[s.m]
		Remotes.Get("SheepDone"):FireAllClients(s.id, player.UserId)
		require(script.Parent.NoRewardsServer).Count(player, "sheep")
		Progression.CountSheep(player, s.t)
		local shearer = RunManager.RP(player)
		if shearer then shearer.sheep = (shearer.sheep or 0) + 1 end
		if s.m > 1 then
			local gems = math.random(mut.gems[1], mut.gems[2])
			gems = math.floor(gems * Stats.GemMultiplier(Progression.View(player)) + 0.5)
			Progression.AddGems(player, gems, nil, "Mutation")
			local rp = RunManager.RP(player)
			if rp then rp.gems += gems end
			Progression.FindMutation(player, s.m)
		end
		if s.id == Config.MegaId then
			require(script.Parent.MegaServer).MegaDown(player)
		else
			RunManager.SheepDone(s.p, player)
			require(script.Parent.AnalyticsServer).Onboarding(player, "First sheep sheared")
		end
	end
end

local function hit(s: Flock.Sheep, i: number, dmg: number, player: Player)
	local hp = buffer.readu8(s.hp, i - 1)
	if hp == 0 then return end
	local left = math.max(hp - dmg, 0)
	-- a full basket stops the shears: the last cut waits until there is room for its wool
	if left == 0 and s.id ~= Config.MegaId and Wool.Room(player) <= 0 then return end
	buffer.writeu8(s.hp, i - 1, left)
	if left == 0 then tuftOff(s, i, player) end
end

-- The tuft a snip was aimed at may be gone already (an earlier snip, a friend). The nearest live one takes the cut, so no snip is wasted.
local function liveTuft(s: Flock.Sheep, i: number): number?
	if buffer.readu8(s.hp, i - 1) > 0 then return i end
	local list = Flock.Offsets[s.t]
	local best, bd = nil, math.huge
	for j = 1, s.tufts do
		if buffer.readu8(s.hp, j - 1) > 0 then
			local d = (list[j] - list[i]).Magnitude
			if d < bd then best, bd = j, d end
		end
	end
	return best
end

Shear.Hit = hit

local function onShear(player: Player, id: number, i: number)
	local rp = RunManager.RP(player)
	local s = Flock.Sheep[id]
	local r = root(player)
	if not rp or not s or not r or rp.equipped ~= 1 then return end
	if not RunManager.IsOpen(s.p) or i > s.tufts or s.left == 0 then return end
	-- rate: the tool's speed plus a little tolerance
	local view = Progression.View(player)
	local rate = Stats.SnipRate(view, rp) * Config.Shear.rateTolerance
	local now = os.clock()
	local b = bucket[player]
	if not b then
		b = { n = Config.Shear.burst, t = now }
		bucket[player] = b
	end
	b.n = math.min(b.n + (now - b.t) * rate, Config.Shear.burst)
	b.t = now
	if b.n < 1 then return end
	b.n -= 1
	-- range: from the sheep's edge. The Mega Ram is huge, so it counts from the tuft: that is why the party climbs it.
	local pos = Flock.PosV(s)
	local off = Flock.Offsets[s.t][i]
	local reach = ((player:GetAttribute("Reach") or Config.Shear.range) :: number) + Config.Shear.rangeTolerance
	if s.id == Config.MegaId then
		local yaw = s.cfg:GetAttribute("H") or 0
		local world = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * off
		if (world - r.Position).Magnitude > Config.Shear.megaReach + Config.Shear.rangeTolerance then return end
	elseif Vector3.new(pos.X - r.Position.X, 0, pos.Z - r.Position.Z).Magnitude > reach + s.radius then
		return -- measured along the ground, so a lift never counts against you
	elseif pos.Y + off.Y - r.Position.Y > Config.ReachUp + Config.Shear.rangeTolerance then
		return -- out of reach upward: tall sheep need a lift
	elseif r.Position.Y - (pos.Y + off.Y) > Config.ReachDown + Config.Shear.rangeTolerance then
		return -- and a lift can be too high
	end
	local dmg = math.max(1, math.floor(Stats.Power(view, rp, os.time()) + 0.5))
	-- a dizzy ram (or a dizzy Mega Ram) is the reward for dodging: every cut hits harder
	local mo = s.cfg:GetAttribute("Mo")
	if mo == "dizzy" then dmg *= if s.id == Config.MegaId then Config.Boss.dizzyHit else Config.Mood.dizzyHit end
	if mo == "ko" then dmg *= Config.Boss.koHit end -- the Mega Ram knocked out (MegaServer)
	dmg = math.min(dmg, 255)
	require(script.Parent.NoRewardsServer).Count(player, "snips")
	-- Task A, Phase 2: the sparkling tuft pops, and the wool round it goes with it
	if Config.Test.Sparkle and i == Sparkle.Gold(s) and buffer.readu8(s.hp, i - 1) > 0 then
		local up = pos.Y + off.Y - r.Position.Y
		if up <= Config.ReachUp + Config.Shear.rangeTolerance and -up <= Config.ReachDown + Config.Shear.rangeTolerance then
			Sparkle.Popped(s)
			local list = Flock.Offsets[s.t]
			local size = Config.Sparkle.radius * math.max(Config.Sheep[s.t].scale, 1)
			local n = 0
			for j = 1, s.tufts do
				if buffer.readu8(s.hp, j - 1) > 0 and (list[j] - off).Magnitude <= size and Wool.Room(player) > 0 then
					buffer.writeu8(s.hp, j - 1, 0)
					tuftOff(s, j, player)
					n += 1
				end
			end
			for _, plr in nearby(pos, 120) do Remotes.Get("SparklePop"):FireClient(plr, s.id, i, player.UserId, n) end
			require(script.Parent.NoRewardsServer).Count(player, "sparkles")
			return
		end
	end
	local target = liveTuft(s, i)
	if not target then return end
	i = target
	off = Flock.Offsets[s.t][i]
	-- the tuft that really comes off must be in reach too, or asking for a cut low tuft would take a top one without a lift
	if s.id ~= Config.MegaId then
		local up = pos.Y + off.Y - r.Position.Y
		if up > Config.ReachUp + Config.Shear.rangeTolerance or -up > Config.ReachDown + Config.Shear.rangeTolerance then return end
	end
	hit(s, i, dmg, player)
	local radius = Stats.CutRadius(rp)
	if radius > 0 then
		local list = Flock.Offsets[s.t]
		for j = 1, s.tufts do
			if j ~= i and buffer.readu8(s.hp, j - 1) > 0 and (list[j] - off).Magnitude <= radius then
				hit(s, j, dmg, player)
			end
		end
	end
end

local function onBomb(player: Player, at: Vector3)
	local rp = RunManager.RP(player)
	local r = root(player)
	local def = Config.Helpers.FluffBomb
	if not rp or not r or not rp.helpers.FluffBomb or rp.equipped ~= 2 then return end
	if (at - r.Position).Magnitude > def.throwRange then return end
	local level = rp.upgrades.BombBlast or 0
	local cooldown = def.cooldown * (1 - 0.1 * level)
	local now = os.clock()
	if bombAt[player] and now - bombAt[player] < cooldown then return end
	bombAt[player] = now
	Remotes.Get("Spent"):FireClient(player, "bomb", cooldown)
	local radius = def.blast * (1 + 0.1 * level)
	local pop = def.pop * (1 + level * 0.1)
	for p = 1, 8 do
		if RunManager.IsOpen(p) then
			for _, s in Flock.ByPasture[p] do
				if s.left > 0 and (Flock.PosV(s) - at).Magnitude <= radius + s.radius then
					local n = math.ceil(s.tufts * pop)
					local tries = 0
					while n > 0 and s.left > 0 and tries < s.tufts * 3 do
						tries += 1
						local i = math.random(1, s.tufts)
						if buffer.readu8(s.hp, i - 1) > 0 and Wool.Room(player) > 0 then
							buffer.writeu8(s.hp, i - 1, 0)
							tuftOff(s, i, player)
							n -= 1
						end
					end
				end
			end
		end
	end
end

function Shear.Init() end

function Shear.Start()
	RunManager.PlayerReady:Connect(function(player)
		if player.Character then Shear.GiveTools(player) end
		player.CharacterAdded:Connect(function()
			task.wait(0.2)
			Shear.GiveTools(player)
		end)
	end)
	Progression.ClassChanged:Connect(function(player)
		Shear.Dress(player, player:GetAttribute("Class") or "Farmhand")
		retool(player) -- the Golden Fleece brings a gold trail
	end)
	Looks.Changed:Connect(function(player: Player, cat: string)
		if cat == "FarmerHats" then
			Shear.Dress(player, player:GetAttribute("Class") or "Farmhand")
		elseif cat == "ToolSkins" or cat == "ShearTrails" then
			retool(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		bucket[p] = nil
		bombAt[p] = nil
	end)
	-- Snips arrive in bunches on a phone, several in one frame. A per-call limit here threw most of them away, and the tool's own speed
	-- bucket in onShear already stops cheating, so there is no second limit.
	RemoteGuard.Bind(Remotes.Get("Shear"), {
		minInterval = 0,
		validate = function(_, id, i) return RemoteGuard.IsNumber(id, 1, 900) and RemoteGuard.IsNumber(i, 1, 700) and id % 1 == 0 and i % 1 == 0 end,
		handler = onShear,
	})
	-- Several sheep come close in the same moment, so these arrive together too. Each answer is a short text, and sheep ids are capped.
	-- pre-ads audit: a bucket (40 at once, 20 a second) so a spammed request cannot flood the server
	local asks: { [Player]: { n: number, t: number } } = {}
	Players.PlayerRemoving:Connect(function(p) asks[p] = nil end)
	RemoteGuard.Bind(Remotes.Get("RequestTufts"), {
		minInterval = 0,
		validate = function(_, id) return RemoteGuard.IsNumber(id, 1, 900) end,
		handler = function(player, id)
			local now = os.clock()
			local a = asks[player] or { n = 40, t = now }
			a.n = math.min(40, a.n + (now - a.t) * 20)
			a.t = now
			asks[player] = a
			if a.n < 1 then return end
			a.n -= 1
			local s = Flock.Sheep[id]
			if s then Remotes.Get("TuftState"):FireClient(player, id, Flock.MaskOf(s)) end
		end,
	})
	RemoteGuard.Bind(Remotes.Get("Equip"), {
		minInterval = 0.1,
		validate = function(_, slot) return slot == 1 or slot == 2 end,
		handler = Shear.EquipSlot,
	})
	RemoteGuard.Bind(Remotes.Get("ThrowBomb"), {
		minInterval = 0.3,
		validate = function(_, at) return RemoteGuard.IsVector3(at) end,
		handler = onBomb,
	})
	RemoteGuard.Bind(Remotes.Get("FindSheep"), {
		minInterval = 0.5,
		handler = function(player)
			local r = root(player)
			if not r then return end
			local best, bd = nil, math.huge
			for p = 1, 8 do
				if RunManager.IsOpen(p) then
					for _, s in Flock.ByPasture[p] do
						if s.left > 0 then
							local d = (Flock.PosV(s) - r.Position).Magnitude
							if d < bd then best, bd = s, d end
						end
					end
				end
			end
			local mega = Flock.Sheep[Config.MegaId]
			if not best and mega and mega.left > 0 and RunManager.IsOpen(8) then best = mega end
			if best then Remotes.Get("SheepPing"):FireClient(player, best.id) end
		end,
	})
end

return Shear
