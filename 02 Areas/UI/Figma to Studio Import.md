---
type: note
tags: [ui, figma, import, roblox]
status: draft
---

# Figma to Studio Import

How an approved Figma frame becomes Studio instances. Only run this after the owner approves the frames ([[UI Creation Workflow]]). Scale rules: [[UI Scaling and Anchor Rules]]. Animation: [[UI Animation Standards]].

## 1. Prepare the Figma frames (before the review gate)
- Frame size 1920 x 1080, one frame per screen. Frame name = ScreenGui name (`Shop`, `HUD`).
- Layer names are the Studio instance names. Use PascalCase, no spaces, unique among siblings (`CloseButton`, `TitleBar`, `Card_1`).
- Name by role suffix so the importer knows the class:
  - `*Button` -> TextButton or ImageButton
  - `*Label` -> TextLabel, `*Icon` / `*Image` -> ImageLabel
  - `*Frame`, `*Panel`, `*Bar` -> Frame
  - `*List` / `*Grid` -> ScrollingFrame with UIListLayout / UIGridLayout (Figma auto layout becomes the layout object)
  - `*Fill` -> progress bar fill Frame
- Keep one layer per visual element. Flatten decorative shapes that do not move into one image. Do not leave hidden or empty layers.
- Gradients, strokes and corner radius stay as real Figma properties so they can be read as numbers.

## 2. Read the frame
1. `create_session` for the file, then `get_metadata` (layer tree, sizes, positions).
2. `get_design_context` for each frame (follow the figma-design-to-code skill) and `get_variable_defs` for colors, fonts, radius and stroke tokens.
3. `get_screenshot` of each frame to compare with Studio later.
4. Write the result into a JSON spec (see 3). Never type positions by hand.

## 3. JSON spec (the contract between Figma and Luau)
Per node: `name, class, x, y, w, h` in Figma pixels relative to the parent frame, plus `fill` (color or gradient stops), `stroke` (px, color), `radius` (px), `text` (string, font, size px, color, stroke px), `image` (icon id), `children`, `anchored` (true for buttons and animated elements), `layout` (list/grid settings).

## 4. Build in Studio
1. Run a Luau builder (see [[UI Component Library]]) that reads the spec and converts pixels to scale with the formulas in [[UI Scaling and Anchor Rules]]: `Size = (w/parentW, h/parentH)`, `Position` from the center when AnchorPoint is 0.5, 0.5.
2. Parent the ScreenGui to StarterGui. Properties: `ResetOnSpawn = false`, `ZIndexBehavior = Sibling`, `IgnoreGuiInset = true`, `ScreenInsets = None` for full-bleed backgrounds, otherwise `DeviceSafeInsets` for HUD (see [[UI Layout Rules]]).
3. Strokes: `StrokeSizingMode = ScaledSize`, thickness = px / 1080 (see the scaling note). Corner: `UICorner.CornerRadius = UDim.new(radius/shortSide, 0)`.
4. Text: `TextScaled = true` with `UITextSizeConstraint` (Min/Max) so text never gets unreadably small or huge.
5. Round or square items get a `UIAspectRatioConstraint`.
6. Attach behavior with tags and attributes (`CollectionService`), not a script inside every button. One client module wires animations ([[UI Component Library]]).

## 5. Images and icons
- Icons come from the Vectors folder only ([[UI Icons]], [[UI Icon Index]]). Use the 256 px PNG.
- Upload route and testing: see [[UI Icon Upload]].
- Keep a map file `IconMap` (icon name -> `rbxassetid://`) in the project so a rebuild reuses uploaded assets.

## 6. Verify
- Compare each Studio screen to its Figma screenshot at 1920 x 1080.
- Resize the viewport (see test sizes in the scaling note) and the emulator for phone and tablet. Fix anything that overlaps, clips or shrinks too small.
- Report to the owner what was imported and what differs, then record the screens in the project note.

## Route with no Figma at all (Shear the Sheep, tested 2026-11-05)
Both teams were out of calls, so the frame code ran against a stand-in `figma` object in Node (`ui/figma/preview/preview.js`), which dumps the node tree as `ui_spec.json`, and `studio/sts_ui.luau` built ScreenGuis from it. Facts that cost time:
- `TextScaled = true` also wraps. Setting `TextWrapped = false` afterwards switches scaling off, and the text falls to size 8. Set TextScaled and leave TextWrapped alone.
- ImageLabels stay blank in the Edit viewport and draw in Play. TextScaled text also reads size 8 until the label is real, so judge a UI in Play.
- `Attachment`-free tiling: `ScaleType.Tile` with `TileSize` in Scale works, so the stud tile needs no pixel value.
- Keep one button per card and restyle it for each state (buy, owned, equip) rather than drawing a variant per state.

## Route used for Make a Burger (tested 2026-10-25)
The owner's Figma is on the Starter plan (about 20 tool calls a month), too few to read every frame back. The frames were drawn by `use_figma` code from small helpers (window, card, button, pips, side button), so those same helpers and numbers were ported to Luau (`UiKit`) and a `UiScreens` module draws every frame again in Studio, 1:1 with Figma. If the owner edits Figma by hand, read the changed frame and update `UiScreens` before rebuilding.
- Build in edit mode: modules live in `ServerStorage.DevTools`; the runner requires fresh clones of them, because Studio caches required modules and would keep running old code after an update. A rebuild deletes every ScreenGui it made (attribute `UiBuild`) first.
- Fonts: Montserrat (all weights, italics too) is built into Roblox (`rbxasset://fonts/families/Montserrat.json`, Black = `FontWeight.Heavy`). Inter is not, so Inter titles become Montserrat Black.
- Text size: Roblox's TextSize equals the line height (a size-48 label measures 48 px tall), while Figma's font size is the em size. A `TextScaled` label whose box is Figma size x 1.22 (Montserrat's line height) shows the same glyph size as Figma.
- Inside strokes: `UIStroke.BorderStrokePosition = Inner` exists, so Figma INSIDE strokes map exactly (thickness still px / min(w, h)).
- Inner shadow: Roblox has none; a child frame with an inner white `UIStroke` (5 px, 72-75 % transparent) stands in for the Figma white 25 % inner shadow.
- Star shapes and vector arrows do not exist in Roblox: a starburst is 8 thin turned frames with a transparency gradient; a speech-bubble tail is a turned square half hidden behind the bubble; arrows are the text glyphs ▶ ◀ ▼ ▲.
- Pieces that follow the 3D view (fold key caps, pointer hand, +1 pops) stay in a full-screen frame, because their positions are viewport fractions; everything else sits in the 16:9 Canvas.
- Popups in Figma were one sheet of templates; the game clones them and places them in code.

## Route used for the aura-game UI (tested 2026-10-25, place "Import ui")
Figma calls were used up, so the spec came from a local Figma dev plugin instead of the MCP read tools. Files: `06 Attachments/scripts/ui/figma-plugin/` (plugin + `bridge-server.js`) and `06 Attachments/scripts/ui/FigmaUIBuilder.luau`.
1. The bridge (`node bridge-server.js <dir> <dir>`, localhost:8765) receives what the plugin posts. Plugin command **Export Studio spec** writes one JSON per 1920x1080 frame (boxes relative to the parent, fills/strokes/effects with gradients already in UIGradient terms, text with its line count, image hashes), a PNG render of each frame, and every image's bytes.
2. Images: `upload_image` with `http://127.0.0.1:8765/img_<hash>.png` URLs (3 first, then the rest); save the hash -> asset id map at once.
3. Studio HTTP is off in the place: turn `HttpService.HttpEnabled` on inside one `execute_luau`, copy the specs into StringValues (`ServerStorage.DevTools.FigmaSpecs`), turn it off again in the same call.
4. `FigmaUIBuilder` (ModuleScript in `ServerStorage.DevTools`, with `FigmaAssets`) builds one ScreenGui per frame into a StarterGui folder: Scale only, 16:9 Canvas, `*Button` layers become ImageButtons at AnchorPoint 0.5, 0.5, `*Window` panels centred.
5. Compare every screen with its render (`screen_capture`; preload images first or new uploads show blank for a moment).

**Preloading UI images (tested 2026-10-30, [[Make a Burger]]):** give `ContentProvider:PreloadAsync` image *objects*, e.g. an unparented `ImageLabel` per icon with `Image` set to the id, and keep them for the session. Given the ids as text it loaded none of them (0 of 55 icons, status Failure even for icons already on screen; with image labels 55 of 55 in 0.1 s). Without a working preload, an icon used only inside a window is blank the first time that window opens.

## Route used for the Firefighter HUD (tested 2026-10-29, place "Import ui")
Both Figma teams were out of MCP calls, so nothing went through the connector:
1. The HUD was an approved HTML mockup. Its layer boxes were measured with old-mode `msedge --headless --dump-dom` and rebuilt in Figma by the **HUD Builder** dev plugin (`06 Attachments/scripts/ui/hud-plugin/`, bridge on port 8795, serve and save into the same folder).
2. The same plugin's **Export Studio spec** writes the Aura-format spec and image bytes, so `FigmaUIBuilder` reads it unchanged.
3. Images uploaded with `upload_image` (3, then 6), ids saved in `06 Attachments/ui-icons/firefighter_hud_ids.json`. The preview background is the frame fill and is never uploaded.
4. Built into `StarterGui/Firefighter HUD UI/HUD` (disabled, like the other imports). For the visual check, hide the place's other enabled ScreenGuis and add a temporary light backdrop: black text outlines are invisible on Studio's dark empty viewport.

Builder fixes from this import (in the vault copy and in Studio):
- Figma styles like "Black Italic" now become `FontStyle.Italic` plus the weight. Before, the whole name missed the weight table and fell back to plain Bold.
- A hard inner shadow with an offset and no spread (a lighter top edge or darker bottom edge) becomes an `EdgeTop` / `EdgeBottom` strip just inside an INSIDE stroke. Before, it turned into a zero-thickness stroke and vanished.

## Route used for the +1 Pickaxe Swing HUD (tested 2026-11-01, place "Import ui")
No Figma calls were spent on the import. Files: `06 Attachments/scripts/ui/pickaxe-hud/` (`build.js`, `spec.js`, `hud.html`).
1. The Figma frame (`PickaxeHUD`, draft "+1 Pickaxe Swing HUD") was made with `html_to_figma` from `hud.html`, so that page is a 1:1 source. `node build.js spec` measures it in headless Edge (`spec.js`) into the same JSON format the Figma plugin exports. Image fills are keyed by SHA1, and **Figma's image hash is the SHA1 of the file bytes**, so the ids match Figma's.
2. Clickable things are named `*Button` in the spec (offers, Starter Pack, the green plus buttons too), so all 13 became ImageButtons at AnchorPoint 0.5, 0.5. The owner asked for that.
3. 22 PNGs uploaded with `upload_image` from a local server (3 first, then 19). Ids are in `06 Attachments/ui-icons/pickaxe_hud_ids.json`, and the hash -> id map is in `studio/assets.json`.
4. Built into `StarterGui/Pickaxe Swing HUD UI/PickaxeHUD` (disabled). The spec and asset map are also stored as StringValues in `ServerStorage.DevTools.FigmaSpecs`, so a rebuild needs no HTTP.
5. The progress bar is `LevelBar/BarTrack/BarFill` (a clipping frame): set `BarFill.Size` X scale to the progress. The art is the frame on top with a see-through slot.
6. 2026-11-02, team changes: Settings, Menu, Worlds, Backpack and Pickaxes were removed. Six buttons now (Shop, Rebirth / Auras, Trails / Claim, Quests), plus `RebirthsStat` and `BagStat` displays under `Wins`. Five new images were uploaded (shop, bag, aura, trail, btn_gold). The Figma master moved to the ASect draft "+1 Pickaxe Swing HUD (v2)" because Aspect was out of calls. 11 ImageButtons, all at AnchorPoint 0.5, 0.5.
7. 2026-11-03, see-through spots fixed (crystals, rebirth arrows, purple buttons): the AI art was re-cut with the outline-safe cutter and 21 images were re-uploaded. A second pass painted the leftover pink pockets solid, which changed only `trail.png` for this HUD. It was re-uploaded and patched in place (`TrailsButton.Icon.Image` plus the stored spec and asset map). Every HUD image is at ImageTransparency 0, and all 33 load. How the cutter decides, and how to check art: see "AI art cutting" below.
## Route used for the gun game UI (tested 2026-11-04, place "Import ui")
Files: `06 Attachments/scripts/ui/gun-hud/` (`hud.html`, `build.js`, `names.js`, `figma-plugin/` Spec Frame Builder). Figma master: the "Gun Game UI" draft, frames `GunHUD` and `RebirthWindow`, rebuilt by the plugin from the same spec.
1. `node build.js spec` writes `studio/spec_GunHUD.json`, `spec_RebirthWindow.json` and `images.json`, then the used art is copied into `studio/`. Serve it with `node ../hud-plugin/bridge-server.js studio studio/posted 8797`.
2. 45 PNGs uploaded with `upload_image` from `http://localhost:8797/<file>` (3, then 14 at a time). `coin.png` reuses the Pickaxe HUD id. Ids are in `06 Attachments/ui-icons/gun_hud_ids.json`, and the hash -> id + size map is in `studio/assets.json`.
3. One `execute_luau`: HttpService on just for the fetches, store the specs and map in `ServerStorage.DevTools.FigmaSpecs` (`GunHUD`, `RebirthWindow`, `GunUI_assets`), update the `FigmaUIBuilder` source, then `require` a clone and `Build` into `StarterGui/Gun Game UI` (disabled). 16 + 3 ImageButtons, all at AnchorPoint 0.5, 0.5.
4. Check: `IsLoaded` only turns true while the ScreenGui is enabled. Enable one screen at a time over a temporary opaque backdrop ScreenGui, capture, then switch both back off.
- Builder change: a plain Frame that has a picture and children (window art, plates with labels) now keeps the picture as an `Art` ImageLabel under the children. Before, only buttons kept theirs.
- Roblox's Fredoka One runs a little wider than Figma's Fredoka. Leave ~15 px between a centred label and its neighbours (the damage row needed that).
- Script hooks: `LevelBar/BarTrack/BarFill` and `RequirementPanel/ReqBar/ReqFill` (fill width = progress). The free Auto Shoot box shows its waiting state: when the timer ends, hide `CooldownShade` and `FreeAutoShootTimerLabel` and set `FreeAutoShootIcon` to the `clicker.png` id.

## Route used for the Fire Game (tested 2026-11-06, place "BackupFireGame")
Into a live game, so it is additive: `StarterGui/Fire Game UI`, disabled, with the game's own `FullGameGUI` left alone. Files: `06 Attachments/brainrot-ui/figma/`.
1. The **Brainrot UI Builder** plugin ("Export Studio spec") writes the usual spec format. This style is gradients, strokes, hard shadows and tiles, which the builder draws natively, so only vectors and wheel wedges become pictures: 32 images, against 275 for the baked Repair the Phone export.
2. `studio/layout.js` marks lists and grids by explicit rule per screen, because `layoutify.js` rejects any group that shares an area with another layer, and a window's `Body` covers everything.
3. `upload_image` from `http://localhost:8801/file/...` still works.
4. **New block:** `HttpService` in `execute_luau` now fails with "domain ... is not in the Assistant HTTP allowlist", even with HttpEnabled on, and the `http_get` tool only reaches Roblox docs. Do not try to get past it. Pass the data as text in `execute_luau` instead: `studio/pack.js` shrinks the specs with a shared dictionary (116,000 characters to 17,000) and prints a checksum per screen, and the Studio script stores nothing unless every checksum matches.
- Fetch first and write after, so a refused call changes nothing.
- Keep `Wheel` at AnchorPoint 0.5, 0.5 (`FigmaUIBuilder` now does).
- `FigmaBigText` needs a client `Watch` call: the imported folder holds a `BigTextWatcher` LocalScript for it.
- Test phone size in Play by setting `Canvas.Size` to `fromScale(390/1080, 390/1080)` and reading each label's `AbsoluteSize` and `TextFits`.

## Route used for Repair the Phone (tested 2026-11-04, place "Import ui")
No Figma calls were spent. Source: draft "Repair the Phone", page "Simple for kids" (19 frames, drawn by the Phone UI Simplifier plugin, not from HTML).
1. Plugin `06 Attachments/scripts/ui/phone-ui-plugin/`, step `exportStudio` (set `STEP`, then run "Phone UI Simplifier"). It writes the usual spec format, with these extras:
   - it walks inside instances too;
   - layer names become PascalCase with the role last (`Button/Yes` -> `YesButton`, `Icon/drop` -> `DropIcon`);
   - ellipses become fully rounded boxes;
   - mixed colour, weight or strike-through in one text becomes a Roblox **rich text** string (`rt`).
2. What Roblox can't draw is exported as a PNG (2x) and placed as an image. That covers vectors, stars, rings and arcs (the heat gauge), small glowing things such as the screw rings, and small vector-only groups (icons, drawn phones). Identical PNGs share one upload.
3. Bridge: `node bridge-server.js <dir> <dir>` on port 8790 (it serves and saves in the same folder). Upload with `upload_image` from `http://localhost:8790/img_<key>.png`: 3 first, then 20 at a time. 119 images in total. The ids are in `06 Attachments/ui-icons/repair_phone_ids.json`, and the specs and asset map are stored in `ServerStorage.DevTools.FigmaSpecs.RepairPhone`.
4. Built into `StarterGui/Repair a Phone UI` (19 ScreenGuis, disabled). The pre-simplification import was kept as `Repair a Phone UI (old)`.
- Builder changes:
  - a frame that isn't 1920x1080 keeps its own shape (Mobile HUD is 1688x780);
  - `rt` turns on `RichText`.
### Recheck and fixes (2026-11-04/05): make Studio identical to Figma
The owner found many mistakes. Each screen was then compared at 1:1 with a full-size Figma render (Figma above, Studio below, plus a difference map: `scratchpad/UiDiff.cs`). Studio shows a screen at a fixed pixel scale with the `ServerStorage.DevTools.ZoomScreen` module. Zoom comparisons against a 1x render make thin lines look thicker, so use full-screen 1:1 for those. A zoom of 3x and up also hits the 100 px text cap.

What was wrong, and the fix now in the exporter (`exportStudio`) and `FigmaUIBuilder`:
- **Rounded clipping.** Roblox clips children to a square box, so square headers poked out of rounded windows. The exporter now works out the radius each corner needs from its rounded clipping parents (`ccr`).
- **Per-corner radii.** UICorner has `TopLeftRadius`, `TopRightRadius`, `BottomRightRadius` and `BottomLeftRadius`. Shapes rounded only on some corners keep their own radii (`crs`).
- **Square stroke edges.** UIStroke with Miter joins draws the inside edge of a ring square (the red "3" badge). Rounded boxes now use Round joins.
- **Effects Studio can't draw.** Blurred glows, soft and inner shadows, radial gradients, stacked fills and dashed outlines become a Figma picture of the layer's own look (`bake`), with its children built on top as usual.
  - **How the picture is made:** the children are set to opacity 0, not hidden, because hiding them collapses auto-layout frames (the confirm popup card came out as a strip).
  - **Small layers** (up to 1024 px) are one picture at 2x.
  - **Big windows** get a sharp fill picture, the whole look (glow included) as a softer picture behind it, and the outline as a Studio stroke.
- **Rotation.** Positions and rotation are now relative to the parent. Studio nests rotations, and a rotated stamp's text was turned twice.
- **Text room.** Montserrat in Figma gets 4% extra width, not 30%. The 30% was for Inter, which Roblox swaps for Montserrat, and it let names run into the word beside them.
- **Line breaks.** The exporter finds Figma's line breaks word by word and writes them into the text. Roblox wrapped earlier and then shrank the whole paragraph.
- **Letter spacing.** Roblox text has none, so letter-spaced captions become pictures.
- **Text over 100 px.** Roblox caps text at 100 px, and a UIScale doesn't get around it for TextScaled text. Labels over 60 design px get a fixed TextSize, a box shrunk k times and a UIScale of k, plus the tag `FigmaBigText`. Call `ReplicatedStorage.FigmaBigText.Watch(screenGui)` on the client to resize them to the screen (`scripts/ui/FigmaBigText.luau`).

### Lists, grids and scrolling (2026-11-05)
The owner asked for real ScrollingFrames, UIListLayouts and UIGridLayouts. The Figma frames are drawn with absolute positions, so `phone-ui-plugin/layoutify.js` finds lists in the exported specs.
- **How to run it:** `node layoutify.js <studioDir>` after every export. It keeps `spec_raw_*.json` and writes a `layout_report.txt`.
- **What counts as a list:**
  - a grid has items of the same size in at least 2 rows and 2 columns;
  - a vertical or horizontal list has items lined up with equal gaps;
  - items must be the same size or share a name start or end (such as `…Tab`, `CartItem…`);
  - items must sit close together; tiny icons and component variants don't count.
- **The wrapper:** each group moves into a new `<Name>List` or `<Name>Grid` frame. Rows and cards become ScrollingFrames that reach into the free space below or to the right of them. Tabs, chips, button pairs and the tool tray stay plain Frames with a UIListLayout. Toasts stay a non-scrolling stack.
- **Repair the Phone:** 44 groups, 15 ScrollingFrames, 39 UIListLayouts, 5 UIGridLayouts. Every item is within 1.5 px of Figma (the upgrade pips are 2 px off). With 6 extra items, all seven scrolling lists tested grew their scroll area. Lists to fill from code include:
  - **RoParts:** `PartRowList`, `CartItemList`, `CategoryList`
  - **Jobs:** `JobList`
  - **Bloxytech:** `DealRoPhoneGrid`, `PhoneRowRoPhoneList`
  - **Upgrades:** `UpgradeGrid`
  - **Store:** `PassList`, `PackRList`
  - **Settings:** `OptionList`
  - **Rank Up:** `UnlockGrid`
- **Sizes in a ScrollingFrame with AutomaticCanvasSize** (measured):
  - item sizes, list padding and grid cells in Scale are relative to the frame's visible window, not the canvas;
  - with a UIPadding, they scale against the padded area, except along the scroll direction, which uses the full window;
  - the builder accounts for both.
- **Items that draw a glow or shadow beside themselves** get a plain slot frame of the same name, so each item stays one layout entry.

Result: all 19 screens match the Figma render at 1:1. 275 pictures in total; the ids are in `06 Attachments/ui-icons/repair_phone_ids.json`. Review picture: `06 Attachments/screenshots/repair-the-phone-studio-recheck-2026-11-05.png`.

- **If Studio does not show up in `list_roblox_studios`**, check Studio's status bar for "MCP off". Click it, then switch on Assistant Settings → MCP Servers → "Enable Studio as MCP server".

Builder changes from this import (vault copy and Studio):
- Figma family "Fredoka" -> built-in **Fredoka One** (one weight, Regular).
- An ImageButton keeps its image fill when it has children (icon + label inside). Before, only childless nodes got their image.
- Fredoka text gets **no** extra auto-width room (Montserrat keeps 30%). Fredoka One runs ~5% wider than Figma's Fredoka, and the extra room pushed "Friend Boost" into its plus button.

What Roblox lacks, and how the builder rebuilds it:
- Hard drop shadow (radius 0): only the visible strip under the outer edge is drawn (`Shadow` child), a `<Name>Shadow` sibling for clipping frames and round shapes, a full offset copy for text. A full copy behind a see-through panel would darken it.
- Inner shadow: `InnerShadow` frame with an inner UIStroke (`BorderStrokePosition.Inner` exists). Tiled image fill: `Texture` ImageLabel with `ScaleType.Tile`, `TileSize` = image px x scalingFactor / box.
- Gradient strokes: UIGradient parented to the UIStroke.

Studio facts measured on this import:
- **`TextWrapped = false` turns `TextScaled` off.** Keep both true; a box exactly `lines x size x 1.22` tall keeps one-line text on one line.
- **`ScrollingFrame.CanvasSize` scale is relative to the ScrollingFrame's parent**, not the frame (canvas came out 16% too tall). Use `CanvasSize = (w / parentW, contentH / parentH)`.
- Inter is not a Roblox font (`Font.new` on it fails like a missing font); Inter Black -> Montserrat Heavy.

## AI art cutting (magenta sheets), 2026-11-03
AI icon and button sheets are painted on flat magenta and cut by `cut.template.html` (identical copies in `scripts/ui/pickaxe-hud/` and `gun-hud/`). Owner rule: icons and button plates must be **solid**, with no see-through spots and no pink.
- Background is removed only by a flood fill from the sheet edge, or from enclosed patches of at least 150 px (ring middles, bar slots), stopped by the dark outlines. Never key out colour per pixel: that made violet art (crystals, rebirth arrows, rainbow gems) partly see-through.
- A smaller enclosed pocket is painted with the surrounding outline colour, not cut out, when it is flat and at least 90% ringed by dark outline. Measured: real pockets were 96-100% ringed, violet or pink art at most 69%. Its soft edge is un-mixed along the background-to-outline line. Holes the test misses go in `FORCE_FILL` as seed points (the dog-tag eyelets). A seed inside a bigger enclosed gap fills that gap too (the bar pistols' trigger guards, ~290 px). `build.js cut` prints every pocket with its numbers.
- `VIBRANCE` (per sheet) multiplies saturation of the cut art. The gun HUD's camo button and crate sheet uses 1.3 (team: "more vibrant").
- Per piece (`sheet_NN`): `NEON` (more saturation and brightness on the coloured parts only: the gun HUD's XP crates), `MIRROR` (also save a flipped copy: the bar's left pistol) and `WIDEN` (stretch rivet-free spans of a frame so a bar gets longer without oval rivets). Measure a widened slot with `scan-holes.js`.
- Check after a re-cut: `node ../compare-alpha.js <oldArtDir> art` (alpha changes and recoloured pixels) and `node ../scan-holes.js art` (inner see-through spots and leftover pink per PNG). The pink count also counts real pink art, so look before changing anything.
- Holes kept on purpose: ring middles (aura halo, ammo-belt rebirth), parachute cords, bar slots.

## Rules
- Figma is the master. Change Figma first, then rebuild or patch Studio.
- Do not hand-nudge positions in Studio. Change the spec and rebuild.
- Never import before the owner's approval.

Related: [[02 Areas/UI/UI]], [[UI Style Index]]
