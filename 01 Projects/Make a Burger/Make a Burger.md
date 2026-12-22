---
type: project
tags: [project, roblox, simulator]
status: active
---

# Make a Burger

## Goal
A first-person fast-food incremental game for kids of all ages where players make, wrap and sell burgers until their restaurant earns the money goal, smooth and satisfying on a low-end phone at 30+ FPS.

## Game Brief (the owner's GDD is the source: `C:\Users\PC\Downloads\Make a Burger GDD.pdf`)
- Concept: a fired fast-food worker opens their own restaurant to prove the boss wrong.
- Core loop (as the owner described it, with the 2026-10-25 and 2026-10-26 reworks): click the restock button -> truck drops meat -> grab one piece at a time (click or E; hands, then Bucket) -> smash (hold to press, move the mouse, let go to lift) -> grill (~8 s, lights) -> wrap (4 directional folds) -> sell at the drive-thru (one friend-avatar car at a time; it buys every wrapped burger you hold, and leaves after 75 s, lowering the cash multiplier a bit) -> buy upgrades and machines -> money goal.
- Long-term goal: earn the money goal (`Config.MONEY_GOAL`, $1,000,000 solo; goal, machine and grill prices x(1 + 0.2 per extra player); each player's own upgrades cost the solo price since 2026-10-30).
- Audience: kids of all ages, extremely simple and clear ([[Kids Audience Rules]])
- Systems:
  - Cash: $400 per wrapped burger, more with Cash Boost, x the cash multiplier (1, minus 0.05 per car that left unserved); the first sale adds $1,000.
  - Machines, one buy pad at a time: Conveyor, Auto Smasher, Auto Grill, Auto Wrap. The three auto machines run their own short conveyor: it takes raw meat from the meat pile outside, comes in through a hatch in the east wall, and wrapped burgers come out on the end tray. Before all three are owned, the food drops on the floor after the last machine.
  - Upgrades: Bucket x6 (replaced Carry More), Faster Smasher x4, Smash 3 at Once, Cash Boost x7 (x4 until 2026-10-30). The Vacuum was removed (2026-10-26). **Owner, 2026-10-29: upgrades are each player's own** (every player buys their own levels from the team's shared cash; since 2026-10-30 at the solo price, before that x(1 + 0.2 per extra player)); machines, the grill pad and match products stay the restaurant's and keep the party price. The Auto Smasher runs at its own fixed speed.
  - Food on the floor: Q (or the DROP button on phones) drops the top item, and holding it keeps dropping; click or tap a piece, or press E near it, to grab one.
  - Lobby: party pads, daily rewards, weekly leaderboards (window, menu boards in the world, top-player statues), co-op bonus.
  - Store: nothing sold for now; the Shop says "Coming soon!" (no cosmetics, no cash packs). **Changed 2026-10-28 by
    the owner** (see the log): passes VIP, 2x Lobby Cash, Extra Slot 1, Extra Slot 2; dev products Starter Pack (9 R$,
    the Mega Smasher), Auto Conveyor, Cheaper Patty.
  - Classes (owner, 2026-10-28): spun in the lobby with lobby cash (odds shown, pity), used in every match.
  - **Owner overrides of vault rules for this game (2026-10-28, asked and confirmed):** the cutscene and the tutorial
    play EVERY match (vault Onboarding: never replay); the Starter Pack shows a visible countdown for the player's first
    6 minutes of play (vault Monetization/Kids: no countdowns or spending pressure); paid boosts count on the Fastest
    Win board (vault: no Robux leaderboard advantage).
- Assumptions the AI made: one shared co-op restaurant per party (1-4), fresh kitchen every match; generic red/yellow fast-food look with no real brand.
- Technical design: `game/DESIGN.md` in the build workspace (places, build chains, world, state, remotes, services, controllers, model pipeline). Rewritten for the rework on 2026-10-26.

## Core loop
Timings for an average kid on a phone (economy simulator v2):
- 30 seconds: make and sell a burger, watch money pop. The first sale buys the Conveyor.
- 5-12 minutes: hand upgrades (Bucket, Faster Smasher, Cash Boost), then the Auto Smasher at ~7.5 min and the Auto Grill at ~11.5 min.
- 25 minutes: full automation (Auto Wrap at ~16 min) and the win at ~25 min. A kid at 60% speed wins in ~34 min. (Simulator v2 still had the Vacuum after the Auto Wrap; without it the last stretch may be a little slower.)

## Scope
- In scope: lobby + party, backstory cutscene, tutorial, the loop above, upgrades, friend-avatar customers, PC/phone/tablet.
- Out of scope: cosmetics, paid random items, enemies.

## Style choices
Every model laid out in all vault styles, owner picks one each ([[Style Selection Round]]). Picked 2026-10-25 on the picks page. Overviews: `06 Attachments/style-round/<model>/`.

| Model | Chosen style | Notes |
|---|---|---|
| Restock button | [[Low Poly Kitchen]] | Owner: make the button more round and give it a really good press animation |
| Delivery truck | [[Low Poly Kitchen]] | |
| Raw meat | [[Cartoon Furniture]] | Also used for the meat pile |
| Burger smasher | [[Glossy Soft 3D]] | Existing vault set (`06 Attachments/burgers/burger_smashers.blend`) |
| Patty | [[Cartoon Furniture]] | |
| Auto smasher | [[Cartoon Furniture]] | |
| Grill | [[Glossy Soft 3D]] | |
| Burger | [[Cartoon Furniture]] | |
| Auto grill | [[Cartoon Furniture]] | |
| Wrap station | [[Cartoon Furniture]] | |
| Wrapped burger | [[Cartoon Furniture]] | |
| Auto wrap | [[Cartoon Furniture]] | |
| Drive-thru window | [[Cartoon Furniture]] | |
| Customer car | [[Cartoon Furniture]] | |
| Conveyor | [[Glossy Soft 3D]] | |
| Bucket | [[Cartoon Furniture]] | |
| Vacuum | [[Cartoon Furniture]] | |
| Restaurant kit | [[Cartoon Furniture]] | |
| First-person hands | [[Low Poly Medieval Tavern]] | Owner: look like Roblox hands (blocky segmented fingers, reference image 2026-10-25) coloured from the player's own avatar |

**Round 2 picks** (owner, 2026-10-26, on the picks page):

| Model | Chosen style | Notes |
|---|---|---|
| Tree, lamp post, hedge wall, fridge | [[Low Poly Kitchen]] | |
| Machine buy pad | [[Stylized Painted Crystal]] | |
| Wall restock button | [[Stylized Painted Crystal]] | Owner: crystal shapes, but the colours of [[Cartoon Furniture]] |
| Diner shop, garage, corner store, fuel canopy, billboard, guard rail, fuel sign tower, bench and bin | [[Cartoon Furniture]] | |
| Table and stools, sink, wall shelf, potted plant, ceiling light, wall clock and poster, hanging station sign | [[Cartoon Furniture]] | |
| Auto line start and end trays | [[Cartoon Furniture]] | Built as two models so scripts find each tray |
| Lobby shop front, fence, party pad, leaderboard menu board, statue plinth, spawn pad | [[Cartoon Furniture]] | |

Mixed families (pointed out per [[Level and Scene Assembly]]): mostly Cartoon part-based, with Glossy Soft 3D on the grill, conveyor and smasher, and flat-colour low poly (Kitchen) on the restock button and truck. Glossy and Cartoon both use rounded shapes and sit well together; the faceted Kitchen pieces are the ones to watch next to Cartoon props.

## UI decisions (owner, 2026-10-25)
- Figma: the reference file `W6PpAXEYROE3EeQcNeed75` ran out of Figma calls (Starter plan), so the UI was built in the owner's draft **"Make a Burger UI"** (`uNSKtWHiV97MgNNfsmxqv4`, ASect team): 18 frames plus a 53-icon component library. The owner approved all frames on 2026-10-25.
- Screens this pass: match, lobby, and cutscene + tutorial. In-world 3D labels are not restyled yet.
- Missing icons: the owner compared renders of the game's models with flat drawings and picked **all flat** (2026-10-25). The 12 flat SVGs are in `06 Attachments/ui-icons/new/flat/` (raw meat, patty, wrapped burger, smasher, grill, conveyor, auto smasher, auto grill, auto wrap, truck, bucket, vacuum). The renders stay in `06 Attachments/ui-icons/new/renders/` but are not used.
- Vacuum Starter pass: placeholder R$ 99 (balance later).
- Lobby cash: a second currency, earned by completing a match. Daily rewards (7 days) and group rewards pay lobby cash, and lobby items to buy come later.
- Leaderboard: weekly, three tabs (wins, fastest times, burgers made), own rank shown.
- Co-op bonus: +10% cash per friend in the party, shown as a HUD badge.
- Group rewards window: lobby only.

## Rework from the owner's on-screen review (2026-10-25)
Everything made without the owner's check gets redone and shown as options to pick from (3-4 per item, like the Style Selection Round): station signs, auto buy buttons, the restock button, prompts, crosshair, tutorial arrows, lobby and map builds, leaderboard boards.

**Lobby**
- Small and compact, no extra grass. New layout, builds and lighting, more appealing.
- Fix: the shop looks plain, the arches hide it, the pads are too far.
- Real arrows instead of the faint guide beam.
- Fix the close buttons on Settings, Group and Leaderboard.
- Leaderboard boards in the world.

**Leaderstats** (both places): Wins first, then Cash (lobby cash in the lobby, match cash in the match).

**Match: interior**
- The kitchen line (grill, smash, wrap, sell) stays where it is.
- The auto machines get their own line on the other wall. The player puts **raw meat** on the start tray. It goes through Auto Smasher > Auto Grill > Auto Wrap and drops on the floor after the last machine owned. With all three, wrapped burgers pile up on an end tray.

**Match: carrying and selling**
- Q drops an item.
- **Bucket replaces Carry More**: each Bucket level lets you hold more of anything.
- Smash 3 at Once shows two exact copies of the main patty, one left and one right, doing the same thing.
- Cars come one at a time at random, 30-60 s apart, sooner in bigger parties. No set order: the car takes every burger you hold and shows what you will earn first. (2026-10-29: now 16-28 s apart at the start down to 8-14 s with the whole auto line, sooner with every player present, and they wait 90 s early down to 40 s late, 5% less per extra player.)

**Match: goal and HUD**
- Goal $1,000,000, balanced for a match of about 25 minutes.
- Remove LEAVE and the sound button. Players get back to the lobby only from the win screen.
- A proper crosshair instead of the cursor dot, and an "ALT to release mouse" hint.
- The red restock button is clicked, not a prompt. Other prompts get a nicer design; not everything has to be a prompt.
- The Vacuum pass button should feel more pressable.

**Match: tutorial and world**
- Clearer tutorial: a big bouncing 3D arrow, arrows on the floor, and a glow outline on the next thing to use.
- Outside: no baseplate. Parking lots, building walls so players cannot run far, and cars driving around.

**Dev panel**: owner only.

**Review sheet 1 picks** (built in the match place at x 600 by `game/review/ReviewSheet1.luau`, 4 options each):
- Station signs: **D hanging tag** (red tag on two chains, icon above a white word)
- Auto machine buy buttons: **B floor pad + ghost** (glowing pad, see-through machine preview, price board; click to buy)
- Restock button: **B wall mushroom** (big red button in a yellow and black frame on the wall, sign above; click it). Owner: the button itself is **round** (a dome), not a flat cylinder.
- Prompts: **C round icon** (big round icon with a green ring, small key in the corner, label below)
- Crosshair: **C ring + dot**
- Tutorial: **C green** (green arrow with a white outline, glowing green floor arrows, green glow)

**Review sheet 2 picks (lobby)** (built in the lobby place at x 400-640 by `game/review/ReviewLobby.luau`):
- Lobby layout: **A Shop front** (restaurant front with striped awnings, the four pads in a row before it, burger statues, fenced checker plaza, leaderboards on the sides)
- Leaderboard boards: **C menu board** (dark menu board hanging in a frame, yellow text)
- Lighting: **bright day** (clear noon sun, strong colours)

**Review sheet 2-3 picks (match)**:
- Outside: **C Highway stop**, with more detail. Built in `game/build/BuildWorld.luau` plus `TrafficService` (cars on the highway). Owner: add detailed buildings (ideas from Toolbox models, Blender is fine), and show options for every model I make, the trees included ([[Reference Models from the Toolbox]]).
- Interior: **B Island** (`game/review/ReviewInterior.luau`): the auto line counter flush against the north wall; the kitchen island turned 180 degrees so its stations face the auto line wall; tables by the south wall.
- Buy pads: no sign on a pole; the name and price float over the pad (a BillboardGui). Only the next machine's pad shows, in order: Conveyor, Auto Smasher, Auto Grill, Auto Wrap.

**Review sheet 4 (rejected)**: trees, roadside buildings, lamps, walls and tables were shown as quick part-built Studio options. Owner: "all these models are bad, you are not following the vault, follow the vault rules and do them again." Every model made since the first round (outside, interior and lobby props) now goes through the [[Style Selection Round]]: all nine styles in Blender, [[Model QA Checklist]], one labeled overview per model, owner picks, then final build and upload. Until then the part-built versions in the places are placeholders.

**Round 2 model list** (owner confirmed all four groups, 2026-10-25; each in all nine styles):
- Outside: tree, roadside buildings (2-3 kinds), lamp post, boundary hedge or wall, fuel canopy + pump, billboard, guard rail, fuel sign tower, bench + bin
- Interior: table + stools, fridge, sink, wall shelf, potted plant, ceiling light panel, wall clock + poster frame, ceiling-hung station sign
- Match buttons: machine buy pad, wall restock button, auto line start and end trays
- Lobby: shop front with awnings, fence segment, party pad, leaderboard menu board, statue plinth, spawn pad

**Round 2 status (2026-10-26):** 28 models built in all nine styles in Blender. The roadside buildings are three kinds: diner shop, garage and corner store. Every variant passed the [[Model QA Checklist]]. The overviews are in `06 Attachments/style-round/<key>/`. The owner picked on the page "Make a Burger Round 2 Picks" (https://claude.ai/artifact/NSAnG56WpMjSFbro2GZWgf). The picks are in "Style choices". All 29 were built final, uploaded with the owner's OK and placed in both places (see the Log).

## Milestones
- [x] Prototype (core loop is fun with grey boxes) - played end to end in Studio on PC, 2026-10-24
- [x] Style selection (all models laid out in all styles, choices recorded) - 2026-10-25
- [ ] Vertical slice (one polished level/area)
- [ ] Content complete
- [ ] Polish + [[Game Quality Checklist]]
- [ ] Launch

## Links
- Relevant areas: [[Game Design]], [[02 Areas/UI/UI]], [[Scripting]], [[Models and Building]]
- Studio places (universe 10772802159): Lobby 104530302067442, match ("In game") 73078097350610
- UI reference: Figma file `W6PpAXEYROE3EeQcNeed75` (Chunky Gradient Simulator UI)

## Log
- 2026-10-24: grey box built and play tested on PC; economy rebalanced (goal 3,000, ~15 min average kid).
- 2026-10-25: Style Selection Round, 18 new models x 9 styles, all passing [[Model QA Checklist]]; owner picks recorded above.
- 2026-10-25: all 20 picks built to final quality, every one within its triangle budget. Files are in `06 Attachments/models-final/<model>/` (blend, FBX for the 3D Importer, renders, report), with one overview: `06 Attachments/models-final/final-models-sheet.png`. Nothing has been uploaded to Roblox yet.
- 2026-10-25: in game, the restock button is now a round dome with a glowing ring. Press = snap in, white flash, light and sparks, springy return; no money = red wobble; ready = gentle pulse. Play tested in Studio.
- 2026-10-25: station hands take the player's avatar skin colour. With a classic Shirt, the sleeve is the avatar's own lower arm wearing that shirt (tested). Layered 3D clothing does not carry over.
- 2026-10-25 (owner said: upload and swap): 18 final models uploaded to the owner's Roblox account as 122 mesh assets (identical meshes shared), using AssetService. Ids are in `06 Attachments/models-final/upload/mesh_ids.json`. One extra unused test mesh: 111447227311674. The grey box in the match place is now dressed: checker floor, walls, trims, counter, sign and menu, drive-thru window, grill, wrap station, restock button, hand-held smasher, Auto machines and conveyors (they appear when bought), truck and customer car. Food on the trays, the grill and the belts uses the burger, patty, meat and wrapped-burger models. Grey parts stay as invisible collision and prompt parts. Worst case about 130k triangles on screen (budget 1M).
- 2026-10-25: fixed an old bug: the delivery truck drove 4.5 studs under the road (its pivot was at the body centre).
- Not yet done: the Studio place must be saved and published by the owner; the bucket and vacuum models wait for a held-tool view.
- 2026-10-26: Round 2 picks built to final quality: 29 models (the line trays split into a start tray and an end tray), all within budget and passing [[Model QA Checklist]]. Files: `06 Attachments/models-final/<model>/`; overview: `06 Attachments/models-final/final-models-sheet-r2.png`. Upload manifest: `06 Attachments/models-final/upload_r2/`, 204 meshes.
- 2026-10-26: Round 2 meshes uploaded with the owner's OK. All 204 are on the account and every id is in `upload_r2/mesh_ids.json`; no duplicates (2 ids from a batch that crashed Studio were read back from the templates).
  - Placed in both places through the build scripts (`DressRestaurant`, `BuildWorld`, lobby `DressLobby`).
  - Match:
    - station tags hang as StationSign models;
    - decor uses the picked props;
    - buy pads, restock button and line trays wear their models, with the gameplay parts kept;
    - outside: buildings stand along three edges as the walls, plus hedge walls, trees, lamps, guard rails, two fuel canopies with the price sign, billboards and benches.
  - Lobby is rebuilt to layout A (compact plaza, the endless grass removed):
    - shop front, party pads with slot lights;
    - three live menu-board leaderboards (Wins, Fastest, Burgers);
    - statue plinths with the giant burgers, the spawn pad, fence, lamps and trees.
  - Play tested in Studio:
    - pads turn red/green and buy;
    - the restock button and sign work;
    - machine signs appear when bought;
    - the lobby pad join lights a slot;
    - boards fill;
    - no script errors; no model overlaps (bounding-box check).
  - The owner looked both places over ("it looks good"), then saved and published them (2026-10-26).
- 2026-10-26: lobby guide to the pads, the match's look (owner's pick C): a big bouncing green arrow over the nearest free pad, glowing green arrows on the floor from you to it, and a green glow on the pad. It replaces the faint beam, hides while you are in a party, and switches to the next free pad when one fills. Play tested in Studio with a screenshot. The owner saved and published the lobby (2026-10-26).
- 2026-10-26: phones and tablets get a red DROP button beside the held pill in the match. It shows the icon of what drops next, appears only on touch screens while you hold something, and is thumb-sized. PC keeps Q and its key cap. Play tested in Studio: hidden on PC, one tap dropped one meat onto the floor. Not yet in the Figma draft. The owner saved and published the match (2026-10-26).
- 2026-10-26: top player statues in the lobby (lobby `StatueService`).
  - The left plinth shows this week's #1 for Wins, the right one #1 for Burgers.
  - Each statue is that player's own avatar at 1.6x, frozen in Roblox's Cheer emote (arms up), with gold sparkles and "#1 MOST WINS / <name>" on the plaque.
  - While a board is empty, the spinning giant burger stays and the plaque says "Could be you!". The statues are checked again with each leaderboard refresh.
  - Owner dev panel: "Statues: show me" and "Statues: back to the boards".
  - Play tested in Studio: the pose shows on the client, the feet sit on the plinth top, the burger comes back, no errors.
  - The owner saved and published the lobby (2026-10-26).
  - The drop button is now in the Figma draft too (added 2026-10-26).
- 2026-10-26: the Figma draft's HUD and Upgrades frames now match the game (owner's go-ahead, one Figma call).
  - HUD: the goal shows $1M; the sound and LEAVE buttons are gone; the Q badge left the Upgrades button (Q drops now) and sits on the held pill instead; the "ALT: Free mouse" hint is added.
  - Upgrades: five cards, with the Bucket in Carry More's place (green, 6 levels). The window is one card narrower, and prices and effect lines follow the current economy.
- 2026-10-26: owner's bug list, match and lobby.
  - **Auto line in sections** (match):
    - The counter at the back is gone until the first auto machine is bought.
    - Each auto machine's pad stands against the north wall where its piece of the line will go.
    - Walking onto a pad buys it (owner: no clicking). Stepping on without the money shows the price once; standing there buys it the moment the money is there.
    - When bought, the pad goes and that section (counter piece, belt, tray, sign) rises out of the floor with sparkles. Anyone standing there is moved out in front, and the next pad appears beside it.
    - The next pad shows its counter piece as a see-through ghost.
    - Edit mode now shows the start state: only the Conveyor pad. The other pads and the sections wait in ServerStorage, so all three auto pads no longer show in Studio.
  - **Bugs found and fixed** (match):
    - Food dropping off the line landed on the counter top instead of the floor; it now falls in front of the counter, a little spread out.
    - "Need $120000" now reads "Need $120K" (the game's money format everywhere).
    - Dev panel "To the auto line" put you behind the north wall, and "To the kitchen" on the island's back side; both now land on the players' side.
    - "Unlock all machines" now unlocks them in order.
    - The prompt filter re-scanned the whole restaurant on every state change (many times a second with the line running). It now keeps a list, which matters on low-end phones.
    - The console error for asset 203785492 comes from a Studio plugin, not the game.
  - **Lobby parties** (owner's flow; start rule picked by the owner):
    - Stepping on a free pad opens a rounded "Make a Party" window: players 1-4 (round buttons), a Friends only toggle, INVITE and CREATE.
    - After CREATE, the window and the whole lobby HUD go away and only a red EXIT button stays.
    - The pad's sign shows the players and a 20 s countdown, 3 s once every spot is filled (a party of 1 starts in 3 s), with beeps at 3-2-1.
    - Others can join while there is room, or only the leader's friends if Friends only is on. They are told once if the party is full, friends only, or still being made.
    - Walking off the pad or EXIT leaves. Spots past the chosen size go dark on the pad.
    - The "Make a party!" banner and arrow are removed (the 3D guide arrows lead to a free pad and skip pads you can't join).
  - Play tested in Studio, checked by numbers because the PC display was asleep (no screenshots or clicks):
    - all four pads bought by standing on them; the sections arrive and the player is moved out;
    - meat runs through to wrapped burgers on the end tray, and with only the Auto Smasher the patties land on the floor;
    - lobby: setup, CREATE with size 2 and 1, the countdown and beeps, EXIT, and walking off mid-setup;
    - no script errors in either place.
  - Not tested: anything on screen (the new window, the rising section, the ghost counter), two players in one party (join, full, friends only), real teleports.
  - The new Party window and EXIT button are not in the Figma draft yet.
  - The owner looked ("looks good") and asked for two removals, both done:
    - the see-through ghost of the Conveyor's overhead belt (a strange floating thing by the back door);
    - the floating name and price board over the buy pads, which was never shown to the owner as an option.
    - Pads now show only green (can pay) or red. Stepping on one without the money says "Need $x".
    - Checked in a play test: no board, no belt ghost, and the belt still appears when the Conveyor is bought.
  - The owner saved and published both places (2026-10-26).
- 2026-10-26: second bug pass (owner: "fix all the things that are wrong").
  - The player now faces the restock button when the backstory ends; the camera shots used to leave the player facing a random way (in the test, a blank corner). The match spawn faces the button too.
  - The corners of the restaurant showed a thin slit of outside light where the bevelled walls meet. Corner posts fill it.
  - The finished model review area (269 parts) still stood in the live match world out past the map, visible on the horizon. It is now kept in ServerStorage.ReviewArchive instead.
  - After winning, opening Upgrades, Shop or Settings closed YOU WIN, the only way back to the lobby, with no way to reopen it. YOU WIN now comes back as soon as no other window is open, and also shows to anyone who joins after the win.
  - The match screens were rebuilt from UiScreens, so the Studio copy matches Figma.
  - Figma draft: the lobby's Party frame is now the rounded "Make a Party" window, a new PartyExit frame holds the EXIT button, and the banner and arrow are gone from LobbyHUD. Every screen in Studio matches Figma again.
  - Checked: the win (screen, time, $1M, +50 lobby cash and a win saved); after the backstory the player faces the button. The lobby world has no leftovers. No script errors.
  - Not checked on screen: the PC display was asleep for most of this pass, so the corner posts and the facing after the backstory were checked by numbers only.
  - The owner saved and published both places (2026-10-26).
- 2026-10-26: cursor and button pass (owner: "a ton of issues when clicking buttons with the cursor"). Every button was clicked with the real mouse in both places.
  - **The restock button could never be clicked.** Its ClickDetector sat on the button's Model, and a ClickDetector on a Model never fires. It now sits on an invisible ClickBox over the whole button face. Tested: one click calls the truck.
  - **Icons blank the first time a window opened** (Shop's GIFT and Robux buttons). All UI icons now preload when the game starts.
  - **The HUD could break completely** when the server was slow to start: the client waited only 10 s for the game state, and a slow save check made it later than that. The server now makes the state first, and the client waits as long as it takes.
  - **Clicking with the locked mouse** in first person (trying to reach a screen button) now flashes the ALT key cap, so players learn to press ALT. The ALT design stays as the owner chose it.
  - The tutorial bubble no longer covers the "Step N of 6" counter, and the green guide arrow no longer shows during the backstory.
  - Worked when clicked:
    - match: the restock button, Upgrades and buying, the X, Shop, Gift, Settings and toggles, the round prompt buttons, smashing by holding and wiggling, LEAVE, and food on the floor;
    - lobby: Daily and Claim, Leaders and its tabs, Settings, Group, the X buttons, the party size circles, Friends only, CREATE and EXIT.
  - The owner saved and published both places (2026-10-26).
- 2026-10-26: docs caught up with the rework.
  - `game/DESIGN.md` rewritten for the current build: places and build chains, world, state, remotes, services, controllers, economy and the model pipeline.
  - This note's Game Brief and Core loop now match the rework: goal $1,000,000, x0.2 per extra player, Bucket instead of Carry More, timings from simulator v2.
  - Lessons from Round 2 added to the vault:
    - [[Model QA Checklist]]: eight new typical bugs (chain links, awning scallops, mass re-centring, flush contacts, downpipes, door handles, voxel shells, no bevel on tiny parts);
    - [[Style Selection Round]]: mixed style picks;
    - [[Blender to Roblox Export]]: batches of 8, recovering ids, upload-free templates;
    - [[Category Recipes]]: facades, edge buildings, canopies;
    - [[Scripting Pitfalls]]: avatar statues, testing services.
- 2026-10-26: owner's second review ("I need this entire game 10x better"). Owner's answers: a car that waits too long leaves and lowers the cash multiplier a bit; keep an empty Shop; the auto line's belt comes in through a wall hatch; one piece per pick-up for all food.
  - **Auto line, short and real.** The long red counter is gone. A conveyor (the picked Conveyor model on its legs) starts outside by the meat pile, comes in through a small framed hatch in the east wall and runs ~29 studs along the north wall: Auto Smasher across the belt (its head presses the food), a hot plate with the Auto Grill robot arm in front, the Auto Wrap over the belt, then the end tray. Once the Auto Smasher is bought the belt takes meat from the pile by itself (no more "Put meat" tray), and a shutter rolls up off the hatch.
  - **Animated line.** Yellow arrows slide along the belts at belt speed, meat hops from the pile onto the belt, the press pumps down and squashes each piece, the robot swings over the plate and flips patties, patties darken as they cook, the wrap roll spins and the machine hums, lights blink while machines work. Play tested: food runs the whole way, head moves ~1.4 studs per hit, no errors.
  - **Pad signs.** No see-through ghosts. Each pad has a round sign (vault UI rules): the machine's icon and name in a white pill, a price bar that fills as cash grows and pulses green when affordable.
  - **Pick-ups and dropping.** One piece per E press or click, from the pile, the MEAT bin, the grill and the end tray (each has a click box), and from the floor (click it, or E with no prompt showing grabs the nearest). Holding Q (or the phone DROP button) keeps dropping. Tested with real input: one click = one meat, two E presses = two, one Q hold dropped all three, E picked the nearest floor piece.
  - **Vacuum removed**: the upgrade card (four cards now), the VACUUM R$99 button, the Vacuum Starter pass, the Gift window and gift inbox, StoreService. The Shop stays, saying "Coming soon!".
  - **Smasher.** It hovers over the mouse; holding presses it onto the meat at once, it slides around with the mouse while held, and it lifts only on release. Tested with the real mouse.
  - **Wrap view** turned 180° so the far side of the table is at the top, as the player stands; A/D/W/S still fold the screen's left/right/top/bottom flap. Tested: A folded the left flap and D lit up on the right.
  - **Car timer.** After the tutorial's first car, each car waits 75 s with a round timer sign over it (drains green to yellow to red, wiggles in the last 10 s); then it drives off and the cash multiplier drops 0.05 (lowest 0.5) for the rest of the match, with a "Car left! Cash x0.95" notice. Tested on the server: car left, multiplier 1 -> 0.95.
  - **Restock button** presses in the moment you click it (tested: 0.43 studs in, springs back), then lights and sparks when the truck is called.
  - **Tutorial** has a seventh step: after the first sale the whole HUD appears, the Upgrades window opens and "Buy an upgrade!"; the tutorial ends with the first purchase.
  - **Map border.** Buildings stand shoulder to shoulder on all four sides with a backdrop wall behind them (the south edge moved out past the highway), so nothing past them shows. The drive-thru lane, truck road and highway leave through dark tunnels; cars and the truck come out of the dark. Checked on screen from all four sides.
  - **More item life.** New pieces drop onto piles and squash; the next piece to grab bobs and turns; food on the floor bobs; held items pop onto your stack; patties fly from your hands to the grill and wrapped burgers to the car.
  - **Vault audit.** A round-UI pass (every window, button, card, bar and side button rounded) was made here and then **reverted on 2026-10-27 at the owner's request** ("why are u making it round, i didnt ask for that for this ui"): the screens keep the approved square Figma look; only the lobby Party window stayed round (made square too on 2026-10-29, the owner's pick). Instant response ([[Game Feel]]): clicking food squashes the pile before the server answers, the crosshair grows yellow over anything clickable, pad colours tween. World signs use the HUD font with a size cap (two fonts in all). The car timer goes against "no timers" in [[Kids Audience Rules]], but it is the owner's own request; it is shown plainly and never ends the match.
  - Lobby: same UI kit and save code installed; play test clean.
  - Not checked: the car sign and the tutorial's last step on screen (the PC display went to sleep part way through; the pad sign was seen), phone sizes, two players, and the economy without the Vacuum (the simulator still assumed it near the end).
  - Waiting on the owner: save and publish both places; look at the line, the pad sign, the car sign and the border in Play.
- 2026-10-27: Owner stopped the round-UI pass. Reverted in UiKit/UiScreens (windows, cards, buttons, pips, side buttons, toggle knobs, goal bar, progress bars, ALT key, fold caps back to their earlier shapes), installed and UI rebuilt in both places; checked on screen (HUD, Upgrades, Shop, Settings, Daily Rewards). The Figma draft still has the rounded corners (MCP call limit reached); the in-world signs (buy-pad sign, waiting car's sign, count pills) were tried square at the owner's request, but the owner said it "looks terrible", so they are back to the round pills and circles (checked on screen in Play).
- 2026-10-27: test pass of everything left unchecked from the owner's second review (Play test in Studio, screen awake, real mouse and keys):
  - **Tutorial, whole run, passed:** click RESTOCK, click the pile (one piece), smash by holding and wiggling, grill with E and take the burger with E, wrap with A/D/W/S, sell with E, the Upgrades window opens by itself, clicking Buy on the Bucket ends it with "Great job!".
  - **Wrap with the turned view, passed** (A, D, W, S all fold the right flap; fast 250 ms presses chain fine).
  - **Car timer, passed:** the second car waits 75 s with the timer counting down; at time out it drives off, cash x0.95 and the "Car left! Cash x0.95" notice. Gap between cars is 30-60 s (Config).
  - **Buy pads and the auto line, passed:** walking onto each pad bought Conveyor, Auto Smasher, Auto Grill, Auto Wrap in turn, each next pad came with its sign; the hatch shutter rose (y 4 to 7.3); 50 meat ran through all three machines to the end tray.
  - **Phone DROP button, passed** (Studio iPhone 17 Pro emulation): holding it dropped all 3 pieces in 0.5 s. Not testable there: the touch wrap buttons (the emulator still reports a keyboard, so key caps show instead).
  - **Fixed:** the wrap station model's paper Stack (and its Roll) poked through the wrapper sheet in the wrap view (now hidden while wrapping); the tutorial counter and bubble popped over the wrap view during its finish animation (now hidden until the view closes); "Great job!" sat on top of the "Bucket level 1!" notice (now shows right after it). All three retested.
  - Tool note: Studio screenshots never draw AlwaysOnTop signs (car sign, count pills); they render in the game, proved by switching AlwaysOnTop off for one shot.
- 2026-10-27: owner's third review (conveyor, holding, auto line, tutorial ending, bucket, cash multiplier). Done and play tested in Studio:
  - **Hold 1 item at the start** (two clicks on the pile gave one piece). The Bucket raises it (5 at level 1).
  - **The Conveyor is the first machine, at the wall hatch:** the old overhead belt to the MEAT bin is gone. The Conveyor comes in from outside by the meat pile through the hatch (the shutter rolls up when it is bought). It never takes meat itself: you put the meat you hold on its start (click or E, "Put meat"); without the Auto Smasher the meat falls off its front end onto the floor (tested: fell at x 22, just past its end).
  - **Machines spread out** (~11 studs apart) and **pads in the room in front of the line**, never under it; food on the floor where a machine appears is pushed out in front. **Slower line, no overlap:** belt 3.5 studs/s, 2.2 studs between pieces, Auto Grill 3 at once, Auto Smasher 1.5x slower, Auto Wrap 2.5 s. Tested: 5 pieces fed with a bucket went through all three machines to the end tray.
  - **On-time sale wins cash back:** x0.90 -> x0.95 with an "On time!" notice (tested).
  - **Tutorial:** after the first sale (it always pays at least the Conveyor's price: $2,200 solo) step 7 is "Buy the Conveyor!" on its pad, the Upgrades window stays shut; buying it opens the new **YOU DID IT!** ending window (goal in full, LET'S GO! brings in the whole HUD). Tested with real input.
  - **Bucket:** bigger, and what you carry lies inside it (screenshot checked).
  - Not done yet: the door for the back doorway and the nicer exterior (new visuals: options first, owner picks). The MEAT bin by the island is now never filled; ask the owner whether to remove it.
- 2026-10-27 Style Selection Round 3, the outside (owner: "make the exterior of the build better, add a door to the opened area"). Five new models in all 9 styles, every variant QA PASS (no undeclared overlaps, centred), sheets in `06 Attachments/style-round/<key>/`: **backdoor** (8 x 10 studs automatic sliding glass door with posts, red header, name plate and sensor; the two panels are separate parts so the game can slide them), **storefront** (brick bay, window with mullions and sill, striped awning), **roofsign** (red board, white face with a burger emblem; the name is game text), **walltrim** (8-stud brick base piece with a stone cap; the first version's red stripe was dropped because it read as plain stripes next to the brick), **canopy** (drive-thru roof 12 x 16 studs so its posts stand past the 14-stud lane). Layout previews in Cartoon Furniture on the game's real shell: `style-round/exterior/exterior-layouts.png`, A Simple (door, brick base, roof sign 1.5x) and B Full diner (A + two storefronts on each long wall + canopy). Files: `models/r3_exterior.py`, `models/exterior_preview.py`, `models/exterior_sheet.ps1`. Waiting on the owner: a style for each piece and layout A or B. Nothing uploaded to Roblox yet (the meshes need the owner's OK).
- 2026-10-27 owner picked **layout B, every piece Cartoon Furniture**, and OK'd the upload. Built into the match place:
  - Final builds (Cartoon, LEAN settings, all QA PASS): back door 980 tris, storefront 1,892, roof sign 444 (built at 3.9 studs/BU = the preview's 1.5x), wall trim 748, canopy 892. Fixed on the way: the storefront awning's width and height had been passed in the wrong order (it sat above the brick panel and was narrower than the window, also on the option sheet); it now hangs on the panel and covers the whole window.
  - 31 meshes uploaded to the owner's account (owner's OK in chat), ids in `06 Attachments/models-final/upload_r3/mesh_ids.json`; assembled into `ServerStorage.ModelAssetsR3`.
  - `DressRestaurant.luau` builds `Restaurant.Exterior`: back door in the east doorway with a "KITCHEN" plate, 20 brick base pieces (stretched to fit between openings; none at the doors, the drive-thru window frame or the belt), 4 storefronts (8 studs in from each corner of the long walls, glass made opaque because the brick panel is behind it), the roof sign with "MAKE A BURGER" facing the dock, the canopy over the lane with invisible post colliders.
  - The back door slides open on every client when anyone is within 11 studs and closes behind them (WorldController); it never collides. Play tested: walked up (panels slid 3.4 studs into the wall), walked through to the dock, walked away (closed). A customer car fits under the canopy. No script errors.
- 2026-10-28 the owner added 12 Kenney kits (CC0) to the vault. They were analysed into [[Kenney Low Poly]], the 10th style in [[Style Index]], so **every Style Selection Round from now on shows 10 styles**. The builder (`stylekit.py`, key `Kenney`) and `run_round.py` (now 5 + 5 slots) were updated. A test round of the burger and the grill passed QA in all 10 styles. Nothing in the game changed.
- 2026-10-28 owner's 16-point pass (tutorial, truck sound, traffic, meat, grill, smasher, pick-ups, Kenney assets). Details in `game/DESIGN.md` (top block) and `game/WORKLOG-2026-10-28.md`. Done and tested in Studio Play:
  - **Tutorial** now has 8 steps and a real ending: 7 = buy the Conveyor on its pad, 8 = buy the Bucket (the Upgrades window opens with the Bucket card ringed). Buying it pops the guide arrows away and opens YOU DID IT!; LET'S GO! brings the whole HUD. The first sale pays exactly Conveyor + Bucket ($2,730 solo). The arrows exist only during the tutorial. Faster first minute: the first truck arrives in 4.4 s (was ~8), tutorial patties cook in 4 s, every finished step bursts sparkles with a rising ding. Tested end to end.
  - **Cutscene** rebuilt as ~7 s of quick cuts: push-in on the boss with a red FIRED! stamp and shake, whip pan to your reply, white flash back to colour, crane shot up to the "MAKE A BURGER" roof sign with "Earn $1,000,000!". Fixed: the boss was missing when a player loaded fast. Dev panel: "Replay the story cutscene".
  - **Truck horn** 0.45 -> 0.2; the customer car no longer uses the full truck horn (own softer, higher toot).
  - **Cars** (economy sim v3): 20-40 s apart solo (was 30-60), sooner with every player actually present (x1/(1 + 0.35 per extra), floor 8 s), drive in faster (30 studs/s). Solo ~72 cars a match instead of 50. Highway traffic also busier with more players (up to 11 cars).
  - **Meat**: sim v3 showed every stage matched v2 except after the Auto Wrap: 80 meat per truck had been sized for v2's 1 burger/s line, the line now makes 0.375/s (Auto Grill 3 at once), so a truck lasted ~3.5 min and the pile reached 120. A late truck now brings 30 (~90 s of line, as v2 meant); earlier stages unchanged. Tested: 30 meat with all machines.
  - **Grill capacity** 4 -> 8 -> 12 on its own pad behind the grill ($2,000 / $7,000 solo, priced like v2's derive), not in the Upgrades window; rows of 4 slots appear, a "n/12" pill over the grill. Tested 4 -> 8 -> 12, pad gone at max, 5 patties placed.
  - **Smash 3 at Once**: 5 meat = 3 + 2 (tested), 4 = 3 + 1, 2 = 2.
  - **Pick-ups**: one kind at a time ("Drop your patties first!", tested at the pile and the floor); hold E (7 pieces in 1.2 s, stopped exactly at the cap) or hold the mouse (10 in 1.5 s); floor food has a bigger click box, E grabs the food you look at; floor food despawns after 90 s, blinking for 6 s (tested).
  - **Kenney assets**: 15 models replaced by Kenney kit models (Burger, Patty, Fridge, Sink, DiningSet, Plant, CeilingLight, WallShelf, Tree, LampPost, BenchBin, the three roadside buildings, the customer/traffic Car; lobby: Tree, LampPost, burger statues). 51 meshes uploaded (request = OK), ids in `06 Attachments/models-final/upload_k/mesh_ids.json`. Originals kept; `_G.UseKenney = false` rebuilds without them. Before/after: `06 Attachments/style-round/kenney-review/kenney-replaced-1|2.png`. The 35 models with no clear match are on `kenney-review-1..6.png` (now / Kenney-style rebuild / closest Kenney kit model) **waiting for the owner's picks**.
  - Also fixed: customer drivers' heads arrived hundreds of studs from the body and the body sank under the road (rig joints now built first).
  - Not checked: phones/tablets, two players, the lobby by eye (structure checked), whether the match still takes ~25 min (sim v3: today's game, before this pass, already took ~41 min solo because of the third review's slower line; not rebalanced unasked).
- 2026-10-28 **owner's 35-point request** (cutscene, tutorial, cars, multiplier, grill, prices, buttons, classes,
  passes, dev products). Owner's answers: cutscene + tutorial every match; Starter Pack = the "Mega Smasher" only (one
  hit, no cash), offered with a visible countdown for the first 6 minutes of play; Auto Conveyor and Cheaper Patty (-25%)
  last the match for the whole team; paid boosts count on Fastest; classes are spun with lobby cash. Done and tested in
  Studio Play:
  - **Cutscene** (~27 s, every match, SKIP restores everything): MEGA MEALS, your old job (the RestaurantKit in
    corporate blue, `game/build/BuildCutscene.luau`); the old grill burns a patty, the boss storms in, "You're FIRED!";
    the drive home at dusk on the truck road; your future restaurant's roof sign says FOR SALE; "I'll open my OWN burger
    place!"; a flash to morning, the sign flips to MAKE A BURGER, "Earn $1,000,000!". Checked by logging every shot
    (each close-up centres the speaker); not watched on screen (Studio was in the background).
  - **Tutorial** every match: ... sell -> Bucket (Upgrades, other cards LOCKED) -> the Conveyor's pad appears -> buy it
    -> done (arrows gone, grill pad and the next pad appear). The server refuses everything else until then (tested).
  - **Grill swap**: 5 patties on a 4-slot grill leaves 1 in hand; once burgers are done, pressing the grill swaps that
    patty for a burger (tested).
  - **Customer wait** by machines owned: 90 / 80 / 70 / 60 / 50 s (was 75 always). Car gaps stay 20-40 s solo, faster
    per player present.
  - **Prices**: the car sign always shows the burger price ("$400 each!"); the restock price was drawn on a hidden part
    inside the sign board, now on its visible face (tested).
  - **Buttons**: screen buttons could stay pressed or skip the animation; fixed in UIAnim (vault UI Component Library).
  - **Classes, passes, dev products**: server logic in both places (tested through the dev panel: spins, cost, slots,
    storage, Auto Conveyor, Cheaper Patty factor). Class effects in the match (Smasher -30% smash time, Packer wraps 2,
    Cook -30% grill time) and the Mega Smasher are written but not tested (prompts need the viewport drawing).
  - **New UI** (owner chose, with Figma at its MCP limit: build with the game's own UI kit, approve from screenshots;
    approved): car alert (option B, under the party badge; A sat under the tutorial bubble), leave countdown (owner's
    reference 3), cash multiplier billboard over the drive-thru window (reference 2: multiplier, 5 stars, bar), match
    Shop (Mega Smasher with its countdown, Auto Conveyor, Cheaper Patty), Starter Pack HUD button, lobby Classes window
    (reference 1), lobby Shop with the 4 passes, VIP tag, Classes + Shop side buttons. Copy into Figma when it works.
  - **Gifting** (owner: "add it, follow the style"): every pass has GIFT; the Gift window lists players in the server
    (OWNED when they have it); one gift dev product per pass; the friend keeps the pass's benefit forever; a friend who
    left gets it on their next join (gift inbox).
  - New icons uploaded (owner's OK): Car and Hammer from the Vectors pack (`06 Attachments/ui-icons/uploaded_icon_ids.json`).
  - Tested in Studio Play: classes (odds with VIP 46/29/25%, spin, store, slots 2 with VIP, locked slots), Shop OWNED,
    VIP tag, gift received through the dev panel, car alert on CarComing and gone on arrival, countdown, billboard
    x1.00 -> x0.95 -> x0.90 after missed cars, Starter offer countdown, Auto Conveyor ACTIVE. Not tested: real Robux
    purchases and gifts (ids still 0), two players, phones.
  - **Waiting on the owner:** create the 4 passes, 3 products and 4 gift products on the Creator Dashboard and send
    their ids (Config.Passes / Products / GiftProducts); save and publish both places.
- 2026-10-28 **owner's fixes to that update**: "have this ui inside as i cannot even see it ... the classes layout exactly like in the reference image ... as its own place ... the player starts with 1 class ... the starter pack for the hammer should be clearer ... the builds look bad, same with the car models ... use a car model from kennys packs".
  - Multiplier billboard now hangs inside over the sell counter, bigger.
  - Classes is its own full-screen scene in the reference layout: your avatar on a stage in the middle, Classes and Storage on the left, Your Class and SPIN on the right, LEAVE at the bottom. Everyone starts with one class (rolled free on first load).
  - Starter Pack: a clear HUD card (hammer, "Smash in 1 hit!", price, "Ends m:ss") that opens a Starter Pack window (MEGA SMASHER, what it does, BUY or OWNED, "Ends in m:ss").
  - Tested in Studio Play with screenshots (`06 Attachments/style-round/2026-10-28-update/`). Not tested: real purchases (ids 0), phones, two players.
  - **Car: the owner picked the convertible** ("the convertible car"). The Kenney Prototype Kit `vehicle-convertible` is now every car in the match: drive-thru customers, traffic, the 7 parked cars and your car in the cutscene. Its meshes were already uploaded in the Kenney round, so nothing new was uploaded. The kit's cars face the other way from what the pipeline assumed, so it is turned round in Roblox. The driver sits on the window-side seat, head and shoulders above the doors. Fixed in passing: a customer driver's body could appear far from its car. Tested in Play.
  - **Cutscene set: the owner picked B, COUNTER** ("B: Counter"; renders in `06 Attachments/style-round/cutscene/`). MEGA MEALS is now a navy and gold fast-food place built from the owner's Kenney kits:
    - the cook line with the old stove and its burnt, smoking patty
    - lit menu boards
    - the MEGA MEALS service counter
    - the MANAGER's door, which the boss storms in through from a dim office
    - 49 meshes uploaded with the owner's OK (ids in `models-final/upload_kc/mesh_ids.json`)
    - Played through in Studio: opening, patty, boss and drive shots, then the tutorial; no script errors. A front wall was added after the first play so no shot looks out at the sky.
- 2026-10-28 **owner: "we need more classes, give me ideas, also for the background of classes it should be some sort of build, not a ui"**. Proposed 10 new classes (two new rarities, EPIC and LEGENDARY) and rendered three 3D rooms for the Classes scene behind its real layout: A STAFF ROOM, B SHOWTIME, C CLASS HALL (`06 Attachments/style-round/classes-bg/`). Nothing built until the owner picks.
  - **Background: the owner picked A, STAFF ROOM.** Pressing Classes now fades you into your restaurant's back room (red and yellow lockers, STAFF ROOM sign, benches, plants, lamps). Your avatar stands on a podium playing its idle animation, with the Classes panels over the room. LEAVE fades back. 7 meshes uploaded with the owner's OK (`models-final/upload_kl/mesh_ids.json`). Tested in Studio Play.
  - **New classes: the owner said "make them all".** There are now ten classes over five rarities: Common 40%, Uncommon 28%, Rare 18%, Epic 10% (new), Legendary 4% (new); VIP still raises Rare and better.
    - New: Runner (walk 15% faster), Stacker (carry 2 more), Cashier (+10% on burgers you sell), Drive-Thru Star (cars wait 10 s longer, team), Mechanic (auto machines 15% faster, team), Lucky Chef (15% chance of a bonus patty per smash), Head Chef (+5% cash for the whole team).
    - Team classes don't stack.
    - The pity gives a Rare or better by spin 10.
    - The lobby's class list scrolls.
    - Each ability was tested in Studio Play.
    - Economy check: Cashier shortens a solo match about 11%, the others less; solo matches are still above the 25-minute target.
- 2026-10-29 **Store live**: the owner made the 4 game passes and 7 developer products on the Creator Dashboard; their ids are in `Config` (Passes, Products, GiftProducts).
  - Price buttons start at the dashboard prices (VIP 199, 2x Lobby Cash 149, Extra Slot 1 49, Extra Slot 2 75, Starter Pack 9, Auto Conveyor 29, Cheaper Patty 39). They then show the live price Roblox returns. With Managed pricing on, that can be lower per region (160 / 120 / 40 / 60, 9 / 24 / 32 on the owner's account), and it is what the player pays.
  - Tested in Studio: every id resolves to the right item; a Starter Pack test purchase granted the Mega Smasher (Studio purchases cost nothing).
- 2026-10-29 **owner's 48-point overhaul** (work log `game/WORKLOG-2026-10-29.md`, request in `review/2026-10-29/`). Owner's answers: Starter Pack = Mega Smasher only (no cash); Head Chef 1%; the hand upgrades must not affect the automatic machines, the smasher speed upgrade is too dear, don't change how the Auto Smasher is bought; keep the one Upgrades window, but every upgrade is the player's own.
  - **Personal upgrades, shared cash**: each player's Bucket / Faster Smasher / Smash 3 at Once / Cash Boost are their own (kept if they rejoin the same server); the team's cash pays. The tutorial's Bucket step finishes when anyone has one.
  - **Balance** (economy sim v4, `economy/burger_economy_sim_v4.py`): Faster Smasher 300 / 800 / 1,800 / 3,600 (was 840 / 2,700 / 4,800 / 25,000), all before the Auto Smasher; first Bucket holds 4; Cash Boost x1.75 / 2.75 / 4.25 / 6.25; faster cars late and with more players, less wait late. Average kid solo 40:39 -> 30:33 (target 25), parties of 2-4 at 0.85-0.93x solo. Meat analysed, left as the 2026-10-28 cut. Head Chef 4% -> 1%.
  - **Feel**: the Mega Smasher swings in the smash view; Smash 3 at Once is three smaller patties under a smaller smasher; the restock button presses on every click and a new restock panel shows price, discount, meat and why it is grey; "Car is here!" on arrival before the countdown; the truck horn sounds from the dock (3D).
  - **Buy buttons prompt directly**: Starter card BUY, BETTER LUCK (VIP), locked class slots (their pass).
  - Tested in Studio Play (one player): purchases from shared cash, sale price shown = paid, arrival notice and countdown, restock panel states and rapid clicks, the 3-at-once view, class odds. Not tested: 2-4 players (Studio test tool is single-player).
  - **Admin / developer panel** (both places; DEV pill or F2; details in `game/DESIGN.md` 7b):
    - Roles from `Config`: owner, admin, mod (`Config.Admins[userId] = "admin"` or `"mod"`). The server checks the role on every command; dangerous ones (ban, shutdown, progress reset, big cash changes, force win) need a confirmation; every staff action goes into an audit trail.
    - 17 tabs: Overview, Players, Active Games, Spectate, Playback, Moderation, Gameplay, Economy, Upgrades, Classes, Cars, Items, UI, Audio, Server, Debug, Logs. Search finds any command; commands with inputs open a small form.
    - Players shows the team's shared cash apart from each player's own upgrade levels.
    - Active Games lists every live server; Join Server / Join + Watch brings staff in hidden ("observers", left out of every player count), with the camera on the chosen player. Playback replays a recorded match on a top-down map (positions every second plus every event; newest 40 matches kept).
    - It is a new screen the owner asked for, so it uses the vault's round UI rules in the game's colours (the approved screens stay as they are).
    - Tested in Studio Play (one player, both places): the tabs, live Overview, Players, this server in Active Games, the live match's playback, a form command, the confirmation rule, logs and audit. No script errors.
    - Not testable in Studio: joining other servers, ban / unban, the shared audit and replay stores, spectating someone else, how a non-staff player sees it. Check live with a second account.
  - **Make a Party window**: two previews were shown (screenshots in `06 Attachments/ui-references/make-a-burger-party-window/`): A, the standard square window like every other screen; B, the rounded titled panel of the Classes screen. **The owner picked A**: the window, its number buttons and INVITE / CREATE are now square like the rest of the game. Tested in Play: opens from a pad, the size buttons and X work. The Figma draft still shows the round version (Figma call limit).
  - **Loading screen**: a soft dark band along the bottom with the Limitless Games logo. The owner picked the white SVG from the Desktop "Limitless Branding" folder; it was turned into a transparent 1024 x 458 PNG and uploaded (owner approved) as `rbxassetid://98876289692898` (`Config.StudioLogo`; files and id in `06 Attachments/ui-icons/limitless-logo/`). Rebuilt in both places; seen on screen in Play.
  - **Kenney audit**: [[Make a Burger - Kenney asset audit 2026-10-29]].
    - **Highway** (owner: "Yes, road tiles"): now Kenney City Kit Roads tiles, two 2-lane rows with a median, white dashes, and a crossroad where the drive-thru lane crosses. 10 meshes uploaded; ids in `06 Attachments/models-final/upload_kr/`.
    - Tested in Play: scenery traffic drives in the new lanes; no errors.
    - The other two swaps (tunnel mouths, rug) and the Vacuum clean-up still wait for an answer.
- 2026-10-30 **store art concepts** (owner: study the Roblox front page, then make thumbnail ideas for this game). The game still had Roblox's grey placeholder icon and thumbnail. Four 16:9 thumbnails (SMASH! from the player's view, Day 1 → $1,000,000, play with friends, the big $1,000,000) and two icons (hero holding the game's burger, with and without the name), staged in a Studio Play test with classic body-colour avatars and laid out on a design canvas: https://claude.ai/artifact/72YTE86kZu9vfw6h26bm3Q. Drafts in `06 Attachments/store-art/make-a-burger/drafts/`; how they were staged: [[Store Art Guide]]. **Owner: "all of them".** Finals made the same day: `06 Attachments/store-art/make-a-burger/finals/` (thumb-A-smash, thumb-B-day1-to-1m, thumb-C-friends, thumb-D-1m at 1920×1080; icon-1 and icon-2-with-name at 512×512). Each was re-staged in Studio, captured as 2×2 tiles and stitched to full size, with the text rendered in the game's font. Thumbnail D now has patties on the belts; the draft's belts were empty. **The owner uploads them** (Creator Hub › the experience › Places › Thumbnails / Icon).
- 2026-10-30 **owner's list** (classes, Group Rewards, tutorial, Mega Smasher, indoor customers, tables, balance). Details in `game/WORKLOG-2026-10-30.md`. Tested in Studio Play, one player; no script errors.
  - **Class storage**: a class can only be stored once (the STORE button no longer fills every empty slot with copies, and swapping a stored class in can't make copies either). Old duplicates are cleaned up on join.
  - **Class spin**: a slot-machine reel on the Your Class card that slows down and lands with a flash, the rarity's sound and a shake for Epic and Legendary.
  - **Clearer class screen**: rows in their rarity's colour with the effect in readable text; one STORE button; IN USE on your stored class.
  - **Class badge**: a small badge over the cash in the match and the lobby shows your class.
  - **Classes rebalanced** with the economy simulator: the Head Chef is now +50% team cash (a solo match ~31% shorter in the model, was ~4%). The ladder goes up with rarity; the numbers are in the work log.
  - **Group Rewards** works: it checks the game's group "0rdinry" (id 257949220).
  - **Tutorial**: the Conveyor and the first Bucket are FREE, and the tutorial sale pays the normal price.
  - **Mega Smasher**: per match only, with no exceptions. The old forever flag is cleared on join.
  - **Balance** (economy sim v5): later upgrades cost much more (Bucket 6 $390K, Auto Wrap $150K) and Cash Boost is stronger (x1.8/3/5/8). The match stays the same length, but the last upgrade now comes near the end (~$810K earned instead of ~$250K). **Replaced the same evening (below).**
  - **Evening: still too long** (owner played solo: everything but the last Bucket by ~$300K; wants ~20 min). The $390K Bucket did nothing late in the match (the Auto Grill limits how many burgers there are, not the Bucket), so there was nothing worth buying after Auto Wrap. Economy sim v6 (kids buy the cheapest thing they can): **Cash Boost has 7 levels** (x1.8/3/5/8/12/17/24, $1,100 up to $260,000), cheaper machines (Auto Smasher $9,000, Auto Grill $30K, Auto Wrap $60K), Bucket 5/6 $40K/$70K, and each player's own levels cost the solo price in a party. Model: solo match ~24 min instead of ~30.5 (about 18% shorter), something to buy every 1-2 minutes, the last buy at ~88% of the goal. Parties of 2-3 finish a minute faster than solo, a party of 4 two minutes slower (was 4.5). Tested in Studio: every price, the pads, the 7-pip Cash Boost card. Also fixed the admin panel's "Skip the tutorial", which could leave no Conveyor pad.
  - **Blank Bucket picture** in the Upgrades window (first open only): the image was fine; the game's start-up preload of the UI icons passed them as text ids, which loads nothing (0 of 55 in a Studio test). It now preloads image objects (55 of 55), so window icons are ready before a window first opens. Both places; no upload needed.
  - **Indoor customers**: a sliding door beside the fridge (a copy of the back door, with a WELCOME plate). Some customers come from the parked cars, sit at a free table and are served there. The pay, timer and multiplier are the same as the drive-thru, and they share its arrival schedule, so they add no extra cash. Served guests eat, then leave; each table shows an eating timer.
  - **Tables**: three Kenney options ([[Make a Burger - restaurant table options 2026-10-30]]); **the owner picked the cloth table.** Each dining place now has a cloth table with four rounded chairs facing it (3 meshes uploaded, ids in `06 Attachments/models-final/upload_kt/`). Guests sit on them and get their burger on the cloth; tested in Studio.
- 2026-10-29 **owner's next request** (one-click smasher, live-only button bug, less repetitive, Classes stand, full stat reset, Starter Pack every round). Details in `game/WORKLOG-2026-10-29.md`. The tunnel mouths were paused for this.
  - **Red restock button worked only in Studio.** Both places stream the world in, and the button was set up once at start-up, before its parts had reached a live player's device. Now the restaurant and the lobby are Persistent models (they arrive whole and never stream out, as [[Models and Building]] says for critical things), the customer car is Atomic, and the client waits for the game to load. Tested in Studio; **the live game still needs a check by the owner after publishing.**
  - **"No access code for that match"** (admin panel) was a separate problem: the lobby saved a match's join code only after the teleport, in one try, and older lobby servers saved none. The lobby now reserves the match first and saves the code with retries. Only testable live.
  - **Mega Smasher is one click**: click or tap and the hammer slams, the patty is flat, the next lump comes up. Tested in Play with real clicks: 4 clicks, 4 patties, and the view closes after the last one.
  - **Starter Pack every round for 9 Robux**: it lasts the match it was bought in, and every match offers it again for its first 6 minutes (the owner's timer). Texts now say "1 click" and "Lasts this whole round!". Anyone who bought the old forever version keeps it. Tested in Studio.
  - **Reset all stats** (admin panel) now clears everything earned, including class, stored classes and this week's leaderboard rows; purchases and settings stay. Tested in Studio.
  - **Classes stand**: three Kenney-style options (A Class wheel, B Chef hat kiosk, C Capsule machine), all passing the Model QA, rendered in `06 Attachments/style-round/classes-stand/`. **The owner picked C, the capsule machine.**
    - Built at final quality (13 parts, 2,436 triangles). Its 13 meshes are uploaded; the ids are in `06 Attachments/models-final/upload_cs/mesh_ids.json`.
    - It stands in the lobby on the plaza's right side, facing the walk, opposite the Fastest board, with a CLASSES sign. Walk up and press E (or tap): the crank turns and the Classes screen opens. The HUD button stays.
    - Fixed on the way: the Classes screen showed a stray "VIP" tag over the lobby cash (the avatar copy kept its head tag).
    - Tested in lobby Play: opens from the stand, LEAVE brings the prompt back, no errors.
  - **Less repetitive**: [[Make a Burger - less repetitive ideas 2026-10-29]]. Waiting for the owner.
- 2026-10-28 **owner's Kenney picks**: "2 3 4 5 6 7 8 10 11 ... for the buildings around, keep them but change up the colors a bit, for the burger smasher, keep it as it is but this meat tenderizer put it in workspace for me to see, the rest change to kenny style".
  - Kept as Kenney kit models (numbers from `kenney-replaced-1|2.png`): 2 Patty, 3 Fridge, 4 Sink, 5 DiningSet, 6 Plant, 7 CeilingLight, 8 WallShelf, 10 LampPost, 11 BenchBin; buildings 12-14 kept, now in 7 wall/trim/accent colour sets, building by building.
  - Burger smasher unchanged. The Kenney food-kit meat tenderizer lies on the counter next to it as a labelled preview (`workspace.KenneyPreview_MeatTenderizer`, not used by the game; 3 meshes, ids in `models-final/upload_kp/mesh_ids.json`).
  - **Everything else is now the Kenney-style rebuild** (the review sheets' middle column): the 34 other review models plus 1 Burger, 9 Tree and 15 Car. 254 meshes uploaded (owner's request), ids in `models-final/upload_ks/mesh_ids.json`. Each swaps in place of the model it replaces, with the same part names; originals kept in `ServerStorage.OriginalAssets`. Match and lobby rebuilt.
  - Fixed in passing: the grill's lamps lit over the wrong column (the model is turned round); each lamp now sits over its own slot column.
  - Tested in Studio Play: the full burger loop (meat, smash, grill, wrap, sell), all three auto machines working on a moving line, bucket in hand, truck delivery, back door, customer car with driver; no script errors. Not checked: the lobby by eye (checked by mesh ids), phones/tablets, two players.
- 2026-10-25 live play test of the dressed restaurant: restock, truck, pile, smash, grill, wrap, sell, conveyor and all three machines worked with no errors. Fixed what looked wrong:
  - Colours: the Blender palette was too dark in Roblox (burnt buns, maroon meat), so every model colour now gets a mild lift, c^(1/1.6), chosen by a side-by-side test in game. The floor red and counter front are calmer.
  - Smash view: the hands and smasher were hidden behind the progress bar, so the smasher now hovers lower and the camera sits further back.
  - Goal highlight: it tinted the meat orange and showed machine bodies through the counter, so it now respects depth.
  - Customer drivers were hidden: every driver's head now sits in the car window, the car glass is clearer, and the drive-thru window is open.
  - Bigger meat on the pile, patties and burgers on the grill, and items on the belts.
  - Station signs moved up so the Auto Smasher no longer covers them.
- The fixes are checked by numbers; looking at them on screen again is still to do (the screen went to sleep).
- 2026-10-25 second live check, with the owner keeping the screen awake: colours, pile and grill sizes, the smash view with the hands, and the signs all look right. Two more fixes: the Auto Smasher is scaled to 0.75 so the MEAT sign stays readable, and the customer car's cabin was a closed box hiding the driver. The car model was rebuilt with an open window band (roof and four pillars) and its body mesh re-uploaded as asset 101001674389959; the old one, 128616380018589, is unused. Drivers are now clearly visible through the glass (at 0.8 transparency).
- Vault: [[Blender to Roblox Export]] updated with the colour rule c^(1/1.6), the calmer big-surface colours and glass, and the AssetService upload route (now tested).
- 2026-10-25 UI: the owner approved the 18 Figma frames. The 53 icons were uploaded to the owner's Roblox account (owner approved; ids in `06 Attachments/ui-icons/uploaded_icon_ids.json`, route in [[UI Icon Upload]]). The match place now has 12 ScreenGuis in StarterGui built from the Figma frames ([[Figma to Studio Import]]): HUD, Upgrades, Shop, Gift, Settings, StationUi (smash + wrap), Popups, LeaveConfirm, YouWin, and Cutscene, Tutorial and Loading (built, switched on later). Window titles use Montserrat Black because Inter is not in Roblox.
  - Wired and tested by driving the server (the display was asleep, so no clicks or screenshots): goal bar and banner, cash count-up, the six upgrade cards (prices green/grey, pips, effect text, buying through the server), "Carry More level 1!" banner, toast, denied, item pop and money pop, the smash and wrap screens opening with the right icons and key caps, YOU WIN with time, burgers sold and cash, and LEAVE (in Studio it says teleport works in the live game). No script errors.
  - Not checked yet: the screens on screen next to Figma, button clicks (windows, settings toggles, shop and gift), the per-frame smash and wrap updates, and phone/tablet sizes.
  - Waiting on the owner: create the Vacuum Starter game pass and the gift product (their buttons say "Coming soon!" until the ids are in Config); lobby cash on YOU WIN stays hidden until saving exists. The lobby screens are built in the lobby place with the lobby step.
- 2026-10-25 saving, tutorial, cutscene and lobby (owner: "move on with those"):
  - **Saving** ([[Data and Saving]], [[Data Service Module]] copied unchanged): one profile per player shared by both places: lobby cash, wins, best time, burgers made, daily streak, group reward, tutorial and cutscene flags, settings. A win gives every player in the restaurant +50 lobby cash, a win and their time; every sale counts as burgers made for everyone (co-op). Weekly leaderboards (wins, fastest win, burgers made) use one OrderedDataStore per board per week, resetting Monday 00:00 UTC. Studio uses its own store names, and Studio's API access is off, so play tests save to memory only.
  - **Cutscene** (first match only, skippable): a colourless flashback where a boss avatar fires you, your answer with your own name, then colour returns over your restaurant: "Make burgers. Sell them. Win!" (about 8 s).
  - **Tutorial** (first match only): six steps (press the button, grab meat, smash, grill, wrap, sell) with a yellow bubble over the next thing to use and "Step N of 6". The bubble uses the HUD's one-goal tracker, so steps done early or by a friend never leave anyone stuck. Meanwhile the HUD shows only cash, held items and LEAVE; the rest pops in after "Great job!".
  - **Lobby place**: a grey-box plaza (its final models still need a Style Selection Round) with 4 party pads and the "MAKE A BURGER" sign. Stepping on a pad opens Your Party; the first player leads and presses START (3-2-1), then the party teleports to a fresh reserved match server with its size in the teleport data (the match uses it for the goal and the co-op bonus). Lobby HUD with lobby cash, a guide beam to the nearest free pad, Daily Rewards (25-300 lobby cash over 7 days, forgiving: missing days never resets), the weekly Leaderboard and Group Rewards (+100 once, for group members). All lobby screens are from the approved Figma frames.
  - Tested in Studio by driving the server (the display was asleep): profile load and save, settings save, the cutscene running and handing over, all six tutorial steps and the HUD coming back, win rewards (+50, win, best time), joining and leaving a pad, the party window, START countdown, daily claim and "come back tomorrow", the daily cards, the leaderboard request and filling it, group "Coming soon!". No script errors in either place.
  - Not tested: real DataStores (Studio API access is off), teleports both ways (live game only), two or more players in one party, Roblox's invite prompt, a real group, anything on screen (looks, clicks, camera moves, the bubble's position, the guide beam), phone sizes.
  - Waiting on the owner: save and publish both places; set `Config.GroupId` to the owner's group; optionally turn on Studio API access to test real saves.
- 2026-10-25 store and sound:
  - **Vacuum Starter** (the only thing sold, [[Purchase Handling]]): owning the game pass or being gifted it makes the restaurant start with the Vacuum (level 1) for the whole party. Gifting: pick a friend in the Gift window, buy the gift product; the gift lands at once if they are there, or on their next join through a gift inbox. Shop and HUD show OWNED; friends who have it show HAS IT. Tested with a Studio-only hook (ids still 0): inbox gift, receipt granted once, retry not granted twice, no-recipient receipt waits, pass applied.
  - **Sound** ([[Sound Library]]): lobby music "Playtime", match music "Funny And Cute Cooking Show", a countdown beep for START, a ding for each tutorial step, a short win jingle (the old "Fanfare" was a 170 s track) with the match music fading on a win, and a soft hover sound on every button. All load in Play tests; the owner still has to listen and swap any that do not fit.
  - Waiting on the owner: create the Vacuum Starter game pass and the gift product (Robux price is the owner's call; the UI shows 99) and send their ids for `Config.VacuumStarterPassId` / `Config.VacuumGiftProductId`; audition the music and sounds.
- 2026-10-25 finishing pass (owner: "finish everything left ... then we'll fix it up"):
  - **Held tools**: everyone carries the kitchen's best tool in the right hand, so friends see it: the Bucket from bucket level 1, the Vacuum once bought. In first person the tool sits at the lower right and the items you carry stack at the lower left as the real food models. Both bob as you walk and lag a little on fast turns, and the tool scoops when you grab. Hidden at stations and in the cutscene.
  - **World sounds**: the grill sizzles while any patty cooks (only heard near it); the truck honks when it arrives.
  - **Match quality pass**: 206 parts, all anchored, no collidable visual meshes, no lights, streaming on.
  - **Lobby dressed** with the restaurant's own final models (Cartoon Furniture, nothing new uploaded; no Style Selection Round, since the owner said finish now and fix later):
    - checker floor; the restaurant kit at 2.5x as a giant open shop behind the pads, with the BURGERS sign, the burger emblem and a menu showing meat > patty > burger > wrapped; a "MAKE A BURGER" roof sign
    - two giant burger statues by the spawn that slowly turn and bob
    - the delivery truck and two cars (one yellow) on parking lots
    - red and yellow arches behind the pads; lamps, trees and grass; a round spawn pad
    - the match's lighting
    - 261 parts, all anchored, no collidable meshes (invisible blockers give the shop, statues and vehicles their shape). Script: `lobby/build/DressLobby.luau`.
  - Tested in Studio: lobby spawn, joining and leaving a pad, walking inside the shop, no script errors; match smoke test (bucket appears in the hand and goes away, no errors).
  - Not checked: anything on screen (the display was asleep, so screenshots timed out), the statue spin and the first-person bob and sway (they only run while the screen draws), phone sizes.
  - The lobby Studio reconnected during a test and the last script install was missing afterwards (re-installed). Save both places soon.
  - Waiting on the owner:
    - save and publish both places
    - set Lighting.Technology to ShadowMap in both places (scripts cannot)
    - send the pass and gift product ids, and set `Config.GroupId`
    - audition the sounds
    - look at the lobby and the held tools on screen
