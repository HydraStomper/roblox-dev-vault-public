---
type: note
tags: [shear-the-sheep, plan]
---

# Shear the Sheep: next work queue

## Owner's answers, 2026-11-08 (STARTED)
Order: Task A first, then Task B, then Task C last.
- Phase 1, sheep that react: "a great idea", build it.
- Phase 2, shearing with skill: must be simple, it is a game for kids.
- Phase 3, throwable wool: build it as a test; keep the old version so this one system can be put back. Ask the owner if they like it when done; keep it only if they do.
- Phase 4, herding gates and the Mega Ram boss: discuss more before building.
- Phase 5, co-op actions: the owner did not understand it; explain it in plain words.
- Q1: keep the real coins, badges and rewards; No Rewards is only a Studio test mode.
- Q2 (which phases): "What you suggest" (0, 1, 2, then 3 as a test).
- Q3 (wool never drops): change it as a test only.

## Task C done, 2026-11-09 (both Studio places, NOT published)
Played as a new 8-year-old (lobby, party, perks, daily, opening, tutorial, HUD, hints). Clear already: lobby ("Step on a glowing pad!", big PLAY), party window, one-step-at-a-time tutorial with arrows, gate and sale moments.
Struggles found and fixed:
- Daily window stayed open after CLAIM (only a small X): now closes by itself 1.2 s after the reward pop.
- "Group" button meant nothing: now "Free Gems".
- Perks used percents and "Mutation": now plain words (More coins for wool, Carry more wool, Rare Wool Luck: Find rare wool more, Get more gems, Start with coins).
- Tutorial never said how to shear: now "Walk to a sheep: 3/20 wool", then "Click (phone: Tap) the sheep to shear it! 3/20 wool".
- "Wool Press" did not match the green SELL sign: every line now says "Walk onto the SELL pad" (tutorial, goal, basket full).
- "Too high! Use your lift with key 3" showed before owning a lift and on phones: now "Get a Lift at the Gear Shed" / "Press 3 for your lift" / phone "Tap the lift button to go up".
- "Cursor" words: now "Press ALT to use your mouse" / "Press ALT to aim again" / "Mouse free! Press ALT to aim again".
- "x1.00" beside the coins: hidden until wool sells for more (it also was never refreshed at start).
- Nothing explained the sparkle: one-time tip "Snip the shiny gold spot for a big poof of wool!".
Tested in Play: daily auto-close, Free Gems, perk words (picture), Walk/Click lines, SELL pad lines, ALT line, sparkle tip, multiplier refresh. Not seen on screen: the new too-high line (could not aim at an out-of-reach tuft in the test). Ideas not done (ask the owner): "0/4" pad signs could say "players"; the mutation tag "GOLDEN x3" could drop the "x3".

## Task B done, 2026-11-09 (both Studio places, NOT published)
Audit (what a player saw before):
- Clear already: snips, a sheep finished, selling, full basket, gates, goals, class spin, the end screen.
- Weak: buying in the Barn/Gear Shed (cash sound and confetti on the shelf only, nothing saying what you got or the level); badges (one small line); daily/group rewards (one small line).
- Missing: buying a perk (nothing at all); not enough gems for a perk (nothing); Robux purchase going through (nothing); a field fully sheared (nothing); Fluff Bomb while recharging (a pretend explosion that did nothing); no reason given when a Barn buy is refused (locked, owned); picking a look (no pop).
Built:
- `shared/UI/Celebrate` (both places): big centre moment with the item's icon, word, line, star burst and sound: NEW TOOL!, BIGGER BASKET!, NEW HELPER!, UPGRADED! (with level), LIFT BOUGHT!, TRACTOR BOUGHT!, PERK UP! (with level), BADGE!, DAY n REWARD!, THANKS FOR JOINING!, THANK YOU! (Robux), FIELD CLEARED!. New remote `Reward` (badge, daily, group, robux); badge, daily and group toasts replaced.
- Barn: "You need N more coins!", "Buy the X first!", "You already have this!" / "maxed out". Perks: "You need N more gems!", "maxed out".
- Fluff Bomb: icon dims while recharging, pops with a sound when ready, a press too early buzzes and shakes the slot (no fake explosion).
- Looks picker: the look you put on pops.
Tested in Play: tool, upgrade, basket, First Snip badge, field cleared, daily, perk (real button), not-enough gems (real button), not-enough coins (real Barn Buy button), VIP thank-you (Studio grant), bomb recharge with real clicks. Not tested: a real Robux purchase (ids are 0), the looks pop, group reward (needs the group).

## Owner round 2, 2026-11-08/09 (built and tested in Studio, NOT published)
Owner's words: "remove the throwing, megaram as a boss, lots of invisible barriers because of the sheep ... make sure that i can get on the sheep but at the same time doesnt limit me from riding the tractor, or walking around under them or near them. For the actions like sleeping and ramming, i need it to be more satisfying ... clearer ... after that move onto the rest of the phases, do not stop for anything".
- Throw removed everywhere (code kept in `backup/2026-11-08 removed wool throw/`). Wool never drops again.
- Big sheep (Fields 6-8): the full-height invisible block is gone. Only a thin floor on the sheep's back, solid only while your feet are above it and never while seated. Mega Ram: its ground-to-back block is gone, only its back is solid (from above). Tested: standing in the middle of a Huge Woolly on the ground (no push), dropping onto its back (stays on top), standing on the Mega Ram's back. Driving the tractor under a sheep NOT driven in a test (the floor is off for anyone seated).
- Moods made clearer: mood words twice as big; ram: red flashing lane on the grass while it aims (1.8 s), "!" and snort, charge whoosh, "Bonk!" with stars when it hits, "Nice dodge!" when it misses you, "Dizzy!" with bigger stars, and cuts hit 2x while dizzy; sleepy: little Z's float up all the time, "Shh!" when you walk up, a jump (reported by the player's own game) wakes it with a hop and "!", "Yawn..." when it lies down again; shy: startled hop, "Phew!" with a puff. A one-time tip for each kind (Notify). Tested: lane, bubbles, dodge vs hit, Shh and tip, jump wakes, teleport does not.
- Mega Ram boss (`MegaServer` boss, `BossClient`): every 22 s with players within 110 studs it rears up (red "!", rumble), stomps, and an orange shockwave ring rolls out 80 studs; "JUMP!" on screen; feet off the ground = "Jumped it!", on the ground = "BONK!" and a push (no damage). Then dizzy 8.6 s: every cut counts 3x. If nobody cuts for 10 s while players stand by, a tuft grows back every 1.5 s. HUD bar reads "MEGA RAM n/600 wool". Tested: rear, stomp, ring, BONK push (10 studs), Jumped it (timed jump), regrow (590 to 597), dizzy cuts 41 vs 14 snips per tuft.
- Not decided/built: herding gates (Phase 4a), co-op actions (Phase 5). Next: Task B, then Task C.

## Task A built, 2026-11-08 (In Game + lobby Studio places, NOT published)
Old files: `06 Attachments/shear-the-sheep/backup/2026-11-08 before Task A/`. Each system has a switch in `Config.Test` (false = as before).
- Phase 0, No Rewards (Studio only): workspace attribute `DevNoRewards = true` before Play. No coins/gems on screen, no gems, badges or goals; every gate opens after 8 sheep; each field hands over its tool and basket; goal line reads "Shear 3/8 sheep for Clover Field". `NoRewardsServer` counts snips, sheep, sparkles, sells, throws and prints `[Metrics]` a minute (also with `DevMetrics`). Tested in Play.
- Phase 1, moods (`MoodServer`, FlockClient): Puffball and Cloud Sheep are shy (run 25 studs once, "Phew!", then stay); Cotton Ram and Yeti are rams (red "!", 1.3 s, charge, push without damage, dizzy stars 4 s, once each); Big Fluff and Huge Woolly sleep ("Zzz", lie low), a jump within 16 studs wakes them (they trot off, sleep again 5 s later), not once you start cutting. Lambs, Woollies, Golden Giant and Mega Ram stay calm. Tested in Play: ram cycle and push (player pushed 10 studs), shy, sleep and jump-wake (after a fix: the server now notes jumps every frame).
- Phase 2, sparkle tuft (`SparkleServer`, ShearServer pop): a glowing yellow tuft with stars on the sheep you stand by, hops every 3 s; one snip on it pops the wool round it (radius 1.8 x scale). Aim helps toward it. Tested: hop, pop via the real remote (3 tufts at once), wool to the basket.
- Phase 3, throw wool TEST (`ThrowServer`, `ThrowClient`): with wool and the shears out, look at a Wool Press, it lights (white = in, orange = a bit off), tap throws a ball (20 wool or a fifth of the basket). In = "Swish!" and a sale. A bit off = a ball on the grass beside the press: walk over it or it rolls back after 15 s. Looking away never throws. Tutorial keeps "sell a full basket". Tested: refused in tutorial, hit sale (12 wool, 12 coins), miss placement (fixed: no longer inside the Barn), walk-over pickup, roll-back, and a real mouse click on the lit press.
- Not tested: a real phone, other players watching, rams near a lift or a tractor, a run saved while a ball lies on the grass (that wool would be lost on Continue).
- Waiting on the owner: do they like the throw (keep or put back)? Phase 4 to discuss. Phase 5 explained again.

Saved 2026-11-07. The owner said: "only learn from it ... I'll tell you when to start." Related: [[Shear the Sheep]], [[Shear the Sheep Handoff]].

## Task A: does the game stand on its own without rewards? (owner, 2026-11-07)
Owner's words: "simulate this Roblox game as an 8 year old with all coins, XP, badges, and rewards removed. Identify whether the actual gameplay is still fun, then improve the core mechanics until it can stand on its own."

What I found (from the game's numbers and this session's tests, not a separate no-rewards play run):
- Not fun past about 3 minutes, and not finishable: gates cost coins, so a player is stuck in Field 1.
- With the starting scissors and no upgrades: Lamb about 1 s of holding, Woolly about 5 s, Golden Giant about 14 min, Mega Ram about 80 min.
- The core action has no choices, no skill, no surprise, no risk and nothing to do together. The walk to the press and the lift exist mostly to serve the economy.
- Good and worth keeping: the rising "poof" sounds, wobble, confetti, bald-sheep hop; giant sheep; tractor, lift and standing on sheep as toys.

Proposed plan (each phase needs the owner's OK, it changes the core and goes past the GDD):
0. A Studio-only "No Rewards" test mode: hide coins, gems, badges and objectives; gates open after shearing a set number of sheep. Measure actions per minute and time to the first "wow".
1. Sheep that react: skittish lambs run from sprinting, rams charge (dodge them), sleepy sheep wake if you are loud. A new sheep personality per field.
2. Shearing with skill: a drag "clean cut" stripe, moving golden tufts to aim at, a rhythm combo.
3. Wool as a toy: throw wool balls into the press from range instead of walking. This breaks the owner's earlier rule "wool never drops": ask first.
4. Goals from play, not payment: herd sheep through gates; the Mega Ram as a boss (charges, dizzy windows, wool grows back, needs the whole party).
5. Co-op verbs: one herds or holds, one shears; giant sheep need two players.
Then re-test as an 8-year-old with rewards off, turn rewards back on, rebalance prices.

Open questions for the owner (asked, not yet answered):
1. Keep the real game's coins, badges and rewards, and use No Rewards only as a Studio test mode? (my recommendation)
2. Which phases? (suggested: 0, then 1 and 2, then a test with real kids)
3. OK to change "wool never drops" for Phase 3?

## Task B: visual feedback for every action (owner, 2026-11-07)
Owner's words: "find every action in my roblox game that lacks visual feedback, and add clear responses for purchases, upgrades, and completed tasks"
- Go through every player action (buy, upgrade, equip, sell, gate, lift, tractor, shed, objectives, tutorial steps, perks, classes, daily reward, cosmetics, admin panel). For each, note what the player sees and hears now, and whether that is missing or weak.
- Then add a clear response for purchases, upgrades and completed tasks. The Kit style and the existing Fx pieces are the place to start: confetti, star, ring, the Spent remote and the Milestone sound.
- New visible elements need the owner's look first ([[confirm-new-visuals-first]]).

## Task C: an 8-year-old with no help (owner, 2026-11-07)
Owner's words: "simulate an 8 year old playing this game with no help. find everything the kid struggles to understand and simplify it."
- Play the lobby and a run from a new player's point of view, without me explaining anything: party pads, Start, the opening, the tutorial, the Barn boards, the Gear Shed, the lift, the tractor, gates, the Robux Shop, Index, Settings, classes and perks in the lobby.
- List every point a kid would get stuck, misread or ignore, with the exact words or screen, then simplify (fewer words, one clear next step, pictures over text).
- Task A's findings may overlap; do this one with rewards ON, as the game really is.

## How to do these well (from my advice to the owner, 2026-11-07)
- Find the fun with a gray-box core first; test with numbers hidden.
- Check each action for choices, skill, surprise, risk and playing together; an action with none is a chore.
- Fix the cause, not the symptom (the lift patched slow tall sheep).
- Watch real kids without helping; note the minute they get bored.
- One theme per round; requests say what is wrong, the feeling wanted, an example, and how we know it is done.
- Test on a real phone after every round (the Studio emulator reports a keyboard).
