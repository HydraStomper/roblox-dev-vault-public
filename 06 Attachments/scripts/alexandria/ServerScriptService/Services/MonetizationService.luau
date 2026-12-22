--!strict
-- MonetizationService (server): Robux passes and coin packs (Shared.StoreConfig). The ONLY script that sets
-- MarketplaceService.ProcessReceipt. Passes: once the profile loads, and right after a purchase, every owned pass sets
-- the player attribute "Pass_<key>" = true; other systems only read those attributes. A pass bought here is also kept
-- in the profile (data.passes) so a rejoin never depends on Roblox's ownership cache.
-- Coin packs and offers: granted exactly once per PurchaseId (data.receipts), saved, and only then PurchaseGranted.
-- Offers: Starter (once: coins + data.starter, attribute "Starter" read by PaintService for the Starter Green paint
-- and green flames) and Rush (data.rushLeft += 15 min; attribute "RushLeft" counts down each second of play).
-- Premium: attribute "Premium" from MembershipType (PlayerData.AddCoins gives +10% earned coins).
-- "Store" remote: client -> { kind = "pass" | "pack" | "premium", key } asks for a prompt (known items only);
-- server -> { type = "Bought", key, coins? } after a grant, for the celebration.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerData = require(script.Parent.PlayerData)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StoreConfig = require(ReplicatedStorage.Shared.StoreConfig)

local MAX_RECEIPTS = 200 -- shortcut: older PurchaseIds are forgotten; Roblox only retries unconfirmed receipts, so fine
local D = Enum.ProductPurchaseDecision

local MonetizationService = {}
local remote: RemoteEvent
local ownsCache: { [number]: { [string]: boolean } } = {} -- userId -> pass key -> owns. Lookup errors are not cached.

local function passById(id: number): StoreConfig.Pass?
	for _, p in StoreConfig.PASSES do if p.id ~= 0 and p.id == id then return p end end
	return nil
end

local function packById(id: number): StoreConfig.Pack?
	for _, p in StoreConfig.PACKS do if p.id ~= 0 and p.id == id then return p end end
	return nil
end

local function ownsOnRoblox(player: Player, pass: StoreConfig.Pass): boolean
	local cache = ownsCache[player.UserId] or {}
	ownsCache[player.UserId] = cache
	if cache[pass.key] ~= nil then return cache[pass.key] end
	if pass.id == 0 then return false end
	local ok, yes = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id) end)
	if not ok then return false end
	cache[pass.key] = yes == true
	return yes == true
end

-- after the profile loads: every pass the player owns
local function applyPasses(player: Player)
	local data = PlayerData.Get(player)
	if not data then return end
	for _, pass in StoreConfig.PASSES do
		if data.passes[pass.key] == true or ownsOnRoblox(player, pass) then player:SetAttribute("Pass_" .. pass.key, true) end
	end
end

local function grantPass(player: Player, pass: StoreConfig.Pass)
	local cache = ownsCache[player.UserId] or {}
	ownsCache[player.UserId] = cache
	cache[pass.key] = true
	player:SetAttribute("Pass_" .. pass.key, true)
	local data = PlayerData.Get(player)
	if data then
		data.passes[pass.key] = true
		task.spawn(PlayerData.Save, player)
	end
	remote:FireClient(player, { type = "Bought", key = pass.key })
end

local function offerById(id: number): StoreConfig.Pack?
	for _, p in StoreConfig.OFFERS do if p.id ~= 0 and p.id == id then return p end end
	return nil
end

-- profile -> attributes for the offers (on load, and after a grant)
local function applyOffers(player: Player, data: { [string]: any })
	player:SetAttribute("Starter", data.starter == true)
	player:SetAttribute("RushLeft", math.max(0, math.floor(tonumber(data.rushLeft) or 0)))
end

local function grantPack(receipt: any, pack: StoreConfig.Pack?): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = if player then PlayerData.Get(player) else nil
	if not player or not data or not pack then return D.NotProcessedYet end -- Roblox retries later (e.g. on rejoin)
	local receipts = data.receipts :: { string }
	if table.find(receipts, receipt.PurchaseId) then return D.PurchaseGranted end -- a retry: already granted
	if pack.key == "Starter" then data.starter = true end -- a second Starter (two prompts at once) still pays its coins
	if pack.key == "Rush" then data.rushLeft = math.max(0, tonumber(data.rushLeft) or 0) + StoreConfig.RUSH_SECONDS end
	applyOffers(player, data)
	if pack.coins > 0 then PlayerData.AddCoins(player, pack.coins, "bonus") end
	table.insert(receipts, receipt.PurchaseId)
	while #receipts > MAX_RECEIPTS do table.remove(receipts, 1) end
	remote:FireClient(player, { type = "Bought", key = pack.key, coins = pack.coins })
	-- not saved yet: say NotProcessedYet. The grant and its receipt stay in memory, so the retry returns Granted unpaid.
	if not PlayerData.Save(player) then return D.NotProcessedYet end
	return D.PurchaseGranted
end

function MonetizationService.Init()
	remote = Remotes.Init({ "Store" }):FindFirstChild("Store") :: RemoteEvent
	MarketplaceService.ProcessReceipt = function(receipt: any)
		local ok, result = pcall(grantPack, receipt, packById(receipt.ProductId) or offerById(receipt.ProductId))
		if not ok then warn("[Monetization] receipt error:", result) return D.NotProcessedYet end
		return result
	end
end

function MonetizationService.Start()
	local function watch(player: Player)
		if player:GetAttribute("DataLoaded") ~= true then player:GetAttributeChangedSignal("DataLoaded"):Wait() end
		applyPasses(player)
		local data = PlayerData.Get(player)
		if data then applyOffers(player, data) end
		player:SetAttribute("Premium", player.MembershipType == Enum.MembershipType.Premium)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerMembershipChanged:Connect(function(player: Player)
		player:SetAttribute("Premium", player.MembershipType == Enum.MembershipType.Premium)
	end)
	-- Rush Boost counts down only while playing (saved left time, so a rejoin keeps the rest)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local data = PlayerData.Get(player)
				local left = if data then tonumber(data.rushLeft) or 0 else 0
				if data and left > 0 then
					data.rushLeft = math.max(0, left - 1)
					player:SetAttribute("RushLeft", data.rushLeft)
				end
			end
		end
	end)
	for _, p in Players:GetPlayers() do task.spawn(watch, p) end
	Players.PlayerRemoving:Connect(function(p) ownsCache[p.UserId] = nil end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
		local pass = passById(id)
		if bought and pass then grantPass(player, pass) end
	end)

	-- the client asks to open a prompt; only for a known, created item, and never for a pass already owned
	RemoteGuard.Bind(remote, {
		minInterval = 1,
		validate = function(_, msg: any)
			return type(msg) == "table" and (msg.kind == "premium" or ((msg.kind == "pass" or msg.kind == "pack") and RemoteGuard.IsString(msg.key, 32)))
		end,
		handler = function(player: Player, msg: any)
			if msg.kind == "pass" then
				local pass = StoreConfig.pass(msg.key)
				if pass and pass.id ~= 0 and player:GetAttribute("Pass_" .. pass.key) ~= true then
					MarketplaceService:PromptGamePassPurchase(player, pass.id)
				end
			elseif msg.kind == "premium" then -- only from a tap on the Premium card
				if player:GetAttribute("Premium") ~= true then MarketplaceService:PromptPremiumPurchase(player) end
			else
				local pack = StoreConfig.pack(msg.key) -- coin packs and offers
				if pack and pack.id ~= 0 and not (pack.key == "Starter" and player:GetAttribute("Starter") == true) then
					MarketplaceService:PromptProductPurchase(player, pack.id)
				end
			end
		end,
	})

	-- Studio only: a hook to test grants without real purchases (ServerStorage.MonetizationTest:Invoke(op, ...))
	if RunService:IsStudio() then
		local hook = Instance.new("BindableFunction")
		hook.Name = "MonetizationTest"
		hook.OnInvoke = function(op: string, player: Player, arg: any): any
			if op == "pass" then
				local pass = StoreConfig.pass(arg)
				if pass then grantPass(player, pass) end
				return player:GetAttribute("Pass_" .. arg)
			elseif op == "receipt" then -- arg = { key, purchaseId }
				return grantPack({ PlayerId = player.UserId, PurchaseId = arg.purchaseId }, StoreConfig.pack(arg.key)).Name
			elseif op == "coins" then -- arg = { n, kind }: returns the amount actually added
				return select(2, PlayerData.AddCoins(player, arg.n, arg.kind))
			elseif op == "rejoin" then -- forget attributes and cache, then apply as on load
				for _, pass in StoreConfig.PASSES do player:SetAttribute("Pass_" .. pass.key, nil) end
				player:SetAttribute("Starter", nil)
				player:SetAttribute("RushLeft", nil)
				ownsCache[player.UserId] = nil
				applyPasses(player)
				local data = PlayerData.Get(player)
				if data then applyOffers(player, data) end
				return true
			elseif op == "premium" then -- arg = true/false: force the membership flag for a test
				player:SetAttribute("Premium", arg == true)
				return true
			end
			return nil
		end
		hook.Parent = ServerStorage
	end
end

return MonetizationService
