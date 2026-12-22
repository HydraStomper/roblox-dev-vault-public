---
type: reference
tags: [reference, game-analysis, mechanic, minigame]
status: tested
---

# Smash Mechanic (Meat Press) - How It Works

Part of [[Potato Kitchen Game Notes]]. Tested live by the AI on the owner's PC in two rounds. Only what was seen and measured is written; guesses are marked.

## What it is
A first-person **cooking station mini-game**: you grind a lump of raw meat flat under a press to make a **patty**. It is step 2 of a 6-step cooking objective chain (dots under the objective name at the top): step 2 **"Smash it!"**, step 3 **"Grill it!"**. Steps 1 and 4-6 were not seen.

## Why you do it (story goal)
A round starts with the banner **"OBJECTIVE: Find the key. It's hidden in a meatball."** So smashing and cooking meat is how the player digs out the key that opens the basement. You carry meat to the station with a small carry limit (a counter on the held meat read **1/2**).

## The right way: HOLD and MOVE (this is the real mechanic)
1. Walk to the press. The prompt **"E: Smash meat"** shows (in the second round the station opened just by walking up to it).
2. A close-up camera shows the meat lump on a plate under a black press (the press is held in the player's two black gloved hands, always centered on screen). Top bar: **"Smashing 0%"** and **"Meat left: 1"**. Bottom: red **LEAVE (X)**. Right: orange **x1** badge (batch size).
3. **Hold the left mouse button and move the mouse around over the meat** (small wiggles, left and right and a little up and down). The press grinds the meat while you hold and move. Release to stop.
4. At **100%** the camera pulls back, a **raw patty** appears in your hands (an **x1** tag shows), and the objective switches to **"Grill it!"**.

### Measured (hold and move, round 2, fresh station)
| Step | Progress |
|---|---|
| Start | 0% |
| After the first small wiggle (about 3 mouse moves, held) | 35% |
| After the second wiggle | 42% |
| After the third wiggle | 79% |
| Released the button for about 1 s | stays at 79% (no progress without holding and moving) |
| One more hold with 7 small moves | 100%, patty made |
Total: **4 holds with about 19 small mouse moves, roughly 5 seconds**. Round 1 (first hold and move, power out): 0% to 77% in one sweep.

### Measured (clicking only, round 1 earlier)
Clicks gave tiny, uneven gains: 31%, then 64% on the first two taps, then 1% or 0% on repeats, and only 5-6% per click after that. Six very fast clicks gave nothing. It took about 30 clicks and several minutes. **Clicking is the wrong way; holding and moving is about 20 times faster.** Pressing Space or E at the station does nothing. Dragging the mouse straight down turned the camera instead of smashing.

## Controls that mattered
- **Hold left mouse + move** = smash. **E** start, **X** leave, **Q** drop item, **Alt** unlock mouse for UI.
- Mouse movement also turns the camera very sharply at the station: a few pixels change what is under the press. Keep wiggles small (about 5-10 px).
- Arrow keys do not turn the camera at the station.

## Related systems seen while testing
- **Lives (hearts):** top right. A round starts with **2 hearts**. Losing both ends the run.
- **Blackout:** a red banner **"The power is out! Reset the breaker!"** with a timer bar. If you do not reset the breaker in time, the next message is **"You lost a life! The power stayed out too long!"** (round 1: lost the last life this way at about 3:23 AM and the run ended).
- **Game Over screen** (seen once): **Time 0:07:44, Money earned $0, Burgers sold 0, Patties smashed 2, Days survived 1**, plus a purple **GEMS +15** box ("Days survived +15"), then an automatic **"Teleporting..."** back to the lobby.
- **New shift screen:** black screen with a burger icon, **"CLOCKING IN FOR YOUR SHIFT. Don't trust the night shift."**
- **Night:** at about 8 PM the clock icon turns to a moon, a **"Night falls..."** notice appears, the kitchen goes dark blue, and a dark creature with two glowing white eyes appeared near the stove (round 1). Behavior not tested.
- The game has at least **two kitchens/orders**: the potato and fries kitchen and this burger (meat) kitchen. Both share the clock, hearts, money, objective bar, blackouts and night.

## Feedback and feel (what the game does well)
- Clear world label ("E: Smash meat"), a % bar, and a "Meat left" counter.
- Close-up camera makes the action feel physical.
- Finishing is rewarded instantly: a patty appears and the objective changes.
- The orange x1 badge hints that upgrades raise the batch size (x2, x3). Not tested.
- The press in the player's hands reads as a tool you are actually using.

## Design lessons for our games
- **Hold-and-scrub is a great kid-friendly input**: no timing, no precision, always works. Make progress rise only while the player holds and moves, and show the bar rising so they see it working.
- If tapping also works, make sure it is not the confusing slow path. Here taps gave random tiny gains and felt broken, so the game should show a hint like "Hold and wiggle!" at the station. It currently shows none.
- Show a target ring or highlight (the peeling station does, the smash station does not).
- Warn clearly before a punishment: the blackout banner and bar are good, but a kid busy at a station can miss it. Add a loud sound and a screen flash.

## Not tested
Whether leaving mid-smash keeps progress, what x2/x3 does, the grill step and the rest of the 6-step chain, the key and basement ending, the creature's behavior, and how fast the breaker can be reset.
