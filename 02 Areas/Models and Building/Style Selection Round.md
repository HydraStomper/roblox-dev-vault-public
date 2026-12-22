---
type: note
tags: [models, styles, workflow, game-creation]
status: active
---

# Style Selection Round

**Rule (owner's standing instruction):** when creating a game, every model the game needs is first laid out in **all** the styles in the vault. The owner picks the style for each model. Nothing is built final until the pick is made.

## When it runs
- At the start of a game, after the model list is known (the art needs of the core loop).
- Again whenever a new model type is added later.

## Steps
1. **List the models** the game needs (props, tools, buildings, characters, icons, items). One line each, with what it does in the game.
2. **Read** [[Style Index]] (new packs are added by following [[Pack Analysis Checklist]]). The styles are everything in the index, not a shortlist. New packs the owner sends are added to the index first, so they join the round automatically.
3. **Build each model in every style** with [[Asset Creation Workflow]] and [[Modeling Rules and Techniques]]. Use the builder code in [[Blender Builder Library]]. Same silhouette and function in every style, only the style rules change.
4. **Run [[Model QA Checklist]]** on every variant. A variant with overlaps or off-center parts is not shown yet.
5. **Show one labeled overview per model**: all styles in a grid, style name under each, spaced so nothing overlaps, nothing cropped (see the smasher overview in [[Smasher Build Recipes]]).
6. **Ask the owner to pick** a style for each model. Group the questions so they answer all models at once. The owner may pick a different style per model, or mix two: one style's shapes with another style's colours (Make a Burger wall button, 2026-10-26: Stylized Painted Crystal shapes in the Cartoon Furniture palette). The builder takes a palette override (`pal`) for that, so the shapes keep their own style rules.
   - A picks page with one card per model (all styles, a pick button and a notes box) lets the owner answer everything in one sitting; read the picks and notes back before building.
7. **Record the choices** in the project note under "Style choices" (table: model, chosen style, reason or notes).
8. **Build the chosen versions to final quality** and export ([[Blender to Roblox Export]]). Keep the unchosen variants in the `.blend` file, do not delete them.

## Project note block
Copy into the project note:

| Model | Chosen style | Notes |
|---|---|---|
| | | |

## Do not
- Do not decide the style for the owner, even if one looks like the obvious fit.
- Do not show only some styles to save time.
- Do not start final builds before the choices are recorded.

Related: [[Game Design]], [[Models and Building]]
