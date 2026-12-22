---
type: note
tags: [area, quality, models, ui, workflow]
status: active
---

# Visual Quality Bar

The rule for every 3D model, UI screen, icon and scene: **the owner must be impressed, not just "it works".** The owner knows good and bad on sight but may not know the target look in advance, so the AI discovers the look with the owner and then checks its own work against it before showing anything.

Never show a first attempt. Never say "done" without having looked at the result.

## 1. Find the look (when the owner has no picture in mind)
1. Show 3 clearly different directions, as images, not words. Pull from [[Style Index]], [[UI Style Index]] and the reference frames in [[External Repos (Roman and Brain Starter)]] (`vault-refs-01/INDEX.md`). This is the existing [[Style Selection Round]] and the review gate in [[UI Creation Workflow]].
2. The owner reacts: pick one, mix two, or "this part good, that part bad". Any reaction is enough.
3. Write the reaction into [[Taste Log]] the same minute (what was liked, what was disliked, why if said).
4. Turn the pick into a **style spec** in the project note: palette (hex), shape language (round or sharp, chunky or thin), outline and shadow rule, font, corner radius, how much detail. Reuse it for everything in that game. For UI the spec lives in code in the game's `UITheme` module (one palette, radius, stroke, font).

## 2. Build in stages, look at every stage
Models: blockout, then silhouette, then detail, then colour. Do not add detail until the silhouette reads at phone size. UI: mock first (Figma or an HTML mock), measure it to exact `UDim2` numbers, then build to those numbers.

After **every** stage:
- Render or screenshot it. Models: front, side, three-quarter and a small lineup next to the other game assets. UI: Studio screenshot at phone size.
- Put it next to the style spec, the [[Taste Log]] and 3 to 6 matching reference frames.
- Write the concrete differences (sizes, spacing, colour, overlap, silhouette, proportions), fix them, render again.
- **Minimum two fix rounds** before the owner sees anything. Stop only when the self-score below passes.

## 3. Self-score before showing (be harsh)
Score 1 to 5 each. Anything under 4 means another round.
- **Silhouette:** recognisable as a black shape at phone size.
- **Consistency:** matches the style spec and every other asset in the game (one palette, one outline, one corner radius, one font).
- **Clarity:** a small child understands what it is and what to press in one second.
- **Polish:** no floating or intersecting parts, no stretched or blurry textures, no overlapping UI, text at least 12 px on a phone, nothing cropped.
- **Wow:** would the owner say "ooh"? If it is merely correct, add one deliberate touch (a highlight, a squash animation, a glow, a sound) per [[Game Feel]].
Also run [[Model QA Checklist]] (models) or [[UI Layout Rules]] and [[UI Scaling and Anchor Rules]] (UI).

## 4. Habits that avoid ugly results
- Start from good pieces when they exist (the asset pack, CC0 kits) and recolour or kitbash, rather than inventing every shape.
- Flat palette, a few colours, one accent. Many random colours looks cheap.
- Fewer, bolder shapes beat lots of small detail on a phone.
- One idea per screen. Strong hierarchy: one big action button, the rest quieter.
- Ugly or unsure? Show the owner options, do not guess.

## 5. Report format
When showing work, give: the image, the 3 to 6 reference frames used, what was fixed in each round, and the self-score. Then ask a short question: keep, change, or try another direction. Save the answer in [[Taste Log]].

References are for looking only. Never copy, trace or ship third-party art; take principles (spacing, contrast, hierarchy), not pixels.
