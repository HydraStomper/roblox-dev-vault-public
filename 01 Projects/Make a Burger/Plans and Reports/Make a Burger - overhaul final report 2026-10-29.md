---
type: note
tags: [make-a-burger, report]
status: waiting-for-owner
---

# Make a Burger: 48-point overhaul, final report (2026-10-29)

Project: [[Make a Burger]]. Work log: `game/WORKLOG-2026-10-29.md`. Request: `review/2026-10-29/overhaul-request.txt`. Code docs: `game/DESIGN.md`.

**Before anything goes live: save and publish both places** (match and lobby). Everything below is installed in Studio but not published.

## Completed
- **Starter Pack** = the Mega Smasher only (no cash), 9 Robux. The Mega Smasher swings in the smash view, held in both hands, and smashes in one hit.
- **Upgrades are each player's own**, paid from the team's shared cash. One Upgrades window, as before.
- **Hand upgrades no longer touch the machines.** The Auto Smasher runs at its own fixed speed. How it is bought is unchanged.
- **Price shown = price paid.** The SELL prompt and the car's sign now include class bonuses. Before, they left them out.
- **Head Chef** chance 4% → 1%. Odds under 10% now show a decimal (1%, 1.3% with VIP).
- **Cars**: "Car coming!", then "Car is here! Sell before it leaves!", then the countdown. Cars come faster as the restaurant grows and in bigger parties.
- **Truck horn**: plays from the loading dock (3D). Loud nearby, softer across the kitchen.
- **Buy buttons open the purchase prompt directly**: the Starter card's BUY, BETTER LUCK (VIP), and the locked class slots.
- **Smash 3 at Once** shows three smaller patties under a smaller smasher.
- **Restock button** presses in on every click, and a new restock panel shows:
  - the price and any discount;
  - how much meat the truck brings;
  - why it is grey when you can't call it.
- **Store linked**: every game pass and developer product id from your images is in `Config`. Price buttons show your dashboard prices, then the live price Roblox returns.
- **Admin / developer panel**: a new dashboard in both places (details below).
- **Loading screen**: the Limitless Games logo (your white logo) in a soft band along the bottom, at its own shape.
- **Kenney audit**: written, nothing replaced (see Assets).

## Systems Changed
- **Upgrades**:
  - Levels live on each player (`Lvl_bucket`, `Lvl_smasher`, `Lvl_smashAmount`, `Lvl_cashBoost`). A player who rejoins the same server gets theirs back.
  - Machines, the grill pad and the products bought this match still belong to the restaurant.
- **Economy**: sale cash is worked out in one place (`Config.saleCash`), on the server and on both client displays.
- **Cars**:
  - The time between cars depends on how many machines you own and how many players there are.
  - So does how long a car waits. A car that leaves unserved lowers the cash multiplier, as before.
- **Tutorial**: each player can buy one Bucket level. The Conveyor's pad appears once anyone has a Bucket.
- **Staff "observers"**: staff who join a live match from the admin panel are hidden and left out of every player count:
  - car timing;
  - sale cash;
  - party size;
  - scenery traffic.
- **Classes**: see the Classes section.

## Balance Changes
Economy sim v4 (`economy/burger_economy_sim_v4.py`, results `economy/v4_final.txt`):
- **Faster Smasher**: 840 / 2,700 / 4,800 / 25,000 → **300 / 800 / 1,800 / 3,600**. All four levels now come before the Auto Smasher on the recommended path.
- **First Bucket** holds 4 (was 5).
- **Cash Boost**: x1.5 / 2.25 / 3.25 / 4.5 → **x1.75 / 2.75 / 4.25 / 6.25**.
- **Car gaps**:
  - 16–28 s at the start, down to 8–14 s with the whole auto line (was 20–40 s all match);
  - 0.6 more cars per extra player (was 0.35).
- **Car wait**: 90 / 75 / 60 / 50 / 40 s as the restaurant grows (was 90 / 80 / 70 / 60 / 50), and 5% less per extra player. Cars drive at speed 36 (was 30).
- **Head Chef**: 4% → 1%.
- **Results for an average kid**:

| Party | Match time |
|---|---|
| Solo | 40:39 → **30:33** (the vault aims for 25:00) |
| Slow kid, solo | 49:35 → 37:53 |
| 2 players | 26:36 |
| 3 players | 25:51 |
| 4 players | 28:29 |

  Teams finish in 0.85–0.93× the solo time: teamwork helps but is never a walkover.
- **Meat**: analysed, not changed (the 2026-10-28 cut stays).

## Multiplayer Changes
- **Shared money**: one team cash. Everyone's sales go in, every purchase comes out.
- **Individual upgrades**: each player buys their own levels at the party price, ×(1 + 0.2 per extra player). It is not multiplied by the number of players.
  - Two players buying at the same moment cannot spend the same cash.
  - Everyone sees "<name> bought <upgrade>".
- **Player-count scaling**:
  - the goal: +20% per extra player;
  - car frequency and waiting time;
  - the party size bonus in sale cash;
  - scenery traffic.
- Staff observers never count as players.

## Admin/Developer Panel
Open it with the DEV button (top left) or **F2**. Staff only:
- you are the owner;
- add more staff in `Config.Admins` as `[userId] = "admin"` or `"mod"`.

The server checks the role on every action. Dangerous actions ask "Are you sure?". Every action is recorded in an audit trail. Search finds any command.
- **Active Games**: every live server (match or lobby) with:
  - its players and how long it has been up;
  - FPS and memory;
  - for a match: status, match time, progress, cash, machines, cars served and missed, difficulty, cash multiplier.
- **Join Server**: from Active Games. You arrive hidden, as an observer.
- **Spectate**:
  - watch any player in this server, switch with < >, STOP;
  - the bar stays on screen with the panel closed;
  - it follows respawns, and moves on when the player leaves;
  - **Join + Watch** in Active Games joins another server and starts on that player.
- **Playback**: recorded matches (the newest 40, plus the one running now):
  - a top-down map of the restaurant with every player's dot;
  - play, pause, 1–8× speed and a seek bar;
  - a list of events (sales, purchases, cars, joins, staff actions, errors) that jumps to that moment;
  - follow one player.
- **Player management**: everyone in the server, with:
  - the team's shared cash shown apart from the player's **own** upgrade levels;
  - class, held food, passes, ping, time in server, wins and burgers;
  - every action for that player: teleport to, bring, respawn, freeze, walk speed, set class, give lobby cash, set upgrades, fill hands, reset progress.
- **Moderation**: kick, ban (days or forever), unban, and the audit trail of every staff action.
- **Gameplay testing**: force a win, jump to 90%, skip the tutorial, unlock all machines, upgrade the grill, free restock, replay the cutscene, teleports.
- **Economy testing**:
  - team cash +1k / 10k / 100k / 1M;
  - give or remove an amount, or set it;
  - a sale price check;
  - pass and product test grants.
- **Upgrade testing**: set any player's level, max them, reset them.
- **Class testing**: set a class, test the class odds by rolling (normal or VIP).
- **Cars**: call a car, send it away, 5 s left, sell now.
- **Items**:
  - spawn or remove meat;
  - fill the bin or the end tray;
  - fill someone's hands;
  - smash now;
  - clear the floor or the line.
- **Server controls**: message everyone, shut this server down (owner only).
- **Debugging**:
  - Logs by category (game, buy, admin, error, join), and error counts on the Overview;
  - a UI tab: open any window, test a notification, show the loading screen, the store ids;
  - an Audio tab: play every sound, set the group volumes on your own screen.

## Monetization
| Item | Kind | Id | Price shown first |
|---|---|---|---|
| VIP | Game pass | 2057999808 | R$199 |
| 2x Lobby Cash | Game pass | 2060716941 | R$149 |
| Extra Slot 1 | Game pass | 2058059788 | R$49 |
| Extra Slot 2 | Game pass | 2060375062 | R$75 |
| Starter Pack (Mega Smasher only) | Developer product | 3723496992 | R$9 |
| Auto Conveyor | Developer product | 3723497339 | R$29 |
| Cheaper Patty | Developer product | 3723497424 | R$39 |
| Gifts: VIP, 2x Lobby Cash, Extra Slot 1, Extra Slot 2 | Developer products | 3723497572, 3723497667, 3723497722, 3723497761 | same as the pass |

- With Managed pricing on, Roblox may show a lower regional price; the buttons show whatever Roblox returns, which is what the player pays.
- Receipts are counted once (by purchase id); passes are granted by the server.
- Nothing pay-to-win was added.

## Assets
- **Already Kenney** (your 2026-10-28 picks):
  - fridge, sink, dining sets, plants, ceiling lights, wall shelf, lamp posts, bench bins;
  - the three building types (recoloured);
  - the patty and the customer car;
  - the Mega Smasher (meat tenderizer);
  - the 18-piece cutscene set.
- **Kenney-style rebuilds**: everything else you see, including the stations, machines, truck, food in hand, the restaurant walls and the lobby.
- **Highway: now Kenney road tiles** (you said yes): two 2-lane rows with a median, white dashes, and a crossroad where the drive-thru lane crosses. 10 meshes uploaded. Scenery traffic drives in the new lanes (tested in Play).
- **Waiting for your yes** ([[Make a Burger - Kenney asset audit 2026-10-29]]):
  1. Kenney-style tunnel mouths at the map edge.
  2. A Kenney rug for the kitchen floor mat.
  3. Deleting the unused Vacuum models.

## Classes
- **Done (2026-10-28, you said "make them all")**: 10 classes in 5 rarities, spun in the lobby's Staff Room with lobby cash.
  - Odds now: Common 42%, Uncommon 29%, Rare 18%, Epic 10%, Legendary (Head Chef) **1%** (was 40 / 28 / 18 / 10 / 4), split evenly inside each rarity.
  - VIP: Rare, Epic and Legendary odds ×1.5.
  - Storage slots: 1, plus VIP, Extra Slot 1 and Extra Slot 2.
  - A guaranteed Rare or better after 10 spins without one.
- **No more classes are waiting** for your approval.

## Testing
- **Player counts**: one player, in Studio Play. The Studio test tool runs a single player, so 2–4 player play was simulated (sim v4), not played.
- **Scenarios tested, match**:
  - buying upgrades from shared cash;
  - sale price shown = price paid;
  - the car arrival notice and countdown;
  - restock panel states and fast clicks;
  - the Smash 3 at Once view and the Mega Smasher;
  - class odds.
- **Admin panel, match**:
  - Overview, Players, Active Games (this server), Playback of the live match (a recorded walk replayed);
  - a command with an input form ($1,000 added, HUD showed it);
  - a dangerous command refused without confirmation and run with it;
  - logs, the audit trail, the server's request limit;
  - the UI tab;
  - no script errors.
- **Admin panel, lobby**: opens, 52 commands, Overview shows the lobby and its pads. No script errors.
- **Not testable in Studio**:
  - joining other servers (teleports);
  - ban and unban;
  - the shared audit and replay storage (Studio has no data store access);
  - spectating someone else;
  - what a non-staff player sees.

  Please check these live with a second account.

## Remaining Issues (need you)
1. ~~**Make a Party window**: pick a look.~~ **Done**: you picked A, and the window is now the standard square window like every other screen. Tested in Play: it opens from a pad, and the size buttons and X work. The Figma draft still shows the round one until Figma calls are available.
2. ~~**Logo**~~ **Done**: you picked the white SVG. It was uploaded as `rbxassetid://98876289692898` and is on the loading screen in both places (seen in Play).
3. **Kenney swaps**: the highway is done; yes or no for each of the 3 items left under Assets.
4. **Admin panel look**: it is a new screen, so it uses the vault's round rules (round panels, pill buttons). Keep it, or make it square like the game's windows?
5. **Truck sound**: please listen in a play test. I cannot hear it.
6. **Match length**: solo is ~30.5 min against the vault's 25-min target. Tighten more, or keep it?
7. **Late meat**: does it still feel too fast after the 10-28 cut? Check in a play test.
8. **Small bug I found, not fixed**: the restock panel can say "Need $x more" when the free "never stuck" truck would actually come. A quick fix if you want it.
9. **Save and publish both places.**

## Vault References
- [[UI Style Guide]]: round rules (28 px panels, pill buttons), used for the new admin panel and for judging the Party window.
- [[UI Scaling and Anchor Rules]] and [[UI Layout Rules]]: the panel's scaling, safe areas and touch sizes.
- [[Game Feel]]: press feedback on every button, the restock press, the Mega Smasher swing.
- [[Kids Audience Rules]]: short words and one thing at a time in the HUD and notices.
- [[Economy and Balancing]]: the 25-minute target and party scaling ×(1 + 0.2 per extra player).
- [[Monetization]] and [[Purchase Handling]]: fair, never pay-to-win; receipts once; server-granted passes.
- [[Data and Saving]]: personal levels kept for a rejoin, the audit and replay stores.
- [[Scripting]] and [[Scripting Pitfalls]]: plain ModuleScripts, strict Luau, server authority, every remote checked.
- [[Asset Pack References]] and [[Kenney Low Poly]]: the Kenney audit.
- [[Sound Library]]: the truck horn and the sound mix.
