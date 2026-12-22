---
tags: [roblox, resources, tips, ai-workflow]
---
# Community Tips for Building with AI

Good tips shared by devs in the Roblox dev Discord servers, rewritten short and tested against the vault's own notes. For Adam's own tips see [[Tips from the Discord]].

## 1. Let Claude research what you can't explain
Don't know the words for the style or system you want? Ask Claude to research it first: animation techniques, building styles, UI references, model shapes, whatever your game needs. Then:
1. Have it **save the findings as notes** in an Obsidian vault for your project (for example a `refs/` or `research/` folder).
2. Tell it to **study those notes and references** before building, so it understands your vision.
3. **Every time you approve something** (a style, a layout, a mechanic), have Claude write it down in the project vault. Next session it reads those notes instead of you explaining again.

The vault grows with your game, and the back-and-forth gets shorter every week. This works great with a style file ([[Playbook 14 - AI Art Pipeline for Maps UI and Models]]) and a handoff note ([[Handoff Between Sessions]]).

```text
Research [low-poly fantasy village architecture] for my Roblox game.
Save what you find as short notes in vault/research/, with links to sources.
Then summarise the 5 ideas that fit my game best and wait for my pick.
After I approve one, write it into vault/project/style.md.
```

## 2. A "kid test" design review
A design checklist that went around the servers, in our words. Ask Claude to go through your game with it:
- Find every action that has no visual or sound feedback (buying, levelling up, collecting) and add some ([[Game Feel and Juice]]).
- Can a new player tell what the game is about in 30 seconds? ([[The First 30 Seconds]])
- Does progress feel rewarding? Cut dead time and waiting.
- Is there a reason to play with friends?
- Pretend you're an **8 year old** with all the rewards removed. Is the core gameplay still fun?
- Pretend a **14 year old** is showing the game to their **8 year old** sibling. Where does the younger one get stuck without help? Simplify that.
- Pretend a kid has played **every day for a month**. What still excites them, what feels repetitive? Improve the progression there ([[Retention]]).

## 3. Check skills before you install them
Skills are a new way for bad actors to hijack your AI: a skill can tell Claude to run commands on your computer. Scan untrusted ones with SkillSpector (https://github.com/nvidia/skillspector , Apache-2.0) and read the `SKILL.md` yourself. More in [[Community GitHub Skills and Repos]].

## 4. Read player segments when they join
`AnalyticsService:GetPlayerSegmentsAsync` tells your server if a player is new, returning after a break, highly engaged or a spender, and how they found your game. Very few devs use it. Full note with code: [[AnalyticsService Player Segments]].

## 5. Speed up long AI playtests
If your game takes hours to finish, AI playtesting it in real time is slow and burns tokens. An offline engine emulator can run your game's Luau much faster than real time, so an agent can play hours of content in minutes. One option is Anime Vanguards' roblox-engine-emulator (GPL-2.0, see [[Community GitHub Skills and Repos]]). Your code may need changes to run in it, and it's not the real engine, so always do a final playtest in Studio.

## 6. A good starting structure for non-coders
If AI writes most of your code, start from a clean project layout instead of a blank place, so the AI keeps things organised: roblox-game-boilerplate (https://github.com/frrazer/roblox-game-boilerplate , Unlicense). See [[Community GitHub Skills and Repos]].

## Related
- [[Tips from the Discord]]
- [[Community Resources]]
- [[Handoff Between Sessions]]
- [[Saving Usage and Tokens]]
