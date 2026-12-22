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

function Monetization.Init()
	local products: { [number]: any } = {}
	for _, p in Config.Products do
		if p.productId ~= 0 then
			products[p.productId] = function(player: Player, data: any)
				boost(data, p.id, p.minutes)
				applied(player)
				return true
			end
		end
	end
	for _, c in Config.Cosmetics do
		if c.productId ~= 0 then
			products[c.productId] = function(player: Player, data: any)
				data.cosmetics[c.id] = true
				applied(player)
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
	if kind == "pass" then
		local p = find(Config.Passes, id)
		if not p then return end
		if p.passId ~= 0 then
			MarketplaceService:PromptGamePassPurchase(player, p.passId)
		elseif RunService:IsStudio() then
			local t = Progression.Passes[player.UserId] or {}
			t[id] = true
			Progression.Passes[player.UserId] = t
			applied(player)
		else
			Remotes.Get("Toast"):FireClient(player, "Coming soon!", "info")
		end
	else
		local p = find(Config.Products, id) or find(Config.Cosmetics, id)
		if not p then return end
		if p.productId ~= 0 then
			MarketplaceService:PromptProductPurchase(player, p.productId)
		elseif RunService:IsStudio() then
			if p.minutes then boost(data, id, p.minutes) else data.cosmetics[id] = true end
			applied(player)
		else
			Remotes.Get("Toast"):FireClient(player, "Coming soon!", "info")
		end
	end
end

function Monetization.Start()
	purchases:Bind()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, ok)
		purchases:OnPassPromptFinished(player, id, ok)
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
