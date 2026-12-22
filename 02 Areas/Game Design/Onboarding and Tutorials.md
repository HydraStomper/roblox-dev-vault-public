---
type: note
tags: [design, onboarding]
status: active
---

# Onboarding and Tutorials

The first minute decides whether a kid stays. The player must understand what to do and get rewarded without reading.

## The first 60 seconds
| Time | What happens |
|---|---|
| 0 to 10 s | Spawn facing the first objective. A glowing target and an arrow/beam point to it. First action available immediately. |
| 10 to 30 s | First reward lands with the full juice treatment (pop, sound, number fly to HUD) ([[Game Feel]]). |
| 30 to 60 s | First spend or upgrade. The player sees a visible change. A new goal appears. |
| After 60 s | One new mechanic at a time, each introduced the moment it becomes useful. |

## Rules
- **Do, don't read.** One short instruction at a time (3 to 6 words + icon). The next instruction appears only after the previous is done.
- **Point at everything:** arrows, beams, pulsing highlights, a hand icon on the button to press.
- **Lock the rest.** Hide advanced UI until needed (progressive disclosure). The HUD starts with only the currency and the goal.
- **Can't fail, can't get stuck.** Tutorial steps repeat the hint if the player idles (after ~5 s show the arrow again).
- **Skippable for returning players;** never replay after completion. Save tutorial progress ([[Data and Saving]]).
- **Reward the tutorial** so finishing it feels great (small bonus, pet, boost).
- **Teach on phone first.** Touch controls, large buttons.
- **A quest tracker** is the permanent tutorial: always shows the single next goal ([[Retention Systems]]).

## Implementation pattern
A tutorial is a list of steps, each with a `condition` (a Signal fires when the player did the thing), a `hint` (arrow target + short text), and a `reward`. A `TutorialController` shows the current hint and advances on the Signal ([[Events and Cleanup]]).

Run in Make a Burger (2026-10-25): the step number is the furthest milestone already reached (so a step done early, or by a friend in co-op, just moves it on), and the hint text and target come from the game's one-goal tracker instead of a separate list, so the tutorial can never contradict the game. The HUD hides everything but currency and held items until the end, then the rest pops in. Tested by driving the steps from the server; not yet watched on screen.

## Testing
Test with a brand-new account on a phone, with no help. If they pause for more than 5 seconds anywhere in the first minute, that step needs clearer pointing. Run the 6 year old test ([[Kids Audience Rules]]).

Related: [[Game Design]], [[Core Loop and Progression]], [[02 Areas/UI/UI]]
