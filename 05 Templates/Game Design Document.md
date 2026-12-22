---
type: template
tags: [template, gdd]
status: active
---

# Game Design Document (GDD) Template

**How to use:** copy this note, fill in what you know (short answers are fine), and give it to the AI with the prompt at the bottom. Leave a field blank or write "AI decides" and the AI will choose the simplest sensible option and list it under Assumptions. Everything marked **Vault default** is already handled by the Roblox Dev Vault, so you do not need to fill it in unless you want to change it.

---

## 0. Instructions to the AI (do not delete)
1. Read the whole GDD first. The owner's text is the source of truth; do not change requirements, only fill gaps.
2. Read the Roblox Dev Vault, starting with `00 Home`, then `Game Creation Process`, `Kids Audience Rules` and `Game Feel`. Follow the vault for everything this GDD does not specify.
3. Ask the owner only the questions that truly change the outcome, all together at the start. Otherwise decide, and record the decision under "Assumptions".
4. Follow the owner gates: Style Selection Round for every model, and Figma UI approval before importing UI into Studio.
5. Test everything you build. Report what was tested and what was not. Never claim untested results.

## 1. The game in one minute
| Field | Answer |
|---|---|
| Game name (working title) | |
| One-sentence pitch | *"Players ____ to ____ so they can ____."* |
| Genre / type | *simulator, tycoon, obby, wave defense, other* |
| Theme and setting | *candy world, space, farm, ...* |
| Who plays it | **Vault default: kids of all ages, extremely simple, clear and straight to the point** |
| Main platform | **Vault default: phone first, then tablet, PC, console** |
| Single player or together | *solo / co-op / both* |

## 2. Core loop (most important)
Describe exactly what the player does, in order.

**Loop in one line:** *Action -> Reward -> Spend -> Stronger -> Repeat*

| Step | What happens | What the player sees/hears |
|---|---|---|
| Action | | |
| Reward | | |
| Spend | | |
| Stronger | | |
| Repeat with | *bigger / faster / new area* | |

Loop at three time scales:
- **Every 30 seconds:**
- **Every 5 minutes:**
- **Every 30 minutes / over days:**

Why is this fun? *(the feeling you want, in one sentence)*

## 3. Goal and progression
- **Final goal / what "winning" looks like:**
- **Areas, stages or levels** *(in order, with what unlocks each)*:

| # | Name | Unlocked by | New thing it adds |
|---|---|---|---|
| 1 | | start | |
| 2 | | | |
| 3 | | | |

- **Pace:** **Vault default: fast early (first upgrade in ~10-30 s), gentle later.** Change here if needed:

## 4. Systems
List every system the game needs. Delete the ones you do not want.

### Currencies and resources
| Name | How you get it | What you spend it on |
|---|---|---|
| | | |

### Upgrades *(what can the player upgrade?)*
| Upgrade | Effect | Levels / max | Notes |
|---|---|---|---|
| | | | |

### Items, pets, tools, collectibles
*(What exists, how many, how rare, how obtained. Free paths only for anything important.)*

### Enemies, NPCs, hazards *(if any)*
*(Types, behavior, how the player deals with them. Cartoon-soft tone.)*

### Special systems *(tick what you want)*
- [ ] Rebirth / prestige — *what resets, what is kept, what bonus*:
- [ ] Quests / goals — *how many, what kinds*:
- [ ] Daily rewards and streaks (**Vault default: forgiving 7-day**)
- [ ] Collection / index (**Vault default: silhouettes + milestone rewards**)
- [ ] Leaderboards (**Vault default: light, weekly, own rank shown**)
- [ ] Co-op bonuses
- [ ] Events / seasons
- [ ] Other:

## 5. Economy numbers *(optional: leave blank and the AI will simulate)*
- Starting income per second/click:
- First upgrade should be affordable after: *(seconds)*
- Longest wait between upgrades (late game): *(minutes)*
- Rough total time to finish the game: *(hours)*
- Anything that must never be possible (exploits, infinite money):

## 6. World and models
List the main places and the important objects. This becomes the **Style Selection Round** list (you will pick an art style for each model).

| Model / object | Where | What it does | Interactable? (how) | Animated? | Notes |
|---|---|---|---|---|---|
| | | | | | |

- **World size and layout idea:** *(small hub + zones, one big map, ...)*
- **Landmarks the player should remember:**

## 7. Art direction
- **Art style:** *pick for each model in the Style Selection Round, or name styles you already like:* 
- **Colors and mood:** *bright and happy / cozy / spooky-soft / ...*
- **Reference images or links:** *(drop them here or attach)*
- **Characters / mascot:** *(describe or attach)*
- **Lighting and VFX:** **Vault default: follows the chosen art style**

## 8. UI and screens
- **Reference UI style:** *(vault style name, Figma link, or images)*
- **Figma file / frame link:** 
- **Screens needed** *(tick and add)*:
- [ ] HUD (currencies, goal, buttons) [ ] Shop [ ] Inventory / backpack [ ] Upgrades [ ] Quests
- [ ] Daily rewards [ ] Index / collection [ ] Settings [ ] Rebirth [ ] Result / reward popup
- [ ] Leaderboard [ ] Tutorial hints [ ] Other:
- **Icons:** **Vault default: only from the Vectors folder; new ones only if missing or requested**
- **Rules (Vault default):** 1920x1080 canvas, Scale everything, buttons AnchorPoint 0.5, 0.5; AI shows all frames in Figma and waits for your changes before importing.

## 9. Feel and polish *(Vault default: smooth and satisfying for everything)*
Moments that must feel amazing in THIS game *(biggest collect, level up, rebirth, opening a chest, ...)*:
-
Anything that must feel interactable *(doors, machines, buttons in the world)*:
-

## 10. Audio
- **Music mood:** *(cheerful, calm, adventurous, ...)*
- **Special sounds wanted:**
- **Vault default:** the AI picks sound IDs from the Creator Store, you audition them.

## 11. Controls
- **Phone:** *(tap to ..., joystick, auto-collect?)*
- **PC / console differences:**
- **Camera:** *(default / fixed angle / top-down)*

## 12. First minute (tutorial)
What should a brand-new player do in their first minute, in order? *(No reading; the AI will point at things.)*
1.
2.
3.
**First reward should be:**

## 13. Monetization **(Vault default: fair, never pay-to-win, no paid random items, no pressure on kids)**
Ideas you want *(passes, boosts, VIP, private servers, gifting, subscriptions)*:
-
Things that must stay free:
-

## 14. Scope
- **Must have (version 1):**
-
- **Nice to have (later updates):**
-
- **Will NOT have:**
-
- **Hard limits:** *(deadline, number of areas, etc.)*

## 15. Success and priorities
- **The game is done when:**
- **Top 3 priorities (in order):** 1.  2.  3.
- **Biggest risk / what could make it boring:**

## 16. Assumptions the AI made *(AI fills this in)*
| Gap in the GDD | Decision the AI made | Reason |
|---|---|---|
| | | |

## 17. Open questions *(AI lists only the ones that truly matter, asked together)*
-

---

## Prompt to give the AI with this GDD
> Read the attached GDD fully. Use the Roblox Dev Vault (start at `00 Home`, then `Game Creation Process`) for everything the GDD does not specify. Ask me any important questions together first, then build the game step by step following the vault: economy simulation, grey-box prototype, Style Selection Round, Figma UI for my approval, vertical slice, full content, polish, tests. Keep the game extremely simple and clear for kids of all ages, and make everything smooth and satisfying. Test your work and tell me honestly what you could not test.

Related: [[Game Creation Process]], [[Project Template]], [[Kids Audience Rules]], [[Game Feel]], [[Style Selection Round]], [[UI Creation Workflow]], [[Economy and Balancing]]
