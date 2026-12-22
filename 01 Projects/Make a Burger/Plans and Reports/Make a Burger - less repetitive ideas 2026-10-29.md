---
type: note
tags: [make-a-burger, game-design, proposal]
status: waiting-for-owner
---

# Make a Burger: making a match less repetitive (2026-10-29)

Owner: "as of right now the game is quite repetitive, so figure out what we can change to make it less repetitive and let me know". Project: [[Make a Burger]]. Rules these ideas follow: [[Kids Audience Rules]] (one new idea at a time, shown with a picture and few words), [[Game Feel]], fair never-pay-to-win monetization. **Nothing here is built yet.**

## Why it feels repetitive now
- For about 30 minutes the player does the same loop: meat → smash → grill → wrap → sell to one car. Nothing different happens on the way.
- Every car is the same customer with the same kind of order.
- The only goal is one big number ($1,000,000). The money bar moves slowly, so for long stretches there is nothing new to aim for.
- Upgrades and machines make the loop faster, but they don't change it.

## Ideas, best first

| # | Idea | What the player sees | Why it helps | Work |
|---|---|---|---|---|
| 1 | **Rush hour and special cars** | Every 3-4 minutes a banner: "RUSH HOUR!" (60 s, cars twice as fast, cash x2), or a **golden car** that pays x3 if served in time. | It creates short exciting peaks instead of one flat half hour. Teams have to work together for a moment. | Small. Code and a banner. The golden car is a recolour of the Kenney car. |
| 2 | **Stages with something new each time** | The goal is split into 4 stages ($50K, $200K, $500K, $1M). Each new stage has a big moment, and something new appears: a new customer type, a new decoration, then a bigger dining room. | Kids get a clear next goal every few minutes, and the restaurant visibly grows. | Medium. Stage logic and the progress bar. Each unlock is a model that goes through the vault's model round. |
| 3 | **Bigger and different orders** | Each car shows its order as pictures over the window: 1, 2, 3 or 5 burgers. Now and then a **party bus** wants 10 for a big payout. | Each sale feels a bit different. Players plan ("we need 10!"). | Small to medium. Order bubble UI, the sell check, and one bus model. |
| 4 | **Quick challenges** | A small card on the HUD: "Serve 3 cars on time in a row!" or "Smash 10 patties in 60 s!", with a cash reward. A new one comes after each. | Short goals with a reward, always something to do right now. | Small. Code and one HUD card. |
| 5 | **Funny kitchen surprises** | Once in a while a raccoon runs in and grabs a patty (click it to scare it off), or the grill smokes (click the fire button). Always a one-click fix. | It adds a laugh and a reason to look around, with no punishment if you're slow. | Medium. A raccoon model (vault model round) and a small animation. |
| 6 | **A second food: fries** | After stage 2, a fryer: drop fries in, one click to take them out. Some cars want "burger + fries" and pay more. | It adds a new job to share in a team without changing the burger loop. | Big. A new station, food models, a minigame and economy changes. |
| 7 | **A shorter match** | Solo matches drop from about 30 to about 25 minutes, the earlier target. | Less time on the same loop. Already in the overhaul report as an open item. | Small. Economy numbers, checked with the simulator. |

## My recommendation
Start with **1 (rush hour and golden car)**, **4 (quick challenges)** and **7 (shorter match)**:
- All three are small.
- They need almost no new models.
- They change how every match feels.

Then add **2 (stages)** as the bigger step, since it gives the most "new things" over a match. Keep 5 and 6 for later updates.

## Owner: what to answer
- Which ideas to build (numbers), and in what order.
- For 1 and 4: should the rewards be team cash (everyone shares) or only the player who did it? I suggest team cash, because it keeps teams friendly.
