---
tags: [reference, game-notes]
---
# Grill Mechanic (Potato Kitchen)

Part of [[Potato Kitchen Game Notes]]. Follows [[Smash Mechanic]] (step 2) as step 3-4 of the 6-step chain.

## How it works
- Prompt at the grill: **E: Use grill**. A row of 5 indicator lights sits above it (green = done, orange/yellow = cooking, white/blank = empty slot).
- Hold a smashed raw patty (x1 tag), press E: the patty goes on the grill. Label: "Cooking... (Ready x1)".
- Cooking takes about 8 s real time. The patty turns into a **fully assembled burger** (bun, lettuce, patty, cheese). Label becomes "Ready x2" when two are done.
- Press E again to take the finished burgers. The held tag shows the burger count (x2). Objective changes to **"Give burgers!"** (car icon, step 5 of 6).
- With no car present the objective reads **"Wait for a car..."**.
- Holding a burger and pressing E at the grill does nothing; a red hint says **"Smash some patties first!"**. You cannot put a burger back.
- Burger appears in the first-person hand model with an orange count tag above it.

## Other things seen
- "Throw rotten food here!" bin and a "Throw away Trash" prompt.
- Conveyor pad ($95), SHOP board, "Burger Shooter" pads ($7,200 / $19,200).
- Night events: "The phone is ringing... answer it!", "Power restored!".
- Wall poster: BURGER PROCESSING = COLLECT, SMASH, GRILL, SELL, STAY SAFE.
- Day/night clock runs fast (a few game-minutes per real second at night).

## Not captured
- The motion of the burger forming: screenshots taken in a burst right after E returned black/dark frames (screen capture glitch), and later frames were already finished. Needs a screen recording to see it frame by frame.
- Delivering to a car (step 5) and the final step 6: no car arrived during testing.
- Breaker reset location (grey box with red light on the wall right of the grill).

## Design lessons
- Passive cooking time lets the player do other tasks (smash more, haul meat).
- The patty-to-burger transform hides assembly: fewer steps, big visual payoff.
- Indicator lights give at-a-glance status without UI text.
- Clear failure hint ("Smash some patties first!") teaches order of steps.
