---
type: note
tags: [publishing, art, thumbnails]
status: active
---

# Store Art Guide

## Specs (from the Roblox docs)
| Item | Spec |
|---|---|
| Icon | Square, 512x512 minimum. Some places show it near 150x150, so check it small. Must pass moderation. |
| Thumbnails | 16:9, ideally 1920x1080 (other ratios get stretched). Up to 10 images/videos. Types: .jpg, .gif, .png, .tga, .bmp. |
| Personalization | Needs 2 to 5 active thumbnails; keep several active and test new ones with major updates |
| Videos | Real gameplay only, no voice-over, no ads or subjective claims; 3 uploads per month |

## Design rules
- **Show the game honestly.** Same art style and content as in-game.
- **Kid-friendly and readable at 150x150:** one clear subject, bold shape, bright saturated colors, high contrast against the background.
- **One idea per image.** Icon = the hero (character/pet/item). Thumbnails = gameplay moments: collecting, a big reward, friends together, the main area, the best pet/item.
- **Keep key content away from the bottom edge** of thumbnails (player count overlay) and away from clutter in corners.
- **Little or no text.** If used, big, short, high contrast.
- **Match the owner's style** (the chosen model style and UI style). Reuse the game's colors.
- **Make several** and refresh with major updates.

## Making them with the AI
1. **Studio route:** build a clean hero scene (final models, lighting preset, VFX bursts frozen mid-pop), hide UI, set a camera angle that is dramatic but honest, capture at 1920x1080 (16:9). Use the Studio screen capture tool for a quick draft.
2. **Blender route:** the vault already builds assets in Blender ([[Blender Builder Library]]); render the hero object or pet at 1920x1080 and for the icon at 1024x1024 with a transparent or colored backdrop, then place it over a screenshot background.
3. **Compose** icon/thumbnail layers in Figma (connected) using the UI style, export PNG, and check the icon at 150x150.
4. Get the owner's approval on every store image before uploading.

## Studio staging route (tested 2026-10-30, [[Make a Burger]] drafts)
Done in a Play test, so nothing is left in the place afterwards. Drafts: `06 Attachments/store-art/make-a-burger/drafts/`.
- **Late-game scene from the admin panel:** skip the tutorial, unlock all machines, max upgrades, fill trays, call a car; food only moves on the auto line while someone keeps loading it.
- **Hold the camera:** a client `BindToRenderStep` at a priority after the camera's, setting `CameraType = Scriptable` and the CFrame every frame (one `execute_luau` call resets the camera type when it ends).
- **First person hides your own body:** set `LocalTransparencyModifier = 0` every frame, and anchor the root at a set CFrame, since first person turns the avatar to face the camera.
- **Characters:** don't use the owner's or friends' avatars. `Players:CreateHumanoidModelFromDescription` with only body colours gives clean classic avatars (yellow/blue/green "noob", red, pink, purple). Pose them on the server with a standard R15 emote (cheer 507770677, wave 507770239, point 507770453), then `TimePosition` and `AdjustSpeed(0)`.
- **Faces:** these heads have `FaceControls`. Set them **on the client** every frame; values set on the server never showed. Happy: `JawDrop` 0.55, `Left/RightLipCornerPuller` 1, brow and lid raisers 0.7. Sad: `Left/RightLipCornerDown` 1, `InnerBrowRaiser` 1, `EyesLookDown` 0.5.
- **Clean frame:** disable every ScreenGui and `UserInputService.MouseIconEnabled`. Set always-on-top signs to `AlwaysOnTop = false`, or the capture skips them.
- **Props:** the game's own models (e.g. `ReplicatedStorage.Assets.Burger`) can be scaled with `Model:ScaleTo` for a hero shot.
- **Compose:** text and bursts were laid out on a design canvas over the captures, in the game's UI font (Montserrat Heavy with a thick dark outline).
- **A view you entered through a station:** read that station's camera part (e.g. `Restaurant.Cameras.SmashCam`). Note that `FieldOfView` stays at whatever an earlier hold set: the Make a Burger SMASH draft was really FOV 30.
- **Moving the avatar to use a prompt:** a held (anchored) avatar never reaches the server, so prompts fail its distance check. Unanchor it and `PivotTo` before pressing E.
- **Freezing moving visuals** (food on the belts) for a multi-shot capture: clone them anchored into a folder, then hide the originals every frame with `LocalTransparencyModifier = 1`.

## Full-size finals (tested 2026-10-30)
`screen_capture` gives 1088×612 at most, so finals use **tiles**:
1. Hold the camera at the final view and record its CFrame (`GetComponents`) and FOV in a shot JSON: `w`, `h`, `rows`, `cols`, `margin`, and `crop` for a tall slice of a split image.
2. `python -I tile_stitch.py plan <shot.json>` prints the tile cameras: the same position, narrower FOV, each turned toward one part of the frame. A 2×2 grid gives 0.9-1.0× detail at 1920×1080.
3. Set each tile, capture it, then run `stitch_shot.ps1 <shot.json> <out.png> <tiles…>`, which rebuilds the frame pixel by pixel. No seams: shots from one camera position line up exactly.
4. Write the text layer as a fixed-size HTML page beside the background, then render it with Edge: `msedge --headless --force-device-scale-factor=1 --window-size=1920,1080 --virtual-time-budget=10000 --screenshot=out.png file:///…`. Google Fonts load fine.
- Scripts: `06 Attachments/scripts/store-art/` (`tile_stitch.py`, `stitch_shot.ps1`, `img_raw.ps1`).
- Make a Burger finals: `06 Attachments/store-art/make-a-burger/finals/`, with text-free backgrounds and the shot JSON and HTML sources. Copy a background next to its HTML before re-rendering.
- Icons: one capture is enough. A centred 612×612 crop shown at 512×512 is sharp.

Related: [[Publishing and Analytics]], [[Launch Checklist]], [[VFX and Lighting]], [[Style Index]]
