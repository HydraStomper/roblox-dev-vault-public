---
type: note
tags: [design, retention]
status: active
---

# Retention Systems

Reasons to come back tomorrow, designed to be simple, fair and kid-friendly. Include these unless the owner says otherwise: daily rewards and streaks, quests and goals, collection/index, multiplayer co-op and leaderboards.

## Daily rewards and streaks
- One screen: a row of 7 days, today highlighted, a big **Claim** button. Day 7 is the biggest and most exciting.
- **Forgiving streaks.** Missing a day should not wipe progress; pause or drop back only one step, never to zero. No guilt text.
- Show a claim indicator (pulsing icon) on the HUD when a reward is ready ([[Game Feel]]).
- Use server time ([[Networking and Security]]); store `lastClaim` and `streak` ([[Data and Saving]]).
- Rewards should be useful to the loop (currency, boosts, a pet egg), not only cosmetic.

## Quests and goals
- Always **one main goal** in the tracker, plus up to 3 short side quests.
- Quests are quick (1 to 3 minutes), use verbs from the core loop, and teach unused features.
- Reward on completion with the full celebration. Auto-assign the next quest immediately so there is never a gap.
- Daily quests reset at a fixed server time; show time left simply.

## Collection / index
- A visible **Index** screen with silhouettes for undiscovered items, a progress bar ("12 / 40") and rewards at milestones (25%, 50%, 100%).
- Discovering something new gets a special pop ("New!") and fills its index slot with animation.
- Rarity is shown by color + stars, never only by text. Odds are visible and fair.
- Make duplicates useful (trade up, fuse, sell) so nothing feels wasted.

## Multiplayer co-op and leaderboards
- **Co-op by default:** players near each other help (shared boosts, group bonuses, shared bosses/wave rewards). Joining someone should always help both.
- **Leaderboards are light:** simple top lists (weekly), show the player's own rank prominently, and use categories so many kids can place well. Cache top lists, update every 30 to 60 s ([[Data and Saving]]).
- Simple social: emotes, high-fives, easy party/friends join. Keep chat features safe and follow Roblox policy.

## Events and updates
Plan a content cadence: small updates often (new pet, area, quest chain), a seasonal event with a limited-time collection. Announce in the lobby/HUD with a clear banner. Never use FOMO pressure tactics on kids ([[Kids Audience Rules]]).

## Implementation notes
Each system is a server service with a profile section, one remote to claim/complete (through `RemoteGuard`), and a Signal for UI updates ([[Script Module Library]]).

Run in Make a Burger (2026-10-25): daily rewards (UTC day numbers, a pausing streak, the week restarting after day 7) and weekly leaderboards (one OrderedDataStore per board per week, weeks starting Monday 00:00 UTC, the lobby caching the top 100 and finding the player's rank in it, "100+" outside). Tested in Studio with in-memory stores.

Related: [[Game Design]], [[Core Loop and Progression]], [[Monetization]]
