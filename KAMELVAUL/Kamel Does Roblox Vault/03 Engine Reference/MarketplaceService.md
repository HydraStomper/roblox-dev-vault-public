---
tags: [roblox, engine-reference, monetization]
---

# MarketplaceService

Reference card for selling game passes and developer products. Prompts can start on **client or server**; granting rewards happens on the **server only**.

## What it's for
- **Game passes:** bought once, owned forever (VIP, 2x coins, a special tool).
- **Developer products:** bought again and again (coin packs, revives, skips).
- Showing the purchase pop-up, checking ownership, and getting told when a product was paid for.

## Key API

| Name | What it does |
|---|---|
| `PromptGamePassPurchase(player, gamePassId)` | Shows the buy pop-up for a game pass. |
| `PromptProductPurchase(player, productId)` | Shows the buy pop-up for a developer product. |
| `UserOwnsGamePassAsync(userId, gamePassId)` | `true` if they own the pass. Yields, can error. |
| `PromptGamePassPurchaseFinished` (event) | `(player, gamePassId, wasPurchased)`. Use it to give a pass perk right away in the same session. |
| `ProcessReceipt` (callback) | Roblox calls this on the server when a developer product is paid for. You grant the item and return a decision. |
| `GetProductInfoAsync(id, Enum.InfoType.Product)` | Name, price, icon of a product or pass (use `Enum.InfoType.GamePass` for passes). |
| `PromptProductPurchaseFinished` (event) | Only tells you the pop-up closed. **Never** grant items from this. |

`ProcessReceipt` must return one of:
- `Enum.ProductPurchaseDecision.PurchaseGranted`: you gave the item and saved it. Roblox stops asking.
- `Enum.ProductPurchaseDecision.NotProcessedYet`: something went wrong. Roblox will call again later (for example when the player joins again).

## Example: developer product receipt
`Script` in `ServerScriptService`. Uses the `DataService` module from [[Player Data Saving]]: `DataService.Get(player)` returns the loaded table and `DataService.Save(player)` returns `true` when the save worked. Only one script in the whole game may set `ProcessReceipt`; in a full game, use the `ReceiptService` from [[Developer Products and Receipts]] instead of this standalone version.

```lua
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService:WaitForChild("Services"):WaitForChild("DataService"))

local COINS_100_PRODUCT_ID = 0 -- put your developer product id here

local grants: { [number]: (data: any) -> () } = {
	[COINS_100_PRODUCT_ID] = function(data)
		data.Coins += 100
	end,
}

MarketplaceService.ProcessReceipt = function(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	local data = player and DataService.Get(player)
	if not data then
		-- Player left or data not loaded yet. Roblox will try again later.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local grant = grants[receiptInfo.ProductId]
	if not grant then
		warn("No grant function for product " .. receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- PurchaseId is unique per purchase. Saving it stops double grants.
	data.Purchases = data.Purchases or {}
	if data.Purchases[receiptInfo.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	grant(data)
	data.Purchases[receiptInfo.PurchaseId] = true

	if not DataService.Save(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
```

Checking a game pass on join (server):

```lua
local VIP_PASS_ID = 0 -- your game pass id

Players.PlayerAdded:Connect(function(player)
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, VIP_PASS_ID)
	end)
	player:SetAttribute("IsVIP", ok and owns or false)
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
	if wasPurchased and passId == VIP_PASS_ID then
		player:SetAttribute("IsVIP", true)
	end
end)
```

## Gotchas
- **Only one `ProcessReceipt` can exist.** Assigning it again in another script replaces the first one. Keep a single receipt script that routes every product ID.
- **Always return a decision.** If your function errors or returns nothing, the item isn't marked as granted and Roblox retries. Returning `PurchaseGranted` before you actually saved the item means the player can lose what they paid for.
- **Grant once per `PurchaseId`.** Receipts can be delivered more than once. Store the `PurchaseId` with the player's data and check it first. Trim old IDs if the list grows large.
- **Player may not be in the server.** Return `NotProcessedYet` and let Roblox retry.
- **Never trust the client** to say "I bought it". The client may call `PromptProductPurchase`, but only `ProcessReceipt` (server) proves payment.
- **Game passes have no receipt.** Check `UserOwnsGamePassAsync` on join (with `pcall`), cache the result, and also listen to `PromptGamePassPurchaseFinished` for buys during the session.
- **Studio purchases are test purchases.** No Robux is spent. Test the full flow there.
- **Newer API:** `MarketplaceService:BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, handler, filter?)` also exists. Its handlers return `Enum.ReceiptDecision` instead. Pick one approach; read the Creator Docs before mixing it with `ProcessReceipt`.
- **Deprecated:** `GetProductInfo` (use `GetProductInfoAsync`), `PlayerOwnsAsset` (use `PlayerOwnsAssetAsync`).

## Related
- [[Developer Products and Receipts]]
- [[Game Passes]]
- [[Safe Purchases]]
- [[Passes vs Products]]
- [[Shop System]]
