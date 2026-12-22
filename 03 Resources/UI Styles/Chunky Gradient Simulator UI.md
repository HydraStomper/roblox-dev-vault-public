---
type: ui-style
style: Chunky Gradient Simulator UI
tags: [ui, style, simulator, gradient, outlined]
source: owner's reference screenshots (12 frames) in 06 Attachments/ui-references/
status: draft
---

# Chunky Gradient Simulator UI

![[chunky-kit-components.png]]

## Summary
Bold, saturated, toy-like simulator UI. Every element has a thick near-black outline, a vertical color gradient with a lighter top edge, and white heavy text with a black outline. One accent color per screen (the title bar sets it). Panels are dark slate with a faint diamond-plate texture. Reads instantly on mobile.

## Source
- Component sheet: ![[chunky-kit-components.png]] (the master; every component and color variant is on it)
- Screens: [[#Screens]]
- Part of the general UI style library. For each game the owner builds 1 frame in Figma and the AI copies that exact style; see [[UI Creation Workflow]]
- Values below are read by eye from screenshots (approximate). Replace them with exact values from Figma `get_variable_defs` once the frame exists.

## Tokens (approximate, from screenshots)
| Token | Value |
|---|---|
| Panel body | dark slate teal ~#2E3C42 with faint diamond-plate pattern, inner darker inset boxes ~#1E2A2F |
| Outer border | near-black ~#0B141A, about 3 px on a 1920 frame, rectangular, tiny or no corner radius |
| Title bar colors (one per screen) | green ~#7CFC00 to #3FBF00, blue ~#27C6FF to #1A8CE8, purple ~#B02BFF to #7A1BD8, yellow ~#FFD21F to #F5A300, red ~#FF5A5A to #D31212, orange ~#FFA033 to #F07A10, teal ~#3DE6C3 to #22B8A0, grey ~#D8D8D8 to #8E8E8E |
| Close button | red gradient ~#FF3B3B to #C40E0E, white heavy "X", same outline as title bar, sits flush right of the title bar |
| Buttons | Buy green, Claim yellow, No red, Owned grey, Base blue, Gift purple, Tool orange; all gradient, 2 px dark outline, white heavy text with black outline |
| Cards | vertical gradient (green, purple, blue, yellow, red, cyan), thick black outline, big outlined icon; "Day 7" card uses a rainbow diagonal gradient |
| Rarity tags | COMMON grey, UNCOMMON green, RARE blue, VERY RARE purple, LEGENDARY orange, CLASSIFIED pink; small, outlined, all caps |
| Fonts | very heavy rounded geometric sans (Montserrat Black/ExtraBold look; closest Roblox fonts are GothamBlack or FredokaOne, confirm in Figma). Numbers and cash use italic heavy with green fill |
| Text | white fill, thick black stroke (about 2 to 3 px at 1920), no drop blur |
| Currency | cash green ~#4DFF1A italic with black outline; Robux gold R$ with price in green button |
| Progress bars | dark trough, green or blue gradient fill, text centered inside with outline |
| Toggles | pill track, square knob: ON green knob right, OFF red knob left |
| Sliders | orange track and square orange knob |
| Hotbar and side buttons | square, gradient by role color, big icon, small white label with black outline at bottom |
| Icon style | glossy 3D-like vectors with thick dark outline (the Vectors folder, Outline variants) |
| Shadow | slight dark offset under panels and buttons, no glow |
| Studs (owner's add-on, 2026-10-28) | the owner's see-through stud tile (`universal_stud.webp` from Downloads, 230 px = 4x4 studs) tiled over every gradient box and bar fill, shown at 96 px per tile on the 1920 frame. Uploaded as `rbxassetid://72355156228468` |
| Background behind panels | game view, not dimmed heavily |

## Components (see the kit image)
Title bar plus X; buttons (7 colors); toggles ON/OFF; tabs (active yellow, inactive grey); price button with Robux icon; key caps (E, B, H, Q, ALT, mouse); cards (7 colors); rarity tags; progress bars (XP blue, percent green, lock red); side buttons (Shop red, Rewards purple, Catalogue blue, Rebirth orange, Settings grey, Dev grey); hotbar slots (number, icon, locked with price); list rows (normal grey, selected yellow).

## Layout patterns seen
- HUD: left column of square role-colored buttons with labels (Shop, Upgrades, Rewards, Keys, Carts), right column of product buttons with R$ price above, cash bottom-left in green italic, Leave button red bottom-right, mode label top center, counter top right.
- Window: title bar (accent color, icon, title) plus red X on top, dark body below, sections with centered white section headings like "- Exclusive -".
- Grid of cards (4 upgrade cards, 6 plus 1 big daily cards), horizontal scroll row of cards (trials shop), list plus detail panel (Index), vertical scroll with bottom clipped (shop).
- Popup result: green title bar without X, stat lines centered, red Return button.
- Rebirth: warning bar (red), requirement bar, item slots, two bottom buttons (purple skip with Robux price, green action).

## Screens
![[chunky-result-popup.png]] ![[chunky-shop-exclusive.png]] ![[chunky-daily-rewards.png]] ![[chunky-upgrades.png]] ![[chunky-rebirth.png]] ![[chunky-settings.png]] ![[chunky-shop-gamepasses.png]] ![[chunky-trials-shop.png]] ![[chunky-index.png]] ![[chunky-free-reward.png]] ![[chunky-hud.png]]

## Studio conversion notes
- Use the rules in [[UI Scaling and Anchor Rules]]. Outline thickness and text strokes become Scale (ScaledSize UIStroke).
- Gradients become UIGradient (two color stops plus a lighter top highlight frame or a 3-stop gradient). The panel texture is an image with low transparency, tiled.
- Window size and position use AnchorPoint 0.5, 0.5 centered so open/close tweens scale from the center ([[UI Animation Standards]]).

## What to avoid
- Thin lines, flat colors with no gradient, soft shadows or glows, mixed accent colors on one screen, icons without the dark outline, light panel bodies.

## Prompt line
> Use UI style: **Chunky Gradient Simulator UI** from the vault. Thick dark outlines, vertical gradients, white heavy text with black stroke, one accent color per screen, dark slate panels.

## Gaps
- Exact font and exact hex values (read from Figma once the owner's frame exists).
- Hover and pressed states are not shown in the screenshots; use [[UI Animation Standards]].

Back to [[UI Style Index]]
