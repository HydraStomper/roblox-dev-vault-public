---
type: note
---

# 3D Capability Matrix (Phases 1-3, draft v1, 2026-11-14)

Status key: TESTED = I called it live this session (read-only). DOC = from tool schema only, not run.

## Servers

| Server | State | Purpose |
|---|---|---|
| blender | LIVE (TESTED get_scene_info) | Scene-graph control of open Blender: objects, modifiers, materials/nodes, lights, keyframes, render, python |
| blender_assets | LIVE (TESTED search) | Free asset search/download: Poly Haven, ambientCG, BlenderKit |
| sozai | LIVE (TESTED search) | Local index of 38,943 free assets w/ real-world size in m: Poly Haven, ambientCG, Kenney, Quaternius, KayKit, PolygonalMind, OpenSourceAvatars, NASA, Megascans |
| Roblox_Studio | LIVE (TESTED list_roblox_studios) | Drive open Studio: Luau exec, script edit, asset insert, AI gen (mesh/texture/material/animation/avatar/scene), Open Cloud, play/input |
| 3d-assets | FAILED: CONNECTION_CLOSED | Unknown purpose; cannot inventory. Needs user fix/restart |
| claude-in-chrome / Browser pane / playwright / chrome-devtools | available | Web: browse asset sites, view thumbnails/docs |
| Others (Canva, Shopify, bio, etc.) | irrelevant to 3D | ignore |

## Tools

### blender (48 tools; DOC unless noted)
| Tool | Does | Notes |
|---|---|---|
| get_scene_info (TESTED) / list_scenes / list_objects / get_object_info / list_materials / list_modifiers / list_shader_nodes | Read | get_scene_info returns object names+types only, no transforms |
| create_object / create_objects_batch / create_object_grid | Create primitives (cube, sphere, cylinder, plane, cone, torus, camera, light, empty) | no custom mesh creation -> use execute_python |
| duplicate_object / delete_objects / parent_objects / transform_object / select_objects / look_at | Modify | transform rotation = Euler radians |
| add/configure/apply/remove_modifier (+_batch) | Modifier stack | type strings e.g. SUBSURF, BEVEL, DECIMATE |
| create_material / set_material_property / assign_material(s_batch) | Principled BSDF only: base_color, metallic, roughness, emission, alpha | no texture maps via these |
| add_shader_node / connect_nodes / set_node_value / remove_node | Node graph editing | texture wiring possible, image load needs python |
| configure_light / set_world_settings / set_render_settings / set_active_camera | Scene setup | engine: CYCLES, BLENDER_EEVEE_NEXT, BLENDER_WORKBENCH |
| insert_keyframe / delete_keyframe / set_current_frame / set_frame_range / set_fps | Animation | transform+visibility paths only |
| render_image / screenshot_viewport | Output PNG to path | render blocks Blender main thread; screenshot needs a VIEW_3D area |
| execute_python | Arbitrary bpy | Restricted by default (no fs/os/network) unless add-on Unrestricted (YOLO) enabled. UNKNOWN which mode is on: test before relying on FBX/GLB export |

No dedicated export/import tool. Export to FBX/GLB goes through execute_python (needs unrestricted mode for file writes).

### blender_assets (2 tools)
| Tool | Does | Notes |
|---|---|---|
| search_free_assets (TESTED) | query, kind model/material/hdri/any, sources, limit<=25 | returns license+thumbnail; BlenderKit licence = no resale/sharing of file |
| download_free_asset | Download to local cache; returns blender_python to append into scene | needs a Blender python-exec tool; unrestricted mode likely needed |

### sozai (5 tools)
| Tool | Does | Notes |
|---|---|---|
| search_assets (TESTED) | Rich filters: kind, source, style, size_m, height, polycount, rigged, animated, tileable, redistributable_only | semantic search OFF (keyword only). Optional 600 MB setup needs user OK |
| view_assets | Thumbnails, up to 8 | |
| get_asset | Full record, licence, files | |
| fetch_asset | Download .glb / PBR map folder / HDRI to a folder; appends CREDITS.md | Megascans NOT fetchable (Fab link only). Poly Haven needs "Powered by Poly Haven" credit |
| update_index | Rebuild index | |

Best for game assets: sozai (real metre sizes, polycount, lowpoly style, GLB output, redistributable flag). blender_assets overlaps on Poly Haven/ambientCG; adds BlenderKit and Blender-ready import code.

### Roblox_Studio (selected; all need studio_id)
Live studio: id 7c473bf3-8033-41d8-8627-d9067d05405e, place <place id>, mode Edit.

| Group | Tools | Notes |
|---|---|---|
| Inspect | list_roblox_studios (TESTED), get_studio_state, search_game_tree, inspect_instance, screen_capture, get_console_output | |
| Code | execute_luau (Edit/Client/Server), multi_edit, script_read/search/grep | execute_luau freezes Studio until yield: chunk with task.wait() |
| Assets | search_asset (Creator Store/inventory), insert_asset, upload_image, store_image | cross-owner inserts need user consent |
| Import pipeline | skill rbx-import-asset: export FBX/GLB from Blender -> open_cloud_invoke POST /assets/v1/assets (files multipart, 5 files x 20 MB max, formats bmp fbx flac glb gltf jpg mov mp3 mp4 ogg png rbxm tga wav) -> poll operation -> insert_asset | upload dir must be approved in MCP Permissions; scopes asset:read, asset:write |
| AI generation | generate_mesh (<=20000 tris, optional parts), generate_procedural_model, generate_texture, generate_material (MaterialVariant), generate_scene, generate_animation, generate_avatar, auto_setup_avatar (R15), segment_mesh | long-running; use async=true + wait_job_finished |
| Playtest | start_stop_play, user_keyboard_input, user_mouse_input, character_navigation | |
| Cloud | open_cloud_invoke, save_place (no publish) | |
| Docs/skills | http_get (create.roblox.com/docs only), skill (13 rbx-* skills), create/edit/list skills | |

## Overlaps / redundancy
- Free asset search: sozai vs blender_assets (Poly Haven, ambientCG both). Prefer sozai for size-aware game assets; blender_assets for BlenderKit or auto Blender import snippet.
- Geometry creation: blender primitives+execute_python (precise, existing pipeline) vs Roblox generate_mesh/generate_procedural_model (AI, quick, tri cap 20k, less control).
- Texturing: Roblox generate_texture/generate_material (in-engine) vs Blender node tools (offline).

## Blender -> Roblox workflow (documented, not yet run this session)
1. Build/fetch asset (Blender or sozai GLB) at real scale (1 Blender m ~ 3.57 studs; project previously used 4.0 scale, check vault notes).
2. Export FBX/GLB via execute_python.
3. rbx-import-asset skill: upload via open_cloud_invoke, poll, insert_asset.
4. Verify scale, orientation, anchoring, textures with inspect_instance + screen_capture.

## Test results (2026-11-14, all read-only or scratch-only)
| Test | Result |
|---|---|
| blender execute_python | TESTED: Blender 5.3.0, mode = unrestricted, `import os` works -> FBX/GLB export and file writes possible |
| sozai fetch_asset quaternius:...Crate_Wooden | FAILED: Quaternius/Kenney-style kits need local download + `sozai ingest <source> <folder>`. Search lists them but fetch does not work without ingest |
| sozai fetch_asset polyhaven:wooden_crate_01 (web/1k) | TESTED OK: 1k GLB written to fetch-test/, size_m [0.825,0.35,0.41], CC0, CREDITS.md auto-written |
| Open Cloud probe asset:read + asset:write | TESTED OK: 200. Universe <universe id> (private, "Untitled Experience"). Both scopes granted |
| Upload directory approval | UNKNOWN: cannot be probed; ask user before first upload |
| Roblox skills rbx-import-asset, rbx-permissions | READ. Import = export -> upload (permanent asset!) -> insert -> verify scale/rotation/anchor/textures. GLB in metres arrives ~3.57x too small; FBX often 28x too big; imported parts unanchored |
| Not tested (side effects) | Real upload, insert_asset, Blender export, any generate_* tool |

Upload test (2026-11-14): BLOCKED, then skipped by user. open_cloud_invoke refused the GLB: folder not in approved upload directories (Assistant Settings -> MCP Permissions). Nothing uploaded. Creator = user <second account id>. To run later: approve a folder, fetch/export GLB into it, then follow rbx-import-asset. Upload is permanent.

Fetch caveat: sozai catalogue lists assets from kits that are not on disk; prefer polyhaven/ambientcg ids for fetch_asset, or ingest kits first.

## Known gaps / next tests (safe order)
1. blender execute_python mode: run read-only `__result__ = bpy.app.version_string` then a harmless `import os` to detect restricted vs YOLO.
2. fetch_asset a tiny CC0 GLB into a scratch folder; no scene changes.
3. Roblox: call skill rbx-import-asset, rbx-permissions; check Open Cloud scopes granted (read-only GET).
4. 3d-assets server: user must repair; purpose unknown.
5. Read official README/docs for sozai-search-mcp and blender MCP addon (Phase 2 not done; only schemas read).

## Observed project state (read-only)
- Blender open scene "Scene": 48 mesh objects, bridge/tunnel kit (L11a/b/c BridgeEnd/Ramp/Span, K11_SeaTee, L03/L04 TunnelMouth). Do not modify without asking.
- Studio place <place id> open in Edit mode.
