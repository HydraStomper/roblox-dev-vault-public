---
type: note
tags: [ui, scale, anchor, studio]
status: active
---

# UI Scaling and Anchor Rules

How UI is converted from Figma into Studio. Owner's rules: design on a **1920 x 1080 canvas**; in Studio use **Scale values for everything** (including strokes); buttons and animated elements use **AnchorPoint 0.5, 0.5**.

## 1. Canvas
- Every Figma frame is 1920 x 1080. All numbers come from that frame.
- In Studio nothing depends on pixels, so the UI looks the same on every device.

## 2. Converting Figma to scale
For an element with Figma box `x, y, w, h` (top-left origin, in pixels):

| Studio property | Value |
|---|---|
| `Size` | `UDim2.fromScale(w / 1920, h / 1080)` (nested elements: divide by the parent's size instead) |
| `Position` with AnchorPoint 0.5, 0.5 | `UDim2.fromScale((x + w/2) / 1920, (y + h/2) / 1080)` |
| `Position` with AnchorPoint 0, 0 | `UDim2.fromScale(x / 1920, y / 1080)` |

Rules:
- **Nested elements** use their parent's size as the reference: child `Size = (w / parentW, h / parentH)`, `Position` likewise. Parent first, then children.
- **Put everything inside a 16:9 `Canvas` frame** (`UIAspectRatioConstraint` 1920/1080, `FitWithinMaxSize`, AnchorPoint 0.5, 0.5, centered, size 1,1) so the layout never stretches on screens that are not 16:9. Full-bleed backgrounds sit outside the Canvas. Tested: on a 1393 x 681 viewport the Canvas became 1210.7 x 681 and a window built from 800 x 580 px measured exactly 504.4 x 365.7 as expected. `UIBuild.Root` makes this ([[UI Component Library]]).
- Add a `UIAspectRatioConstraint` to anything that must stay square or round (icons, circular buttons), so non-16:9 screens do not stretch it. Set `AspectRatio = w / h`.
- Do not use `Offset` values for size or position. Do not use `AutomaticSize` unless the element is a layout row that must grow.
- `UIPadding` and `UIListLayout.Padding`: use the Scale part of the `UDim`.
- `UICorner.CornerRadius`: use the Scale part, not Offset. **Tested in Studio (2026-10-23):** the scale is a fraction of the element's **smaller side**. `Scale = radiusPx / min(w, h)` of that element (a pill is 0.5).
- `UIStroke`: set `StrokeSizingMode = ScaledSize` and `Thickness` as a fraction. **Tested in Studio:** thickness is about `Thickness x min(width, height)` of the stroked element (measured within 1 px on three differently shaped frames, thickness 0.05 gave 16, 6 and about 9 px on elements with smaller sides of 340, 136 and 209 px). So `Thickness = strokePx / min(w, h)` of that same element, **not** `/1080`. Text strokes (`ApplyStrokeMode = Contextual`) use the label's box the same way.
- Text: use `TextScaled = true`, and size the label's box in scale so the text is the Figma size. `UITextSizeConstraint` may cap the maximum as a safety, but sizes come from the box. Wrap with `TextWrapped` where Figma wraps.
- **`UIGradient` tints text too.** A gradient on a button's background colors its text. Put the gradient on a child `Fill` Frame and the text in a child `Label` above it (tested, `UIBuild` does this).
- Gradients (`UIGradient`) and shadows have no pixel sizes. Shadows made from images scale with the image.
- `UIScale` is allowed as an animation multiplier (hover grow), not for layout.

## 3. Anchor points
- **Buttons: AnchorPoint = (0.5, 0.5).** Position is the center of the button. This makes grow, squash and bounce animations look right, because they scale from the center.
- **Any animated element** (popups, cards that pop in, icons that pulse, progress bars) also uses (0.5, 0.5).
- Everything else: anchor by layout. A full-screen background or panel pinned to a corner or edge uses the matching anchor (for example a top-left HUD item at (0, 0)); a panel centered on screen uses (0.5, 0.5). Items inside `UIListLayout` or `UIGridLayout` keep the layout's anchor.
- If one element in a group animates, give the group's animated members (0.5, 0.5) and compute their positions from their centers.
- Exceptions are allowed when the animation needs another pivot (for example a drawer that slides from an edge). Say so in the review step.

## 4. Screens and layers
- Use one `ScreenGui` per screen or per group of screens. Set `ResetOnSpawn = false` and `ZIndexBehavior = Sibling` ([[02 Areas/UI/UI]]).
- Studio instance names equal Figma layer names. Keep names stable (code finds them by name).
- Respect safe areas: keep important UI inside the safe zone, and check `ScreenGui.ScreenInsets` ([[02 Areas/UI/UI]]).
- Use `UIListLayout` and `UIGridLayout` where Figma uses auto layout.

## 5. Verify at several sizes
After importing, view each screen at, at least:
- 1920 x 1080 (the reference, should match Figma exactly)
- a smaller 16:9 (for example 1366 x 768)
- a wide or ultrawide size
- a phone landscape size (for example 844 x 390) and a tablet size

Check that nothing overlaps, nothing is cut off, strokes keep their relative weight, text stays readable, and touch targets are not too small ([[02 Areas/UI/UI]]).

## 6. Helper
The tested converter is part of `UIBuild` (see [[UI Component Library]] and [[Figma to Studio Import]]). The formulas are:

```lua
-- element box (px, in its parent's box) -> Studio values
Size      = UDim2.fromScale(w / parentW, h / parentH)
Position  = centered and UDim2.fromScale((x + w/2) / parentW, (y + h/2) / parentH) or UDim2.fromScale(x / parentW, y / parentH)
Stroke    = strokePx / math.min(w, h)      -- UIStroke.Thickness, ScaledSize
Corner    = radiusPx / math.min(w, h)      -- UICorner.CornerRadius.Scale
```

## 7. Full-screen canvas, constraints on the items (owner rule, 2026-11-21)
The owner: no UIAspectRatioConstraint on a frame or image that fills the whole screen; give it to the items under the canvas instead, mainly on HUDs, so placement is accurate on every screen shape. A 16:9 constraint on the canvas boxes a phone HUD into the middle and leaves the edges empty.
- **Canvas:** Size {1,0},{1,0}, no aspect constraint. HUD screens use `ScreenInsets = DeviceSafeInsets` (notches); screens with full-screen scrims keep None.
- **Items:** every direct child (full-screen scrims and backgrounds excepted) gets a `UIAspectRatioConstraint` with its design shape (FitWithinMaxSize). Its size is then design size x k, k = min(width / 1920, height / 1080).
- **Groups, pinned:** items that belong together (an item and its shadows, a row of slots, a button pad) form a group. The group is pinned by one point (corner, edge middle or centre, by which third of the screen it is in) to the same place as in the design, and its items keep their exact spacing around it, scaled by k. Without this, positions scale with the width while sizes scale with k, so rows spread apart on wide phones.
- **Done at runtime:** Roblox clamps AnchorPoint to 0..1, so a group cannot share one anchor point. A small layout module sets each item to `UDim2.new(pin.X / 1920, offsetX * k, pin.Y / 1080, offsetY * k)` and re-runs when the screen size changes. Items stay direct children of the canvas, so scripts that find them by name or slide them keep working.
- **Roblox top bar:** top-pinned HUD groups that touch Roblox's top-bar buttons (from `GuiService.TopbarInset`, which is in screen pixels, while AbsolutePosition starts under the bar, so add `GuiService:GetGuiInset()`) move down below the bar, and a group they then touch moves down too. Notifications avoid the HUD's top items the same way.
- **Phone touch controls:** Roblox's own jump button can land on a custom action pad. Hide it (it is rebuilt, so watch for it) and wire the design's jump button.
- **Finger size:** small buttons get an invisible pad on touch screens, at least 54 px across, that presses the button too.
- **Check:** lay each HUD out in a probe Frame at 1920x1080, 1366x768, 2560x1080, 844x390, 667x375, 2400x1080 and 1024x768 in Edit, and test every pair of items from different groups for overlap. Ignore items carrying a large UIScale (big text): their measured box is far larger than the glyph.
- Reference build: Medieval Last Stand (`UI/Layout`, `UIScreenFit`, `DevTools.MLSUIAspect`).

Not yet tested: nested ScrollingFrames and UIGridLayout at phone sizes. Phone and tablet layouts were checked by probe in Medieval Last Stand (2026-11-21), not on a device.

Related: [[UI Component Library]], [[UI Layout Rules]], [[UI Creation Workflow]], [[02 Areas/UI/UI]], [[UI Icons]], [[UI Code Patterns]]
