---
type: note
tags: [design, process, management]
status: active
---

# Game Creation Process

How the AI takes the owner's prompt and ships a successful game. The owner supplies the core loop and concept; the AI supplies the structure, order, quality and polish.

## 0. Read the prompt (or the GDD) into a Game Brief
The owner may give a filled [[Game Design Document]] (GDD template in `05 Templates`). It already holds the Game Brief; check it for gaps instead of re-asking. Otherwise fill the Game Brief (copy the section into the project note, [[Project Template]]). Take what the owner wrote as the source of truth. Make reasonable decisions for gaps and list them as assumptions. Ask the owner only about what truly changes the outcome, all questions together at the start.

| Field | What to capture |
|---|---|
| Concept | One sentence: what the game is |
| Core loop | Exactly as the owner described (action -> reward -> spend -> stronger -> repeat) |
| Win/goal | What the player is working toward long term |
| Target | Kids of all ages ([[Kids Audience Rules]]) |
| Theme and art | Style per model is the owner's pick ([[Style Selection Round]]) |
| UI style | Owner's Figma reference ([[UI Creation Workflow]]) |
| Monetization | Fair, never pay-to-win ([[Monetization]]) |
| Systems list | Currencies, upgrades, areas, items, quests, collections |
| Assumptions | Everything the AI decided because the prompt was silent |

## 1. Define the systems (on paper)
List every currency, resource, upgrade line, unlock, area and screen. For each: what the player does, what they get, what feedback they see/hear ([[Game Feel]]). Draw the loop as a diagram and check it against [[Core Loop and Progression]].

## 2. Economy first
Set the numbers before building content ([[Economy and Balancing]]). Run the simulator. The first upgrade should be reachable in about 10 to 30 seconds.

## 3. Grey-box prototype
Build the loop with plain parts and placeholder UI. It must already be understandable and satisfying. If the grey box is not fun, polish will not save it. Test the loop for 5 minutes yourself.

## 4. Style selection and UI design
Lay out every model in all vault styles for the owner to pick ([[Style Selection Round]]). Build UI frames in Figma and get the owner's changes before importing ([[UI Creation Workflow]]).

## 5. Vertical slice
One fully polished area: final models, UI, sounds, effects, tutorial, save/load. Show the owner. Fix direction now, not later.

## 6. Content and systems
Add remaining areas, upgrades, quests, collection, daily rewards ([[Retention Systems]]). Build code with the vault modules ([[Scripting]], [[Data and Saving]], [[Networking and Security]]).

## 7. Polish pass
[[Game Feel]] audit (tap everything), [[Audio]], [[VFX and Lighting]], [[Performance]] on a phone, the [[Game Quality Checklist]].

## 8. Test with fresh eyes
New player, new account, phone. Follow [[Onboarding and Tutorials]]. Run the 6 year old test on every screen.

## 9. Launch and iterate
[[Publishing and Analytics]]: icon, thumbnails, description, analytics events. After launch, read the metrics and fix the biggest drop-off first.

## Managing the work
- Keep a task list: one task per system or screen, ordered by dependency (data and remotes first, then loop, then content, then polish).
- Build in vertical slices so something playable exists at every stage.
- Test after every system, not at the end. A feature is done when it works, feels good, saves, and survives a rejoin.
- Never claim something works without testing it. Record what was tested and what was not.
- Keep scope small: do the loop extremely well before adding features. Cut features, not quality.
- Use the owner's feedback gates: style selection, Figma UI approval, vertical slice review.

## What makes a game successful (checklist of points)
1. Clear, instantly understandable core loop.
2. Fast first reward and a constant visible next goal.
3. Satisfying feel on every action ([[Game Feel]]).
4. Tuned progression: fast early, gentle later ([[Economy and Balancing]]).
5. Reasons to return: daily rewards, quests, collections ([[Retention Systems]]).
6. Playing together: co-op and light competition.
7. Clean, readable, consistent UI and art.
8. Works on phones, runs smoothly ([[Performance]]).
9. Never loses progress ([[Data and Saving]]).
10. Fair monetization that kids and parents trust.
11. A strong first impression: icon, thumbnail, first 60 seconds ([[Publishing and Analytics]]).
12. Updates: a plan for fresh content after launch.

Related: [[Game Design]], [[Level and Scene Assembly]], [[Asset Creation Workflow]]
