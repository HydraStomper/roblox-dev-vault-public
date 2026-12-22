---
type: note
tags: [shear-the-sheep, plan]
---

# Shear the Flock: Update 3 fix and feature list

Owner's list from 2026-11-06, lightly condensed: the exact wording is in the session transcript named in [[Shear the Sheep Handoff]]. It overrides the GDD and earlier updates wherever they conflict. Project note: [[Shear the Sheep]].

## 1. Urgent: map holes and invisible blocks
1. Patches on the floor where the player can fall or walk under the map. Find and fix every one by walking the full map, all field edges and all building bases.
2. Remove the invisible blocks that let the player go up or down, whether or not they were intentional.

## 2. Barn and Wool Press placement
3. In every field the Barn and the Wool Press always sit next to each other as a pair. If you move one, move both.
4. They must never touch or cover the road or path, and must always face the path.
5. Only one sell area per Wool Press. Remove the duplicate sell zone.

## 3. Selling feel
6. Dropping and selling wool looks way cooler: wool streams from the basket into the press in arcs, the press squishes and shakes with a fluff or steam burst, a coin fountain flies to the HUD money counter, the counter rolls up with rising pitch, and big sales get a bigger pop-up and sound.
7. When the basket is full, clearly tell the player to go sell (HUD message plus floor arrow to the press) and block shearing until they do.

## 4. Board-style shops
8. Shears, baskets, upgrades and the gamepass board each use one proximity prompt for the whole board.
9. Pressing it zooms the camera smoothly onto the board and shows the first item with a clean card (name, stats, price, Buy). Left and Right arrows move between items, with the camera gliding and the card animating.
10. Keep the order rule: shears and baskets only after the one before them; locked items look dimmed with a lock.

## 5. Ladders, platforms and wagons
11. Buyable ladders or platforms to reach high wool on tall sheep, sold on a board in the Barn.
12. Wagons: keep only the Tractor model. Remove every other extra wagon model. The tractor works as a buyable upgrade: drivable, carries wool, sells at the Wool Press.
13. Any wagon tied to a gamepass or dev product stays as a reskin of the tractor.

## 6. Gem Perks and shops in the lobby
14. Replace the Gem Perks prompt with a proper, clear UI in the lobby (big button and panel with perk cards, levels and costs).
15. Put the gamepass shop in the lobby too. Dev products that only work in a run show as locked in the lobby with the label "In Game".

## 7. VIP prompt, custom prompts, billboards
16. Move the "Get VIP" prompt onto the golden sheep.
17. Replace every default proximity prompt with a custom prompt UI that matches the game's UI style (icons only from the Vectors folder).
18. All prompt UIs and BillboardGuis are correctly scaled, do not grow as the player moves away, and disappear beyond a set distance.

## 8. Runs: end, leave, continue
19. When a run finishes, show Play Again and Leave. Play Again resets the run and creates a brand-new one; Leave returns to the lobby.
20. When a player continues an old run, turn off the teleport or intro to the stage they ended at. They load straight in where they left off.

## 9. Cutscenes and the end goal
21. Opening cutscene (first run only, skippable afterwards): the player meets a farmer who has no wool left and promises to get him wool. The camera sweeps across the whole map, showing every field and the bigger sheep, and ends on the Vault at the summit, clearly showing the reward.
22. Ending: when the game is completed, a second cutscene shows the Vault opening with riches inside (gold, gems, coins spilling out, light rays, celebration), then the Game Complete UI with run stats, Play Again and Leave.

## 10. Tutorial and guidance
23. The tutorial shows only for new players, in this order: shear a sheep, sell, buy the first basket and a shear upgrade, shear again, done.
24. After it completes, remove all guidance arrows.
25. Idle helper: if a player wanders without doing anything useful for a set time, bring the floor arrow back pointing to their next action, then hide it once they act.

## 11. Objectives and daily reward
26. Objectives: short goals on the HUD with small rewards and a satisfying complete animation.
27. Auto-open the Daily Rewards frame on join for players who have not claimed today.

## 12. Fluff Bomb
28. Debug it: bought, equipped, thrown, pops wool off sheep in its radius, with working cooldown, VFX and sound. Test in play mode.

## 13. First person, HUD and shearing
29. Lock the player in first person during runs. The lobby stays third person.
30. Alt frees the cursor, with a clear indicator; Alt again re-locks.
31. Rebuild the run HUD to match the owner's reference image: same layout, same look for the hotbar, a timer, and clear money. Only Vectors icons and the existing UI style.
32. Rebuild shearing like the owner's video: the wool about to go is highlighted when aiming, removal is clearer and smoother, clicking anywhere on the sheep still works.
33. Shears get first-person viewmodels with idle sway, snip, hold-to-cut, equip and unequip, and a basket-full shake.

## 14. Admin panel (owner only)
34. Expand the panel, checked on the server: reset all stats (self, a player, or everyone), ban, unban and kick, spectate, replay of the last X minutes, join any running server, give or remove coins, gems, items and classes, set field progress, unlock all fields, teleport to or bring a player, fly and noclip, announcements, force-end or restart a run, spawn sheep and mutations, set time or weather if it exists, a log of admin actions, anything else useful.
35. Secure every admin remote server-side.

## 15. Mobile
36. The whole game is playable on mobile: first-person controls, shearing by tap and hold, hotbar, board arrows, prompts, tractor driving, ladders, all UI scaled. Test through the Device Simulator on phone and tablet sizes.

## When done
Playtest a new-player run, a continued run, a full completion and mobile. Then a checklist of every numbered item marked done or not done, with screenshots of: Barn and Press pairs, the board shop with arrows, the HUD next to the reference, first-person shearing with highlight, the Gem Perks UI, the lobby shop, the admin panel, and both cutscenes. Do not mark anything done that was not tested.
