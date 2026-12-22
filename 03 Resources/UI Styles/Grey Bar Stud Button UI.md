---
type: ui-style
style: Grey Bar Stud Button UI
tags: [ui, style]
source: Figma "Game ui" (Xeafd0TVl2LmeVATbmZXSg), frames `1:6` reference style and `1:44` referecneButton
status: active
---

# Grey Bar Stud Button UI

The owner's reference for [[Shear the Sheep]], decoded from Figma on 2026-11-05. A hard-edged Roblox simulator look: a grey gradient title bar on a see-through dark window, thick black outlines, heavy white text with a black outline, and bright gradient buttons with a faint stud tile.

## Source
- Figma file "Game ui", page "Page 1": `1:6` reference style (Settings window), `1:44` referecneButton, `1:49` Collor pallete.
- Do not edit those three nodes. New frames clone from them.

## Tokens (decoded from Figma)
| Token | Value |
|---|---|
| Title bar | 93 tall. Black stroke 5 outside, `#2F2F2F` base, 87 tall face with gradient `#A3A3A3` to `#616161` and a 4 inside stroke `#D9D9D9` to white 50% |
| Window body | Black 30%, black outside stroke, inner shadow white 25% spread 9, drop shadow black 0,3 |
| Row | Black 50%, black 3 inside stroke, 5 gap, 82 tall |
| Title text | Inter Black 48, white, black 3 outside, drop shadow black 0,2 |
| Row text | Inter Black 40, same outline and shadow |
| Button | Gradient top to bottom, stud tile over it at 30% (TILE, scale 0.0548), 2 inside stroke tint to white 50%, 3 outside dark stroke, drop shadow 0,2 |
| Button text | Montserrat ExtraBold 39, gradient white to tint, 3 outside dark stroke, drop shadow 0,2 |
| Slider | Track 24 tall, knob 34, gradient `#FFC300` to `#FF9500`, stroke `#1A1A1A` 3, corner 3. Knob inner shadow white 40% spread 5 |
| Toggle | Track 60 x 26, black 80%, inner shadow white 25% spread 6. Knob 38. On `#F3FA2E` to `#44FF00`, off `#FA572E` to `#FF0000` |
| Corners | Square. Only sliders and toggles have 3 |

## Palette (owner, top to bottom)
| Name | Top | Bottom | Use in Shear the Sheep |
|---|---|---|---|
| Green | `#FFFF00` | `#15FF00` | Play, buy, equip, start |
| Red | `#FF008C` | `#FF0004` | Close, locked |
| Orange | `#FFEA00` | `#FF6A00` | Coins, upgrades |
| Cyan | `#00EEFF` | `#0077FF` | Continue, classes |
| Purple | `#9900FF` | `#00BBFF` | Gems, gem perks |
| Magenta | `#EA00FF` | `#6A00FF` | Robux, Wool Book |

## Icons
Studs Icon Pack v4 from the Vectors folder, Outline variants: same stud grid as the button tile. Game items the pack lacks are rendered from the game's own models with the pack's navy outline and stud grid.

## Gotchas (checked against the reference, 2026-11-06)
- The title bar face and the close button carry the stud tile too (title bar scale 0.3, buttons 0.0548, both 30%). The Kit `22:3` on the Shear the Sheep page has it switched off on those two pieces, so turn it on when copying that Kit.
- The window Body has no top stroke (sides 0, 5, 5, 5) because the title bar sits there. A panel with no title bar needs `strokeTopWeight = 5`.

## Studio conversion notes (scale)
- Inter is not in Roblox: titles become Montserrat Black. See [[Figma to Studio Import]].
- Strokes: px / 1080 with ScaledSize.
- Buttons and animated elements: AnchorPoint 0.5, 0.5.

## Prompt line
> Use UI style: **Grey Bar Stud Button UI**.

Back to [[UI Style Index]]
