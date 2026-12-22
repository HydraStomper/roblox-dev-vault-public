---
type: area
tags: [area, monetization]
status: active
---

# Monetization

**Owner rules: fair, never pay-to-win, kid-safe, and no paid random items.** Money should make a good game more convenient or prettier, never make a free player feel stuck, shamed or tricked ([[Kids Audience Rules]]).

## Principles
1. **Everything that matters is reachable free.** Robux buys time-saving, convenience or cosmetics, never an exclusive power that free players can never get.
2. **Never pay-to-win.** No Robux-only damage, win conditions or leaderboard advantages. Competitive modes stay level.
3. **No pressure on kids.** No fake countdowns, guilt, flashing "buy now" popups, locked-door shaming, or auto-prompts that interrupt play. Purchase prompts only when the player taps a shop button or a clearly optional offer.
4. **Clear and honest.** Show exactly what the player gets (icon + short text) and the price. No hidden currencies or confusing bundles.
5. **Give first, ask later.** Players enjoy the game and earn rewards before any offer appears. No purchase prompts in the first session minutes.
6. **Value stays valuable.** Never make a passes' benefit worse later. Benefits last forever (passes) or for the whole term (subscriptions).
7. **No paid random items** (owner decision). Robux buys known items. Random rewards come only from free play, quests and daily rewards. If a future game ever needs paid random items, follow Roblox's policy: show all outcomes with exact odds before purchase and check `PolicyService:GetPolicyInfoForPlayerAsync()` (`ArePaidRandomItemsRestricted`) per player; the owner must approve this per game.

## What to sell
| Product | Use for | Examples |
|---|---|---|
| **Game pass** (one time) | Permanent perks | 2x coins, auto-collect, extra storage/slots, VIP area, pet slot, cosmetic aura, faster walk speed with a cap |
| **Developer product** (repeatable) | Consumables | Coin packs sized as "time saved" (15 min / 1 hr / 4 hr), 15 min boosts, skip/revive, gifts |
| **Subscription** (monthly) | Ongoing perks | Daily bonus claim + cosmetic + small boost; benefits last the whole term |
| **Private servers** | Play with friends | Dashboard setting, free or monthly Robux fee |
| **Gifting** | Buy for a friend | Developer product with a chosen recipient (see Purchase Handling) |

## Pricing structure
Use three tiers and tune with analytics ([[Analytics Plan]]): a small impulse item, a mid value pass, and a premium bundle. Start prices are conventions, not rules. Make the cheapest item feel worth it, and always make the mid tier the clear best value. Robux subscriptions have a platform minimum of 49 Robux.

## Shop design
- A single Shop screen with tabs (Passes, Boosts, Gifts) styled with the owner's UI ([[UI Style Index]]).
- Each card: big icon, one-line benefit, price, one Buy button, a "Owned" state with a checkmark.
- Show a free alternative nearby ("Earn this free in Zone 3") so free players see a path.
- Celebrate purchases with the full reward feedback ([[Game Feel]], [[Audio]]).
- A small, always-visible shop button; never full-screen popups on login.

## Policy and platform notes (from the Roblox docs, check again before launch)
- Developer products: set `MarketplaceService.ProcessReceipt` once, grant only when the receipt status allows, return `PurchaseGranted` only after granting ([[Purchase Handling]]).
- Game passes: check `UserOwnsGamePassAsync`, prompt with `PromptGamePassPurchase`; passes do not use `ProcessReceipt`. The docs state cross-game pass sales are disabled from May 30, 2026.
- Subscriptions: check status on the server (`GetUserSubscriptionStatusAsync`), one tier owned at a time, up to 50 per game, benefits must not be removed during the term, no sending players to buy elsewhere.
- Private servers: enable in the Creator Dashboard (Audience, Access Settings); players under 13 may be unable to join depending on their settings; not combinable with paid access.
- Roblox keeps no per-user purchase history for you; record what you need in the player's data ([[Data and Saving]]).

## Testing checklist
- A purchase is granted exactly once even if the receipt is retried.
- Rejoining restores pass benefits (`ApplyPasses` after the profile loads).
- A failed grant returns `NotProcessedYet` and the player is not charged-and-empty-handed.
- Passes owned before the player joins work.
- No prompt appears unless the player tapped a shop button.

Related: [[Purchase Handling]], [[Game Design]], [[Retention Systems]], [[Networking and Security]]
