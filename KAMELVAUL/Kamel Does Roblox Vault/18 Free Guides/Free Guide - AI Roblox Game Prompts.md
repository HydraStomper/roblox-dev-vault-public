---
tags: [roblox, free-guide, prompts]
---
# Free Guide - AI Roblox Game Prompts

The exact phase-by-phase prompts I use to build Roblox games with AI. No coding needed.

By Adam | @adamdoesroblox

## How this works

The biggest mistake people make is asking AI to build a whole game in one prompt. It gets lost, breaks things, and you end up with a mess you can't fix. Instead, you build in phases: one piece at a time, testing each piece before moving on.

### What you need

- Roblox Studio (free).
- An AI coding tool connected to Roblox Studio. I use Claude Code, which needs a paid Claude plan. Setup steps: [[Free Guide - Connect AI to Roblox Studio]].
- An idea. Phase 0 helps you find one.

### The rules

1. Paste one prompt at a time. Wait for the AI to finish.
2. Test it before moving on. If something is broken, fix it now, not later.
3. Fill in anything in [brackets] with your own game's details.
4. If something breaks, use the Fix-It prompt at the end of this guide.

> [!tip] Tip
> Under 18? Get a parent's OK before signing up for any paid AI tool.

## Phase 0: Find the idea

Don't guess what players want. Look at what's already blowing up on sites like RoTrends and Roblox's Creator Exchange, then copy the loop and change the theme.

**Copy this prompt**

```text
I make Roblox games. Here's a game that's trending right now:
[Game name + one sentence on what players do]

Give me 5 ideas that keep the same core loop but change the theme.
For each one: the name, a one-line pitch, and why a kid scrolling the
Roblox front page would click it. Keep them simple enough to build in
a few days.
```

> [!tip] Tip
> Pick the idea a 10-year-old would understand from the name alone.

## Phase 1: Build the core loop

The core loop is the one thing players do over and over. Build only that first. No menus, no shop, no saving.

**Copy this prompt**

```text
We're building a Roblox game called [Game name].
The core loop is: [what the player does, step by step].

Build ONLY the core loop right now:
- No UI, no shop, no saving, no monetization yet
- Use server-side scripts for anything that affects rewards or stats
- Add print() debug logging to every script so I can see what's
  happening in the Output window

When you're done, tell me exactly how to test it.
```

> [!tip] Tip
> Add the debug logging line to every prompt. When something breaks, the Output window tells you where.

## Phase 2: Add the UI

Now give players buttons, counters, and feedback so they know what's happening.

**Copy this prompt**

```text
The core loop works. Now add the UI:
- A counter showing [cash / score / level]
- A [button name] button that [what it does]
- A popup or effect when the player [wins / levels up / gets a reward]

Keep it clean and readable on mobile, since most Roblox players
are on phones. Don't change any of the core loop scripts.
```

> [!tip] Tip
> Most of your players are on phones. Always check the UI in Studio's mobile device preview.

## Phase 3: Save progress

If players lose their stuff when they leave, they won't come back.

**Copy this prompt**

```text
Add data saving with DataStoreService:
- Save [list everything: cash, level, items, etc.]
- Load it when the player joins, save it when they leave
- Also save every few minutes in case the server crashes
- Wrap DataStore calls in pcall and log any errors

Don't change how the game plays, only add saving.
```

> [!tip] Tip
> To test saving in Studio, turn on "Enable Studio Access to API Services" in Game Settings.

## Phase 4: Add monetization

Give players ways to spend Robux that feel fair: skipping, boosting, or showing off.

**Copy this prompt**

```text
Add monetization:
- A developer product that [skips / gives a boost / gives currency]
- A 2x [cash / speed / luck] gamepass
- A VIP gamepass that gives [perks]

Use placeholder IDs and tell me exactly which products and passes
to create in the Creator Dashboard. Handle purchases on the server
with ProcessReceipt and log every purchase.
```

> [!tip] Tip
> You create the actual products in the Creator Dashboard, then paste their IDs back into the game.

## Phase 5: Polish it

This is what makes a game feel finished: sounds, effects, and a reason to come back.

**Copy this prompt**

```text
Polish the game:
- Add sounds for [clicks, rewards, wins]
- Add simple effects when the player [gets a reward / levels up]
- Add a leaderboard for [top stat]
- Add a daily reward so players come back tomorrow

Don't break anything that already works. Test after each change.
```

> [!tip] Tip
> A daily reward is one of the easiest ways to get players to come back.

## Phase 6: Playtest and fix

Let the AI test the game for you instead of clicking around for hours.

**Copy this prompt**

```text
Playtest the whole game in Studio:
- Start Play mode and run through the full loop
- Read the Output window for errors and warnings
- Fix every error you find, then test again
- Give me a list of what you tested and what you fixed
```

> [!tip] Tip
> Do one last test yourself on a real phone before you publish.

## Bonus: The Fix-It prompt

When something breaks, don't start over. Give the AI the exact error and let it find the problem.

**Copy this prompt**

```text
Something is broken.
What I expected: [what should happen]
What actually happened: [what happened instead]
Error from the Output window: [paste the red text]

Find the cause, fix only that, and tell me how to check it's fixed.
Don't rewrite anything that already works.
```

## Bonus: The thumbnail prompt

Your thumbnail decides whether anyone clicks. Take a top game's thumbnail as a reference, paste it into ChatGPT, and tell it exactly what to change. Never keep another game's characters, logos, or brand. Rebuild it with your own game.

**Copy this prompt (ChatGPT)**

```text
Edit this image into a thumbnail for my Roblox game [Game name].

CHANGE:
1. Replace the main object with [your game's main object]
2. Change the text to "[your title]"
3. Use a classic Roblox avatar, not a real person
4. Make the colors match [your game's colors]

DO NOT CHANGE:
- The layout and camera angle
- The bright, high-contrast style

Output a 16:9 thumbnail.
```

## What's next: go build your first game

Start with Phase 0 today. Most of my games started as a trending idea with one thing changed.

Stuck or want feedback? Join the Adam Does Roblox Discord and post in the help and feedback channels.

Want more? Follow @adamdoesroblox on TikTok, YouTube, and Instagram for new prompts and builds.

*Not affiliated with or endorsed by Roblox Corporation.*

## Related

- [[Free Guide - Connect AI to Roblox Studio]]
- [[Free Guide - Trending Roblox Game Ideas]]
- [[Free Guide - Monetize Your Roblox Game]]
- [[Build in Phases]]
- [[DataStoreService]]
