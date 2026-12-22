--!strict
-- EconomyServer: selling at the Wool Press and every coin purchase. All prices come from Config, never from the client.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Stats = require(Shared:WaitForChild("Stats"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))
local RunManager = require(script.Parent.RunManager)
local Progression = require(script.Parent.ProgressionServer)

local Economy = {}

local drop: { { part: BasePart, p: number } } = {}

local function inside(part: BasePart, pos: Vector3): boolean
	local l = part.CFrame:PointToObjectSpace(pos)
	local s = part.Size / 2
	return math.abs(l.X) <= s.X and math.abs(l.Z) <= s.Z and math.abs(l.Y) <= s.Y + 3
end

-- GDD: balls x base value x mutation multiplier x (1 + Sell Value perk + class Sell bonus) x 2 if 2X COINS
function Economy.Value(bags: { [string]: number }, view: any): (number, number, number)
	local total, balls, best = 0, 0, 1
	for key, n in bags do
		local p, m = string.match(key, "(%d+)|(%d+)")
		local pi, mi = tonumber(p) :: number, tonumber(m) :: number
		total += n * Config.Pastures[pi].coins * Config.Mutations[mi].mult
		balls += n
		if mi > best then best = mi end
	end
	return math.floor(total * Stats.SellMultiplier(view, os.time()) + 0.5), balls, best
end

local function pay(player: Player, bags: { [string]: number }, pressP: number): number
	local view = Progression.View(player)
	local amount, balls, best = Economy.Value(bags, view)
	local rp = RunManager.RP(player)
	if balls == 0 or not rp then return 0 end
	-- the news goes first, so the coin counter knows it is a sale when the coins arrive
	Remotes.Get("SellFx"):FireClient(player, pressP, balls, amount, best)
	RunManager.AddCoins(player, amount)
	rp.sold += balls
	require(script.Parent.NoRewardsServer).Count(player, "sells")
	local Analytics = require(script.Parent.AnalyticsServer)
	Analytics.Coins(player, "in", amount, "Sell", "Field " .. pressP)
	Analytics.Onboarding(player, "First sale")
	return amount
end

-- Owner, Update 5: in the tutorial a player can only do the step in front of them. Its steps are: shear 20 wool, sell, buy Steel Shears, shear 20 wool,
-- sell, buy the Small Basket. So while learning, selling waits for a full basket and only those two buys go through. Skipping or finishing ends it.
local function learning(player: Player): boolean
	local d = Progression.Data(player)
	return d ~= nil and d.tutorial == false
end

local function tutorialAllows(player: Player, rp: any, kind: string, id: string): boolean
	if not learning(player) then return true end
	if kind == "tool" then return id == "SteelShears" end
	if kind == "carrier" then return id == "SmallBasket" and rp.tool ~= "RustyScissors" end
	return false
end

-- Walk or drive onto the press pad: everything carried sells, wagon load included. There is one sell area per press.
local function sellLoop()
	for _, player in Players:GetPlayers() do
		local rp = RunManager.RP(player)
		local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local full = rp ~= nil and rp.carry >= math.min(Config.TutorialWool, (player:GetAttribute("CarryMax") or 0) :: number)
		if rp and r and rp.carry > 0 and (full or not learning(player)) then
			for _, d in drop do
				if rp.carry > 0 and RunManager.IsOpen(d.p) and inside(d.part, r.Position) then
					pay(player, rp.bags, d.p)
					rp.bags = {}
					rp.carry = 0
					RunManager.CarryChanged(player)
				end
			end
		end
	end
end

local function upgradeDef(id: string): any
	for _, u in Config.Upgrades do
		if u.id == id then return u end
	end
	return nil
end

local function buy(player: Player, kind: string, id: string)
	local rp = RunManager.RP(player)
	if not rp then return end
	if not tutorialAllows(player, rp, kind, id) then return end
	local Shear = require(script.Parent.ShearServer)
	local before = rp.coins
	local function done()
		rp.bought += 1
		Remotes.Get("Spent"):FireClient(player, kind, id)
		RunManager.Refresh(player)
		local Analytics = require(script.Parent.AnalyticsServer)
		Analytics.Coins(player, "out", before - rp.coins, kind, id)
		Analytics.Funnel(player, "Barn", 2, kind .. ": " .. id)
		if id == "SteelShears" then Analytics.Onboarding(player, "Bought Steel Shears") end
		if id == "SmallBasket" then Analytics.Onboarding(player, "Bought Small Basket") end
	end
	if kind == "tool" then
		-- tools come in order: only the next one on the wall
		local i = Config.ToolIndex[id]
		if not i or i ~= (Config.ToolIndex[rp.tool] or 1) + 1 then return end
		local t = Config.Tools[i]
		if not RunManager.Spend(player, t.cost) then return end
		rp.tool = id
		if id == "ElectricClipper" then Progression.Award(player, "BuzzBuzz") end
		Shear.GiveTools(player)
		done()
	elseif kind == "helper" then
		local h = Config.Helpers[id]
		if not h or rp.helpers[id] then return end
		if not RunManager.Spend(player, h.cost) then return end
		rp.helpers[id] = true
		if id == "FluffBomb" then Progression.Award(player, "FluffBomber") end
		Shear.GiveTools(player)
		done()
	elseif kind == "carrier" then
		local i = Config.CarrierIndex[id]
		if not i or i ~= (Config.CarrierIndex[rp.carrier] or 1) + 1 then return end
		if not RunManager.Spend(player, Config.Carriers[i].cost) then return end
		rp.carrier = id
		Shear.Dress(player, player:GetAttribute("Class") or "Farmhand")
		done()
	elseif kind == "upgrade" then
		local u = upgradeDef(id)
		if not u then return end
		local level = rp.upgrades[id] or 0
		if level >= u.levels then return end
		if not RunManager.Spend(player, Config.UpgradeCost(u, level + 1)) then return end
		rp.upgrades[id] = level + 1
		done()
	elseif kind == "lift" then
		-- lifts come in order, like tools
		local i = Config.LiftIndex[id]
		if not i or i ~= (Config.LiftIndex[rp.lift] or 0) + 1 then return end
		if not RunManager.Spend(player, Config.Lifts[i].cost) then return end
		rp.lift = id
		done()
	elseif kind == "wagon" then
		local i = Config.WagonIndex[id]
		if not i then return end
		local w = Config.Wagons[i]
		if w.cur == "coin" then
			if rp.wagons[id] then return end
			if not RunManager.Spend(player, w.price) then return end
			rp.wagons[id] = true
			done()
		end
	end
end

function Economy.Init() end

function Economy.Start()
	local function read()
		for p, def in Config.Pastures do
			local work = workspace.Farm:FindFirstChild(def.folder):FindFirstChild("Working")
			local d = work:FindFirstChild("DropPad" .. p)
			if d then table.insert(drop, { part = d.DropZone, p = p }) end
		end
	end
	read()
	task.spawn(function()
		while true do
			task.wait(0.2)
			sellLoop()
		end
	end)
	RemoteGuard.Bind(Remotes.Get("Buy"), {
		minInterval = 0.15,
		validate = function(_, kind, id) return RemoteGuard.IsString(kind, 12) and RemoteGuard.IsString(id, 32) end,
		handler = buy,
	})
end

return Economy
