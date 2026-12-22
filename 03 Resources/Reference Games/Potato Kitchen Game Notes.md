---
type: reference
tags: [reference, game-analysis, coop, horror-lite]
status: in-progress
---

# Potato Kitchen (title unconfirmed) - How It Works

Played live by the AI on the owner's PC. This is a **reference game** (not the owner's game). Only what was actually seen is written here. Unconfirmed items are marked "not seen".

## One-line pitch
Co-op (1-4 players) shift in a spooky fry kitchen: grab potatoes from a giant pile, peel them, process them, sell the fries, survive the night, and use up the whole pile to find the key and win.

## Lobby (hub)
- Halloween-themed street hub with a big "CHAPTER 2" countdown timer sign (limited-time chapter).
- Several round pads (white discs with a glowing ring). Walking onto a pad = join a team lobby. Above each pad: player count (1/4, 1/3, 1/2) and the host's level in a yellow badge.
- Pad UI when standing on it: **Friends only** toggle, **Starting in N** countdown (15 s), **Leave** button, tip text ("Private servers give +25% cash, free with Roblox Plus").
- Round start: full-screen "Teleporting..." with a spinning potato and floating fries, then a "DAY 1" cinematic (skippable with SPACE).
- HUD: gems (purple), candy (event currency), two active boosts with timers (1.5x Gems, 1.5x Candy, about a day left), leaderboard board "ROBUX SPENT" (shows the monetization is pushed hard).
- Right-side menu buttons: **Upgrades** (green), **Achievements** (blue, red badge shows claimable count), **Shop** (yellow, Robux). Bright, chunky, checkered-pattern buttons.

## Upgrades (permanent, bought with gems)
| Upgrade | Effect | Levels | Level 1 cost |
|---|---|---|---|
| Money Multi | earn more money in every kitchen (x1 to x1.2 per step) | 5 | 40 gems |
| Lives | survive more deaths per run (1 to 2) | 2 | 250 gems |
| Walk Speed | run faster (+0 to +1) | 5 | 25 gems |
| Gem Bonus | more gems per run (x1 to x1.1) | 5 | 50 gems |
Dots under each card show level progress. Achievements also include "Maxed Out" and "Fully Loaded (max all 4 upgrades)".

## Achievements (42 total, gem rewards, Claim button)
- Progress bar at top: trophies (14/42) and gems earned (30/2,735).
- Reward tiers by color: green (easy, 15 gems), blue (30), purple (60), pink (125), orange (250).
- A small orange bat badge marks limited-time **Halloween** achievements.
- Examples seen: First Shift (play first game), Night Owl (survive first night), New Apron (spin first class), Five-Star Fryer (get a 5-star review), Lights On! (fix power in a blackout), Full Kitchen (unlock 5 machines), Small Fry / Fry Factory / Fry Empire (sell 1,000 / 75,000 / 200,000 fries), Cha-Ching! and Fry Millionaire ($500K / $1M in one game), Spud Kaboom (blow up pile with TNT), Basement Bound / Escape Artist / Potato Legend (win 1 / 10 / 50 games), Better Together (win with a team), Peel Appeal (peel 250 potatoes by hand), We're Closed! (shut out 25 possessed cars), Belt Bouncer (shoo 10 Belt Eaters), Robot Whisperer (reboot 200 jammed robots), Can't Catch Me (escape 75 monster chases), Night Shift / Graveyard Shift (survive 100 / 250 nights), Pile Muncher (use up the whole potato pile), Hard Boiled / Hard Muncher (win in Hard Mode), Lucky Roll / Golden Apron (roll Epic / Legendary class), Level Up! (first upgrade), Back for Seconds / Loyal Crew (play on 3 / 14 different days), Pumpkin Bomber (25 Spooky Bomb blasts), Candy Crew / Sugar Rush / Candy Baron (sell 500 candy fries, earn 1,000 / 5,000 candies), Chest Hunter / Hoarder (open candy chest 10 / 50 times).
- What this tells us about the game: there are **classes** (rolled by spinning, with rarities up to Legendary), **Hard Mode**, **monsters that chase you**, **blackouts** you fix, **possessed cars** (customers) you turn away, **robots that jam**, **belt eaters**, **TNT** to blow up the pile, a **basement** goal, and a **limited-time Halloween event** with candy fries, a candy chest and spooky bombs.

## Round flow (what was played)
1. Spawn inside the kitchen, first person, clock **8:50 AM** in the top right (heart icon = lives). Money counter on the left starts at **100**.
2. A guide arrow and yellow chevrons on the floor lead to the first objective. A wall poster shows the loop: **Collect, Peel, Process, Sell, Stay safe**.
3. Walk through the back door to the yard with a giant **potato pile**. An objective bar at the top reads **"Potatoes used"** (the whole pile must be used up).
4. A short cutscene shows a padlock on a trapdoor ("So that's what it opens."): the story goal is to reach the key under the pile and open the basement.
5. Game clock runs fast (about 10 in-game minutes every few seconds of real time).
6. Aim at a potato (crosshair turns yellow) and click with the Hand tool (hotbar slot 1) to pick it up. **Q** drops it.
7. Carry it to the kitchen. Prompt **"E: Peel potato"** appears at the cutting board.
8. Peeling is a mini-game: first-person view of the potato on the board, a glowing ring marks where to scrub; **hold the mouse and scrub back and forth** over the ring; progress bar "Peeling N%". The potato rotates as the peeled area grows. Reached 100% with the equipped **Diamond Peeler** (tool name shown bottom-left; whether better peelers are faster was not tested). **X** leaves the station.
9. After peeling, **E: Put in crate** at the counter stores the potato (the same spot then offers **E: Take potatoes**).
10. **Machines are bought with in-round money by walking onto a glowing pad.** Each pad shows the machine name and price. Green pad = you can afford it, red pad = you cannot. Seen: **Conveyor $60** (bought by walking on the pad; money went 100 to 40) and **Auto Peeler $500**. The Full Kitchen achievement says there are **5 machines** to unlock.
11. The bought **Conveyor** is an outdoor belt that runs from the yard into the kitchen window (an arrow on the wall shows the direction). Holding a potato and clicking the belt puts it on, and the belt then animates and carries it inside. Money is earned later from selling fries; no income was seen in this short test.
12. Also seen: a **SHOP** board on the kitchen wall (tools) and a customer order window with a **star rating** (customers rate you 1-5 stars).
13. **Day and night:** the clock runs 8:50 AM to evening, the sky turns dusk-red around 7 PM, and at about 8 PM the clock icon changes from a sun to a moon (night). Kitchen lights go dark blue at night. The first quiet minute of night had no events while idle (nothing was producing).
14. Hotbar: slot 1 Hand, slot 2 red cup/item. Alt unlocks the mouse for UI. B = emotes.

## Controls
WASD move, mouse look (very sensitive), left click use tool / grab, Q drop, E interact, X leave a station, Alt unlock mouse, B emotes, SPACE skips cutscenes.

## Design lessons to reuse (kid-friendly)
- One clear poster explains the whole loop in five words. Great for kids.
- Floor chevrons plus a floating arrow always show where to go next.
- Every action has a mini-game with a glowing target ring and a % bar. Always clear what to do.
- Rewards everywhere: gems from runs, achievements with a big Claim button, daily-style boosts with timers.
- Co-op pads with a visible countdown make teaming up easy, no menus needed.
- Colors: chunky buttons, thick dark outlines, green = go, red = leave, bright candy colors.
- Monetization used here (for awareness only; the vault rules still say fair, never pay-to-win): Robux Shop button, private servers with +25% cash, boosts, a "Robux spent" leaderboard.

## Not seen yet (do not assume)
Processing machines other than the Conveyor, the full selling flow and fry income, blackouts, monsters and chases, possessed cars, lives and death, class spin, the in-round shop contents, Hard Mode, how a round is won or lost, and whether peeled potatoes need a different path than raw ones. The test round was left running at about 12:20 AM with $40.

## How this was tested
One solo round (1/4 pad) played by the AI on the owner's PC through computer control. Roughly one in-game day was covered. Screenshots were read for every fact above. Nothing was bought with Robux and no gems were spent or claimed.

Detail notes: [[Smash Mechanic]] (hold-and-move press, blackout and lives, game over screen)

Related: [[Game Design]], [[Kids Audience Rules]], [[Core Loop and Progression]], [[Genre Patterns]], [[Game Feel]]
Detail notes: [[Smash Mechanic]] (hold-and-move press, blackout and lives, game over screen), [[Grill Mechanic]] (grill timing, burger result, give-burgers step)
