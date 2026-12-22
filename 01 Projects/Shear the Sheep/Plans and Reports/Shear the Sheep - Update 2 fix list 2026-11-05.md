---
type: note
tags: [project, roblox, inbox]
status: active
---

# Shear the Sheep: Update 2 fix list

The owner's list, word for word, sent 2026-11-05 with this note in their own words: "i dont like the sheep as of right now at all, make it feel a bit more realistic with the wool and the actual sheep model". It overrides the GDD where they conflict. See [[Shear the Sheep]].

The first build is done. Fix every issue below. These changes OVERRIDE the GDD wherever they conflict. Everything not mentioned stays as the GDD says. Keep the Stylized Low Poly style (use the `stylized-low-poly` skill if you have it), plain ModuleScripts in strict typed Luau, kids-first simplicity, and 30+ FPS on low-end phones.

## Before you start
Ask me all your questions together in one message, then work through the whole list without stopping. The one item that needs my input is the **class rolling system**, which must work like the one in my other game "Make a Burger" (built with a different AI). If you can open the Make a Burger place in Studio, inspect its rolling system directly. If not, ask me:
1. How a roll is triggered (button, proximity prompt, timer) and what it costs (Gems, free, cooldown)
2. What the roll animation looks like (spinning reel, slot machine, card flip, wheel) and how long it lasts
3. Rarity tiers, their colours and the odds for each class
4. What happens with duplicates
5. Whether there's a skip/fast roll, auto roll or pity system
6. Screenshots or a recording of it, if available

Note: rolls must only cost free in-game currency (Gems). No Robux rolls; paid random items are not allowed.

## Fixes

### World and builds
1. **Scale:** every build should be correct relative to the player (doors, fences, barns, shops, sheep). The player currently feels too small.
2. **Compact lobby:** shrink the lobby so everything is close together and visible from spawn.
3. **Clipping and holes:** fix every clipping build and every spot where the player can fall or walk under the map. Walk the whole map's edges to check.
4. **Remove the Farmer** NPC everywhere. The run now ends when the Mega Ram in the final area is fully sheared, which triggers the Farm Complete screen.
5. **Rename "Pasture"** everywhere (UI, signs, banners, code-facing labels the player sees) to **"Field"**, e.g. "FIELD 3/8" and "BLOSSOM FIELD UNLOCKED!".

### Billboard GUIs
6. Add clear BillboardGuis above every interactable: Wool Press ("SELL"), Barn ("UPGRADES"), queue pads ("PLAY" + player count), Class stand ("CLASSES"), Daily Reward, Group Reward, Index, and locked field gates (show the unlock price). Keep them short, big and readable on phones, and fade them in by distance.

### Lobby, party and runs
7. **Group reward button:** it doesn't work. Fix it so joining the group, then pressing it, grants the reward once, with clear feedback for success, already-claimed and not-in-group.
8. **New party flow:**
   - Step on a pad → a **Create Party** UI pops up
   - Choose party size: 1, 2, 3 or 4 players
   - A **Past Runs** button opens a list of the player's unfinished runs (field reached, progress %, date). They select one, then press Start.
   - After Start, a countdown begins on the pad and the party teleports in when it ends
   - Solo (1 player): the game starts after 3–5 seconds and teleports him in
   - Keep the UI simple, big and clear for kids
9. **Classes UI** shows only in the lobby, never in a run.

### Classes
10. Make classes clearer: each card shows the class name, rarity, look and perks in plain words.
11. Rebuild the class stand. It's too big and doesn't look good; make it smaller and nicer.
12. Add the **rolling system** (see the questions above), matching Make a Burger.

### Shearing and wool
13. **Wool never falls on the floor.** When wool is cut it flies straight into the player's basket with a satisfying arc and pop. Remove floor wool balls, magnet pickup and vacuum pickup, and repurpose or remove anything that depended on them.
14. **Click anywhere on the sheep to shear.** Any press or hold anywhere on the sheep removes the next tuft. The player never needs to aim at a specific spot. Keep the visual of the sheep getting balder patch by patch, and keep all the juice from the GDD feel checklist.

### Sheep
15. **Spread out the flock:** sheep currently gather in the middle. Sheep must stay spread across the whole field, each wandering within its own area, with small natural groups at most.

### Progression
16. **Unlock fields with cash:** the next field unlocks by paying X coins at its gate (price on the gate's billboard), instead of the 100% clear requirement. Set prices from the economy so each unlock feels earned but quick. Add a big unlock celebration.

### Barn (upgrades)
17. Replace the upgrades menu with a **Barn** in each run:
   - Tools hang on the wall in order. Each one can only be bought after the one before it.
   - Each tool has a **View** proximity prompt. Pressing it smoothly zooms the camera onto that tool and shows a clean buy card (name, stats, price, Buy / Back). Make the zoom feel really satisfying: eased tween, slight overshoot, the tool gently rotating or glowing, and a sound.
   - Locked tools look dimmed with a lock icon; owned tools show a check.
   - **Baskets** work the same way in the same Barn, on their own wall or shelf.
   - The coin upgrades (Sharpness, Snip Speed, etc.) also live in the Barn with the same view-and-buy flow.

### Shop
18. The **Shop** contains only Robux items (passes, boosts, cosmetics). Remove everything else from it.

### Index
19. Rename the Wool Book to **Index**. Add more entries: every sheep type, every wool mutation, and new fun mutation types (e.g. Chocolate, Bubblegum, Lava, Ocean, Neon, Cotton Candy), each with its own colour, effect and multiplier that fit the existing rarity curve.

### UI
20. **Fix UI scale** across every screen: 1920x1080 canvas, Scale values everywhere including UIStrokes, AnchorPoint 0.5, 0.5 on buttons and animated elements. Test on phone, tablet and PC through the Device Simulator.
21. **Fix the notifications UI.** Notifications should be clean, stack neatly, never overlap other UI, animate in and out smoothly, and auto-hide.
22. Any new UI comes only from my Vectors folder icons and matches the existing UI style. Show me the new frames before importing.

### Feel and onboarding
23. **Selling feels cooler:** a bigger Wool Press reaction (shake, squish, steam/fluff burst), a coin fountain toward the HUD counter, a rolling counter with rising pitch, and a bigger pop-up for big sales.
24. **Proper tutorial:** a short, guided first run with arrows and highlights, one step at a time: shear a sheep → wool fills your basket → sell at the Wool Press → buy your first tool in the Barn → unlock the next field. Use few words, show instead of tell, and let the player skip it on later runs.
25. **Faster start:** raise starting walk speed and early shear speed so the first minutes feel snappy. First coin should come in under 20 seconds.

## When done
Playtest a full solo run and a 2-player party run, test on phone through the Device Simulator, then give me a checklist of every item above marked done or not done, with screenshots of the lobby, party UI, class stand and roll, Barn view zoom, field gate and notifications. Don't mark anything done that you didn't actually test.
