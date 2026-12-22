---
type: note
tags: [ui, layout, mobile, roblox]
status: draft
---

# UI Layout Rules

General layout rules for every game UI. Used together with [[UI Scaling and Anchor Rules]] and [[Figma to Studio Import]].

## Screen and safe area
- **16:9 Canvas.** Build every screen inside a centered `Canvas` frame with a 16:9 `UIAspectRatioConstraint` so nothing stretches on wider or taller screens ([[UI Scaling and Anchor Rules]]). Edge-anchored HUD elements can instead sit in a second full-screen frame anchored to the real edges.
- Design on 1920 x 1080 (16:9). Phones can be wider (about 19.5:9) or have notches; tablets are closer to 4:3.
- Put critical buttons and HUD inside the safe area. Use `ScreenGui.ScreenInsets = DeviceSafeInsets` for HUD screens so corners are not hidden by notches or the Roblox top bar. Full-bleed backgrounds use `ScreenInsets = None`.
- Anchor HUD groups to the screen edges with AnchorPoint matching the edge (for example bottom-left group: AnchorPoint 0, 1, Position scale (margin, 1 - margin)). Centered windows use AnchorPoint 0.5, 0.5 at Position (0.5, 0.5).
- Keep a minimum margin from edges of about 1.5% of screen width.

- **Portrait:** a 16:9 Canvas on a portrait phone shrinks the UI to the screen width. A game that supports portrait gets separate 9:16 frames and a second Canvas.
- **Edge pinning:** items inside the Canvas sit at the Canvas edge, not the screen edge. For true screen-edge HUD on wide screens, use a separate full-screen frame with `UIAspectRatioConstraint` on each item.
- Tested: the same shop layout (title bar, 3-column scrolling grid, side button, cash label) on 16:9, 19.5:9, 4:3, 21:9 and portrait ([[UI Component Library]]).

## Windows and popups
- Window size about 40 to 60% of screen width on desktop. On narrow aspect ratios keep the window height inside about 85% of screen height.
- Use `UIAspectRatioConstraint` on windows so the shape does not stretch on odd screens, with `AspectType = FitWithinMaxSize` and `DominantAxis` set deliberately.
- Windows are one ScreenGui each, toggled with `Enabled` or a group `Visible`. Only one major window open at a time unless the design says otherwise.
- Always give a close button (top right) and close on the same toggle button.

## Lists and grids
- Use `ScrollingFrame` with `UIListLayout` or `UIGridLayout`. Set `AutomaticCanvasSize = Y` (or X) and `CanvasSize = 0`. Set `ScrollBarThickness` in pixels small (4 to 8) or hide it on touch.
- Grid cells use scale: `UIGridLayout.CellSize` in scale of the container, `CellPadding` in scale, so counts stay stable across sizes.
- Add `UIPadding` in scale so content does not touch the border.
- Clip content with `ClipsDescendants = true` on scrolling areas; for cards that overflow (like the cut-off row in the shop), this is intended.

## Text
- `TextScaled = true` plus `UITextSizeConstraint` (MinTextSize about 12, MaxTextSize set per label). Test the smallest phone size: text under about 12 px equivalent is hard to read.
- Use `TextXAlignment`/`TextYAlignment` explicitly. Use `RichText` for colored numbers (like green "x2" in a white label).
- Number formatting (1.2K, 4.7M, 47.82B) uses one shared function, not per-label code.
- Text stroke from the style: `UIStroke` with `ApplyStrokeMode = Contextual` for text, scaled.

## Touch and input
- Minimum touch target about 44 x 44 px equivalent at the phone size. Small icons get an invisible larger hit area (a transparent button around them).
- Do not rely on hover for information. Hover effects are extras ([[UI Animation Standards]]).
- Keep gamepad and keyboard in mind: key hints (E, B, H...) from the Vectors Keyboard Keys pack.

## Z-order and layering
- `ZIndexBehavior = Sibling`. Use `LayoutOrder` for lists and `ZIndex` sparingly. Overlays (popups, toasts) go in their own ScreenGui with a higher `DisplayOrder`.

## Performance
- Fewer nested frames. Reuse list item templates and clone them. Avoid per-frame property updates; update on change.
- Images: use the 64 px icons where small, 256 px where large. Avoid huge images.
- `UIGradient` and `UIStroke` count toward cost, so do not stack many on tiny elements.

## Test sizes (always verify)
1920x1080, 1366x768, 2560x1080 ultrawide, phone landscape 844x390, small phone 667x375, tablet 1024x768, portrait for games that support it.

Related: [[02 Areas/UI/UI]], [[UI Style Guide]]
