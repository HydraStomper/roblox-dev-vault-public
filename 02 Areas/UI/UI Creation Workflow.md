---
type: note
tags: [ui, workflow, figma, roblox]
status: active
---

# UI Creation Workflow

How the AI makes the UI for a game. The UI is **not** designed by hand in Roblox Studio. It is designed in **Figma** (the AI is connected to Figma), approved by the owner, and only then imported into Studio.

## The flow
1. **Get the reference style.** The owner provides a reference design style in Figma. Decode it into tokens (colors, fonts, corner radius, strokes, gradients, shadows, spacing, button states, icon style). Save the result as a UI style note ([[UI Style Index]], template `05 Templates/UI Style`).
2. **List the screens** the game needs (HUD, shop, menus, popups, settings...). Check the game's needs against [[Game Design]].
3. **Create every frame in Figma** in exactly the reference style. Frame size is **1920 x 1080**. Layer names become the Studio instance names, so name layers clearly and consistently. Use layout containers (auto layout) where Studio will use list or grid layouts.
4. **Icons** come only from the Vectors set ([[UI Icons]]). Make a new icon only if it is not there or the owner asks, and match the existing icons.
5. **Review gate. ALWAYS stop here.** Show the owner every frame (Figma link plus screenshots) and **ask if they want any changes**. Apply changes, show again, repeat. **Nothing is imported into Studio until the owner approves.**
6. **Import into Studio** after approval, following [[UI Scaling and Anchor Rules]]. Everything uses Scale values on a 1920 x 1080 reference. Buttons and animated elements use AnchorPoint 0.5, 0.5.
7. **Verify in Studio.** Check the result at several screen sizes (see the scaling note) and compare each screen with its Figma frame. Fix differences, then tell the owner what was imported and where.
8. **Record** the screens, the style and any new icons in the project note.

## Figma tool order (the connected server)
- After the file key is known, `create_session` first, then the other file tools (`search_design_system`, `get_libraries`, `get_metadata`, `get_screenshot`, `get_design_context`, `use_figma`).
- Load the Figma skills that go with each action before calling it: `figma-use` before `use_figma`, `figma-generate-design` when translating a layout into Figma, `figma-design-to-code` before `get_design_context`.
- Read the reference frame with `get_design_context` and `get_variable_defs` (tokens), and take screenshots with `get_screenshot`.
- Build the new frames with `use_figma`, reusing the style's components and variables instead of recreating them.

## Rules
- The reference frames are the source of truth. Do not drift from them. Do not "improve" the style.
- Same style, every screen: same fonts, colors, corner radius, stroke weight, spacing and button states.
- Ask before importing, every time. Permission for one screen is not permission for the set.
- Keep the Figma file as the master. If the owner asks for a change after import, change Figma first, then update Studio.
- UI logic and animation are separate from the visual import. Follow [[UI Code Patterns]] and keep the server as the authority ([[Networking and Security]]).

## How the owner works with it
- The Figma connection is already set up. The owner builds **1 frame** of the UI in Figma. The AI copies that exact style and recreates it for all the other frames.
- The owner also sends **reference images** at any time (general references, not only the frame). The AI uses them as extra style and layout references and stores them in the UI Styles library ([[UI Style Index]]).
- Animations: smooth, clean, "feels crazy good". Defaults are in [[UI Animation Standards]].

## Open items (to settle with the owner)
- Exact animation timings (the defaults are starting values to tune by feel).
- The icon upload route ([[UI Icon Upload]]) is documented from the tool descriptions; confirm it on the first real upload.
- Touch input and mouse-wheel scrolling of [[UI Component Library]] are checked on the first real import (hover, press, scaling, grids and five screen shapes are already tested).

Related: [[Figma to Studio Import]], [[UI Component Library]], [[UI Layout Rules]], [[UI Icon Upload]], [[UI Animation Standards]], [[02 Areas/UI/UI]], [[UI Style Guide]], [[UI Scaling and Anchor Rules]], [[UI Icons]]

See also: [[Visual Quality Bar]] (compare every screen to references, fix at least twice, self-score) and [[Taste Log]].
