---
type: note
tags: [ui, animation, tween]
status: active
---

# UI Animation Standards

Owner's rule: animations must be **smooth, clean and feel crazy good**. Every button and animated element uses AnchorPoint 0.5, 0.5 so scale and rotation come from the center ([[UI Scaling and Anchor Rules]]).

## Default feel (starting values, tune by feel in Studio; not yet tested)
| Moment | Motion | Time | Easing |
|---|---|---|---|
| Hover (mouse) | grow to 1.08x | 0.12 s | Quad Out |
| Hover off | back to 1.0x | 0.15 s | Quad Out |
| Press | shrink to 0.92x | 0.06 s | Quad Out |
| Release / click | overshoot to 1.1x then settle to 1.0x | 0.18 s | Back Out |
| Window open | scale 0.7 to 1.0 plus fade in, slight overshoot | 0.28 s | Back Out |
| Window close | scale 1.0 to 0.8 plus fade out | 0.18 s | Quad In |
| Panel slide-in (HUD) | slide from off-screen edge | 0.35 s | Quint Out |
| Reward / claim | pop to 1.25x, settle, small rotation wiggle | 0.4 s | Elastic or Back Out |
| Progress bar fill | size tween | 0.3 s | Quad Out |
| Number change | quick count-up plus small scale bump | 0.25 s | Quad Out |

## Code
These defaults are implemented in `UIAnim` ([[UI Component Library]]); change them in its `Config` table.

## Rules
- Use TweenService with scale-based properties (Size as UDim2 scale values, UIScale, Rotation). Cancel the running tween before starting a new one so fast hovering never stacks.
- Use one UIScale per button for hover/press scaling so child layouts do not break.
- Touch has no hover: use press and release only. Do not leave a button stuck in the hover state after a tap.
- Add a click sound and a soft hover sound on important buttons. Keep volume low.
- Never block input during an animation. A window must be closable immediately.
- Keep durations short (under 0.4 s for UI) so the game feels fast.
- Same motion on every screen of a game so the UI feels like one product.

## Open items
- Confirm timings by feel on the first import and update this note with the owner's chosen values.

Related: [[UI Creation Workflow]], [[UI Code Patterns]], [[UI Style Index]]
