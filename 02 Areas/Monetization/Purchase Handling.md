---
type: note
tags: [monetization, code, library]
status: active
---

# Purchase Handling

Source `06 Attachments/scripts/scripting/Purchases.luau` (server). Rules: [[Monetization]].

## Wiring (pattern)
```lua
local purchases = Purchases.new({
	products = {
		[PRODUCT_COINS_SMALL] = function(player, data) Currency.Add(player, "coins", 5000) return true end,
	},
	passes = {
		[PASS_DOUBLE_COINS] = function(player, data) data.multipliers.coins = 2 end, -- idempotent: set, don't add
	},
	getData = function(userId) local p = profilesByUserId[userId] return p and p.Data end,
	save = function(player) dataService:Save(profilesByPlayer[player]) end,
})
purchases:Bind()                                           -- once, in the one purchases script
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, ok) purchases:OnPassPromptFinished(player, id, ok) end)
-- after a profile loads:   purchases:ApplyPasses(player)
-- on PlayerRemoving:       purchases:Forget(player.UserId)
```
The template data must contain `receipts = {}` ([[Data and Saving]]).

## Gifting (pattern, not run)
Make a developer product per gift tier. The client sends the chosen recipient UserId through a `RemoteGuard` remote and the server stores `pendingRecipient[buyer]` (validated: recipient is in the server and not the buyer). In the product handler, grant to the recipient's data and save both; if the recipient left, return `false` so Roblox retries later. Never let the client decide the recipient at grant time.

## Tested
With fake marketplace, profile and player objects: a receipt grants once and a retry returns Granted without granting again; a handler returning false or erroring gives NotProcessedYet; an unknown product or missing player/profile gives NotProcessedYet; an immediate save is requested after a grant; the receipt list is trimmed to the cap; `Bind` sets ProcessReceipt; passes apply for owned passes only, a prompt finishing applies the pass, ownership check errors count as not owned and are not cached.
Known limit: receipts older than the cap (default 200) are forgotten, so a very old receipt retried after 200 newer purchases could grant again. Roblox only retries receipts you have not confirmed, so this is unlikely.
Not tested: the real `MarketplaceService` (needs a published game and a real purchase), the gift flow, and the interplay with the real DataService save.

**Used in Make a Burger (2026-10-25):** the module runs in the match place with a pass (Vacuum Starter) and a gift product. The gift recipient is kept in the **buyer's** save (`pendingGift`), so a receipt retried after a rejoin still knows who it was for, and the grant writes to a **gift inbox** (a plain DataStore key per recipient, written with `UpdateAsync` and outside the session lock) that the recipient's save reads on load, so a friend who left mid-purchase still gets it. Tested in a Studio play test through a Studio-only BindableFunction hook (the ids were still 0): an inbox gift landed, a receipt granted once and its retry returned PurchaseGranted without granting again, a receipt with no recipient returned NotProcessedYet, and the pass prompt path applied the pass. Real purchases are still untested.

```lua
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
```

Related: [[Monetization]], [[Script Module Library]], [[Data Service Module]], [[Networking and Security]]
