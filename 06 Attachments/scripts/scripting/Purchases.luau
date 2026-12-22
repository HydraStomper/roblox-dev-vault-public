--!strict
-- Purchases (SERVER): safe Robux purchase handling for developer products and game passes.
-- Needs the player's profile data table to contain:  receipts = {}   (list of granted PurchaseIds)
-- Grants are idempotent (a retried receipt never grants twice). Never grant from PromptProductPurchaseFinished.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

export type Receipt = { PurchaseId: string, PlayerId: number, ProductId: number, CurrencySpent: number? }
export type Config = {
	-- developer products: productId -> grant(player, data) returns true when the item was granted
	products: { [number]: (player: Player, data: any) -> boolean },
	-- game passes: passId -> apply(player, data). Must be safe to call every join (idempotent).
	passes: { [number]: (player: Player, data: any) -> () }?,
	getData: (userId: number) -> any?,          -- the loaded profile.Data for that user, or nil
	getPlayer: ((userId: number) -> Player?)?,  -- default Players:GetPlayerByUserId
	save: ((player: Player) -> ())?,            -- request an immediate save after a grant
	maxReceipts: number?,                       -- how many PurchaseIds to remember (default 200)
	marketplace: any?,                          -- override for tests
}

local Purchases = {}
Purchases.__index = Purchases

function Purchases.new(cfg: Config)
	return setmetatable({ _c = cfg, _mp = cfg.marketplace or MarketplaceService, _owned = {} :: { [number]: { [number]: boolean } } }, Purchases)
end

-- Decide a developer-product receipt. Returns an Enum.ProductPurchaseDecision.
function Purchases.ProcessReceipt(self: any, receipt: Receipt): Enum.ProductPurchaseDecision
	local D = Enum.ProductPurchaseDecision
	local cfg: Config = self._c
	local player = if cfg.getPlayer then cfg.getPlayer(receipt.PlayerId) else Players:GetPlayerByUserId(receipt.PlayerId)
	local data = cfg.getData(receipt.PlayerId)
	if not player or not data then return D.NotProcessedYet end -- Roblox retries later (e.g. when they rejoin)
	data.receipts = data.receipts or {}
	if table.find(data.receipts, receipt.PurchaseId) then return D.PurchaseGranted end -- already granted
	local grant = cfg.products[receipt.ProductId]
	if not grant then warn("[Purchases] no handler for product " .. receipt.ProductId) return D.NotProcessedYet end
	local ok, granted = pcall(grant, player, data)
	if not ok or granted ~= true then return D.NotProcessedYet end
	table.insert(data.receipts, receipt.PurchaseId)
	local max = cfg.maxReceipts or 200
	while #data.receipts > max do table.remove(data.receipts, 1) end
	if cfg.save then task.spawn(cfg.save, player) end
	return D.PurchaseGranted
end

-- Hook ProcessReceipt. Call ONCE, from the one server script that owns purchases.
function Purchases.Bind(self: any)
	self._mp.ProcessReceipt = function(receipt: Receipt) return self:ProcessReceipt(receipt) end
end

-- Pass ownership with cache. Errors count as "not owned" and are not cached.
function Purchases.OwnsPass(self: any, userId: number, passId: number): boolean
	local cache = self._owned[userId]
	if cache and cache[passId] ~= nil then return cache[passId] end
	local ok, owns = pcall(function() return self._mp:UserOwnsGamePassAsync(userId, passId) end)
	if not ok then return false end
	self._owned[userId] = self._owned[userId] or {}
	self._owned[userId][passId] = owns == true
	return owns == true
end

-- Call after the profile loads: applies every owned pass.
function Purchases.ApplyPasses(self: any, player: Player)
	local data = self._c.getData(player.UserId)
	if not data or not self._c.passes then return end
	for passId, apply in self._c.passes do
		if self:OwnsPass(player.UserId, passId) then apply(player, data) end
	end
end

-- Hook for MarketplaceService.PromptGamePassPurchaseFinished(player, passId, wasPurchased)
function Purchases.OnPassPromptFinished(self: any, player: Player, passId: number, wasPurchased: boolean)
	if not wasPurchased then return end
	self._owned[player.UserId] = self._owned[player.UserId] or {}
	self._owned[player.UserId][passId] = true
	local data = self._c.getData(player.UserId)
	local apply = self._c.passes and self._c.passes[passId]
	if data and apply then apply(player, data) end
end

function Purchases.Forget(self: any, userId: number) self._owned[userId] = nil end

return Purchases
