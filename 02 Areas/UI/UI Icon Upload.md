---
type: note
tags: [ui, icons, upload, studio]
status: draft
---

# UI Icon Upload

How icons from the Vectors folder ([[UI Icon Index]]) become images in Studio.

## Route (from the tool descriptions; not run yet)
1. Choose icons by name from [[UI Icon Index]]. Use the 256 px Outline or No Outline file that matches the style.
2. Put the icons into the Figma frames (Figma tool `upload_assets` / design tools) so the frames are the master and the design review shows the real icons.
3. After the owner approves, the Studio MCP tool `upload_image` takes image URLs (a Figma asset URL or a local http URL) and uploads them to the Roblox asset server. It returns a map of source -> `rbxassetid://<id>`.
4. Save the map in the project as `IconMap` (icon name -> asset id) so rebuilds reuse the uploaded assets and never upload twice.
5. `UIBuild` takes `image = "rbxassetid://..."` ([[UI Component Library]]).

## Rules
- **Uploading creates assets on the owner's Roblox account** (permanent). Only upload icons that are in approved frames, never as a test.
- Roblox moderates uploads; keep to the owner's own Vectors files.
- Do not upload the same icon twice; check `IconMap` first.
- Icons keep their transparent background; use `ScaleType = Fit`.

## Status
- **Tested 2026-10-25 (Make a Burger, owner approved 53 icons).** The route works:
  1. Put the PNGs in one folder (Vectors 256 px files copied by name; SVG icons first turned into transparent 256 px PNGs with headless Edge: `msedge --headless=new --user-data-dir=<temp> --default-background-color=00000000 --window-size=256,256 --screenshot=<out.png> file:///<icon.svg>`; Roblox does not take SVG).
  2. Serve the folder on `127.0.0.1` (`python -m http.server <port> --bind 127.0.0.1`).
  3. `upload_image` with the `http://127.0.0.1:<port>/<Name>.png` URLs, about 25 per call (each call returned in seconds). It returns `rbxassetid://` ids at once.
  4. Save the ids straight away: the game keeps them in `IconMap` (`src/ReplicatedStorage/Shared/IconMap.luau`), and the vault copy is `06 Attachments/ui-icons/uploaded_icon_ids.json`.
- Upload 3 first to prove the route, then the rest, so a broken route never costs more than a few assets.

Related: [[Figma to Studio Import]], [[UI Icons]]
