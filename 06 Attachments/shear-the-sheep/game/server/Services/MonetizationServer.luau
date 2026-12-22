--!strict
-- MonetizationServer: passes, products and cosmetics, in both places. Time savers and looks only, nothing random, grants only in
-- ProcessReceipt. Ids are 0 until they are made in Creator Hub: Studio then grants on the spot so screens can be tested.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Lib = ServerScriptService:WaitForChild("Lib")
local Purchases = require(Lib:WaitForChild("Purchases"))
local RemoteGuard = require(Lib:WaitForChild("RemoteGuard"))
local Progression = require(script.Parent.ProgressionServer)
local Looks = require(script.Parent.LooksServer)

local Monetization = {}
local purchases: any

local function boost(data: any, id: string, minutes: number)
	data.boosts[id] = math.max(data.boosts[id] or 0, os.time()) + minutes * 60
end

-- VIP: a gold name tag. Looks only.
local function vipTag(player: Player)
	local head = player.Character and player.Character:FindFirstChild("Head")
	local pass = Progression.Passes[player.UserId]
	if not head or not pass or not pass.VIP or head:FindFirstChild("VipTag") then return end
	local b = Instance.new("BillboardGui")
	b.Name = "VipTag"
	b.Size = UDim2.fromScale(7, 1.4) -- in studs, so it never grows as you walk away
	b.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	b.MaxDistance = 80
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	t.TextColor3 = Color3.fromRGB(255, 214, 80)
	t.Text = "VIP " .. player.DisplayName
	t.Parent = b
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Parent = t
	b.Parent = head
end

local function applied(player: Player)
	Progression.Sync(player)
	vipTag(player)
	Looks.Refresh(player)
	local rm = script.Parent:FindFirstChild("RunManager")
	if rm then require(rm :: any).Refresh(player) end
end

-- a real purchase just went through: say thank you with the big celebration (Task B). Not when owned passes are re-applied on joining.
local function thanks(player: Player, name: string)
	Remotes.Get("Reward"):FireClient(player, "robux", name)
end

-- Revive only exists in a run (KnockoutServer)
local function knockout(): any
	local ko = script.Parent:FindFirstChild("KnockoutServer")
	return if ko then require(ko :: any) else nil
end

-- Analytics: every Robux purchase, and the Store funnel's last step when it was bought from the store
local function bought(player: Player, item: any)
	local Analytics = require(script.Parent.AnalyticsServer)
	if not item.revive and Analytics.Open(player, "Store", 600) then Analytics.Funnel(player, "Store", 3, item.id) end
	Analytics.Event(player, "Robux Purchase", item.price, item.id, if script.Parent:FindFirstChild("RunManager") then "Run" else "Lobby")
end

function Monetization.Init()
	local products: { [number]: any } = {}
	for _, p in Config.Products do
		if p.productId ~= 0 then
			products[p.productId] = function(player: Player, data: any)
				bought(player, p)
				if p.revive then
					local ko = knockout()
					if ko then ko.Revive(player) end
					return true
				end
				if p.spins then
					data.luckySpins = (data.luckySpins or 0) + p.spins -- Lucky Spins: free class spins with extra luck
				else
					boost(data, p.id, p.minutes)
				end
				applied(player)
				thanks(player, p.name)
				return true
			end
		end
	end
	for _, c in Config.Cosmetics do
		if c.productId ~= 0 then
			products[c.productId] = function(player: Player, data: any)
				data.cosmetics[c.id] = true
				applied(player)
				thanks(player, c.name)
				return true
			end
		end
	end
	local passes: { [number]: any } = {}
	for _, p in Config.Passes do
		if p.passId ~= 0 then
			passes[p.passId] = function(player: Player)
				local t = Progression.Passes[player.UserId] or {}
				t[p.id] = true
				Progression.Passes[player.UserId] = t
				applied(player)
			end
		end
	end
	purchases = Purchases.new({
		products = products, passes = passes,
		getData = Progression.DataByUserId,
		save = function(player: Player) Progression.Save(player) end,
	})
end

local function find(list: { any }, id: string): any
	for _, x in list do
		if x.id == id then return x end
	end
	return nil
end

-- Tapping a price in the store. Real prompts need real ids. In Studio, ids of 0 grant at once so the flow can be tested.
local function prompt(player: Player, kind: string, id: string)
	local data = Progression.Data(player)
	if not data then return end
	local Analytics = require(script.Parent.AnalyticsServer)
	local fromStore = Analytics.Open(player, "Store", 300)
	if kind == "pass" then
		local p = find(Config.Passes, id)
		if not p then return end
		if fromStore then Analytics.Funnel(player, "Store", 2, id) end
		if p.passId ~= 0 then
			MarketplaceService:PromptGamePassPurchase(player, p.passId)
		elseif RunService:IsStudio() then
			local t = Progression.Passes[player.UserId] or {}
			t[id] = true
			Progression.Passes[player.UserId] = t
			applied(player)
			thanks(player, p.name)
		else
			Remotes.Get("Toast"):FireClient(player, "Coming soon!", "info")
		end
	else
		local p = find(Config.Products, id) or find(Config.Cosmetics, id)
		if not p then return end
		local ko = if p.revive then knockout() else nil
		if p.revive and not (ko and ko.IsDown(player)) then return end -- only a knocked-out player can buy a revive
		if fromStore and not p.revive then Analytics.Funnel(player, "Store", 2, id) end
		if p.productId ~= 0 then
			if ko then ko.Buying(player, true) end
			MarketplaceService:PromptProductPurchase(player, p.productId)
		elseif RunService:IsStudio() then
			if ko then
				ko.Revive(player)
				return
			elseif p.spins then
				data.luckySpins = (data.luckySpins or 0) + p.spins
			elseif p.minutes then
				boost(data, id, p.minutes)
			else
				data.cosmetics[id] = true
			end
			applied(player)
			thanks(player, p.name)
		else
			Remotes.Get("Toast"):FireClient(player, "Coming soon!", "info")
		end
	end
end

function Monetization.Start()
	purchases:Bind()
	-- the Revive prompt closed without buying: the knockout countdown carries on
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, done)
		local ko = knockout()
		local plr = Players:GetPlayerByUserId(userId)
		local revive = find(Config.Products, "Revive")
		if ko and plr and not done and revive and productId == revive.productId then ko.Buying(plr, false) end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, ok)
		purchases:OnPassPromptFinished(player, id, ok)
		if ok then
			for _, p in Config.Passes do
				if p.passId == id then
					thanks(player, p.name)
					bought(player, p)
				end
			end
		end
	end)
	Progression.Loaded:Connect(function(player)
		purchases:ApplyPasses(player)
		vipTag(player)
		player.CharacterAdded:Connect(function()
			task.wait(1)
			vipTag(player)
		end)
	end)
	Players.PlayerRemoving:Connect(function(p) purchases:Forget(p.UserId) end)
	RemoteGuard.Bind(Remotes.Get("PromptBuy"), {
		minInterval = 0.5,
		validate = function(_, kind, id) return (kind == "pass" or kind == "product") and RemoteGuard.IsString(id, 32) end,
		handler = prompt,
	})
end

return Monetization
