---
type: area
tags: [area, ui]
status: draft
---

# UI

## Owner's UI pipeline (required)
- **UI is designed in Figma, not in Studio.** Decode the reference style, create every frame in that exact style, and follow [[UI Creation Workflow]].
- **Always ask the owner if they want changes before importing.** Import only after approval.
- **Canvas is 1920 x 1080.** In Studio use **Scale values for everything** (size, position, padding, corner radius, stroke, text). See [[UI Scaling and Anchor Rules]].
- **Buttons and animated elements use AnchorPoint 0.5, 0.5.**
- **Icons come from the Vectors set.** Never invent icons unless one is missing or the owner asks; then match the set ([[UI Icons]]).
- **Reference styles** live in [[UI Style Index]].
- **Figma problems: use draft mode, never ask.** (Owner, 2026-11-05 and again 2026-11-09.) If Figma refuses a call or the monthly connector limit is hit, make a new Figma **draft** (a file in Drafts, no project) and carry on there. If the connector refuses even that, build the frames with the local plugin ([[Figma to Studio Import]]) in the same draft. Do not stop to ask the owner which route to use.

## Standards
- **Mobile first, scale everywhere.** Design for a phone-sized viewport and verify on tablet, PC and console.
- **Use Scale over Offset** for sizes and positions. Use `UIAspectRatioConstraint`, `UISizeConstraint` and `UIScale` to keep things proportional and bounded.
- **Layout objects** (`UIListLayout`, `UIGridLayout`, `UIPadding`, `UICorner`, `UIStroke`) instead of manual positioning.
- **Respect safe areas.** Keep important UI away from screen edges and the top bar; check `ScreenGui.ScreenInsets`.
- **Consistent style.** One font set, one color palette, one corner radius, one button style. Document it in [[UI Style Guide]].
- **Feedback on every action.** Hover/press states, sounds, tweens. Nothing should feel dead.
- **Touch targets** at least ~44px equivalent and not crowded.
- **Input-agnostic.** Support touch, mouse/keyboard and gamepad. Use `ContextActionService` or `UserInputService` for bindings, not hardcoded keys only.
- **Set `ResetOnSpawn = false`** on persistent ScreenGuis, and set `ZIndexBehavior = Sibling`.
- **Performance.** Avoid huge numbers of UI elements updating each frame. Pool list items. Hide with `Enabled`/`Visible` rather than destroying and recreating.

## Notes in this area
- [[UI Style Guide]]
- [[UI Code Patterns]]
- [[UI Creation Workflow]]
- [[UI Scaling and Anchor Rules]]
- [[UI Icons]]
- [[UI Style Index]] (reference styles, template: [[UI Style Template]])

Back to [[00 Home]]
