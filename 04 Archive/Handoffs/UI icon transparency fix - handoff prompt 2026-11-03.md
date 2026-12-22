---
type: note
tags: [handoff, ui, icons, pickaxe-hud, gun-hud]
status: done
---

> **Finished 2026-11-03 (second session).** The cutter now paints real background pockets with the outline colour (solid, no pink, no see-through) and leaves violet art alone. Both UIs were re-cut: alpha is identical to the trusted `art_v1fix` everywhere, and only 4 icons were recoloured: `trail`, `trophy_rifles`, `pistol_gold` and `dogtag_plate` (both eyelets). Pickaxe HUD: only `trail.png` changed, re-uploaded as `rbxassetid://118508512360122` and patched into Studio (checked on a green backdrop, all 33 images load, 11 buttons at 0.5, 0.5). The place is **not saved** by the AI. Gun UI: Figma frames `GunHUD` and `BaseWindow` rebuilt with the fixed art via the Spec Frame Builder plugin. Not imported into Studio, which waits for the owner's OK. Still open: the pickaxe Figma master (`suBG1Wh6n1msYMjrBoB59H`) has pre-fix art. Details: [[Figma to Studio Import]] → "AI art cutting".

# Handoff: fix see-through spots in the AI-painted UI icons (2026-11-03)

Paste this to the next AI. Read [[UI Creation Workflow]], [[Figma to Studio Import]] and the memory notes `ai-painted-icon-sheets`, `figma-starter-limit` and `figma-dev-plugin-route` first.

## The task the owner gave
The team found icons with **see-through spots** in-game. Their examples were the purple crystal cluster and the red rebirth arrows on the +1 Pickaxe Swing HUD, plus "some buttons". The owner asked: "go through the other UI and fix any icons that have transparency like these, including some buttons". That covers **both** UIs below.

## Root cause (found)
The AI art is generated on flat magenta (#FF00FF) and cut out by `cut.template.html`. The **old** cutter removed magenta by colour on every pixel. So bright purple or violet pixels *inside* an icon became partly transparent too: crystal highlights, the rebirth icon (it is recoloured red from a purple original), and the rainbow offer's purple gems.

## What is done
1. **New cutter, outline-safe** (`06 Attachments/scripts/ui/gun-hud/cut.template.html`, copied identically to `pickaxe-hud/`). Function `keyOut()`:
   - It flood-fills the background only from seeds, stopped by the icons' dark outlines.
   - A seed is a patch of near-exact background colour (distance < `LO` = 30) that either touches the sheet edge or is at least `MIN_HOLE` pixels.
   - It then grows into the soft edge band (distance < `HI` = 120) and un-mixes the edge pixels.
2. **Pickaxe HUD, first pass (`MIN_HOLE = 150`)**:
   - All sheets re-cut. 21 of the 22 images the HUD uses changed and were **re-uploaded**.
   - New ids are in `06 Attachments/ui-icons/pickaxe_hud_ids.json`. The old ids are kept under `_superseded_2026-11-03`.
   - The HUD was **rebuilt in Studio**: place "Import ui", `StarterGui/Pickaxe Swing HUD UI/PickaxeHUD`. All 32 images loaded, and all 11 buttons are still at AnchorPoint 0.5, 0.5.
   - A capture on a bright green backdrop looked solid (rebirth, crystals, offers).
   - The uploaded version of the art is saved in `pickaxe-hud/art_v1fix/` and also staged in `pickaxe-hud/studio/`.
3. **Gun HUD, first pass**: all gun sheets were re-cut too (`gun-hud/art_v1fix/`). The originals are in `gun-hud/art_before_fix/`.

## Where it stopped (not finished)
- The first pass left **pink pockets** in `gun-hud/art/trophy_rifles.png`, in the small enclosed gaps between the cup and the rifles. These are real background below the 150 px hole limit. I lowered `MIN_HOLE` to **12** and re-cut both UIs.
- That fixed the trophy. But the 12 px limit **also changed the pickaxe art a lot**: `cluster_purple` (13%), `offer_rainbow` (4.7%), `rebirth` (6%) and `aura_shield` (0.8%). It is probably punching out real purple pixels inside those icons again, which is the original bug. **I did not verify this.** Gun art that changed in that pass: `trophy_rifles`, `offer_camo`, `dogtag_plate`, `pistol_gold`.
- **So the files currently in `pickaxe-hud/art/` and `gun-hud/art/` are the `MIN_HOLE = 12` cut, which is NOT trusted.** What is in Studio is the trusted 150 px version (`art_v1fix`).

## Suggested next steps
1. Fix `keyOut()` so enclosed pockets need a much stricter colour match than edge-connected background. For example, enclosed pockets of at least 12 px only when distance < ~10 (nearly pure #FF00FF), and edge seeds at distance < 30. Then re-cut and compare against `art_v1fix` with `node ..\compare-alpha.js art_v1fix art` (it now counts changes in either direction).
2. Check every changed image on a bright green and on a blue background (side-by-side page, headless Edge screenshot; see earlier commands in the build scripts). The purple crystals, rebirth, rainbow offer and the trophy with rifles must all be solid with no pink.
3. **Pickaxe HUD:** re-upload only the images that really differ from what is uploaded now. Update `pickaxe_hud_ids.json`, rebuild `studio/assets.json` (`hash -> id` from `studio/images.json`), and rebuild in Studio. The steps: run `node build.js spec`, copy the used art into `studio/`, serve it with `node ../hud-plugin/bridge-server.js <studio> <studio>/posted 8796`, then run the same `execute_luau` rebuild used before (it reads `spec_PickaxeHUD.json` and `assets.json`, keeps the Enabled state, and checks that buttons are at 0.5, 0.5).
4. **Gun HUD** (never imported into Studio): rebuild the Figma frame `GunHUD` (and `BaseWindow` if its art changed) with the fixed art. Use the local **Spec Frame Builder** plugin in the Figma desktop app:
   - Run `node build.js spec` and copy the art into `gun-hud/studio/`.
   - Serve that folder on port **8797**.
   - In Figma: Ctrl+/ → type "Spec Frame Builder" → Enter → click "Build GunHUD from spec". It replaces the frame in place.
5. Optional: the pickaxe Figma master (ASect draft `suBG1Wh6n1msYMjrBoB59H`, frame `1:2`) still has the old art. Update it after the December call reset, or with a local plugin.

## Key facts
- **Figma:** both teams (Aspect and ASect) are out of MCP calls for November. `generate_image` still works. Gun draft: `ffiTCylOblPW6pAK3dDngB` (frames `GunHUD`, `BaseWindow`). Pickaxe v2 draft: `suBG1Wh6n1msYMjrBoB59H`.
- **Studio:** the studio id changes between sessions, so call `list_roblox_studios`. If it is empty, the Studio status bar says "MCP off": click it → Assistant Settings → MCP Servers → turn on "Enable Studio as MCP server". The last capture showed some other enabled UI (a pet shop) in the "Import ui" place over the HUD. It is not part of this work, so leave it.
- **Scripts:** `pickaxe-hud/build.js` (`cut <sheet[:radius]>…`, `art`, `spec`, `inline`, `shot`), `gun-hud/build.js` (same, plus `names.js` for art names), `ui/compare-alpha.js`, `gun-hud/figma-plugin/`.
- **Owner rules:**
  - All buttons are at AnchorPoint 0.5, 0.5.
  - Keep the AI-painted style.
  - Ask before importing.
  - Show new visuals before adding them.
  - Never touch "Loot The Luggage".
- Scratch files to delete: `gun-hud/check.html` and `check.png`. Keep the `art_before_fix` / `art_v1fix` backup folders until the fix is final.

Related: [[Figma to Studio Import]], [[UI Creation Workflow]]
