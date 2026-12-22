---
type: area
tags: [area, vfx, lighting]
status: active
---

# VFX and Lighting

Lighting sets the mood and the art style; VFX makes actions feel rewarding. Both must stay light enough for phones ([[Performance]]) and support [[Game Feel]].

## Principles
- **Lighting follows the chosen art style** (owner decision: no single default look). Pick or tune a preset per style after [[Style Selection Round]]. See [[Lighting Presets]].
- **Technology default: ShadowMap.** Good looks, runs well on phones. Set `Lighting.Technology` in Studio Properties (it cannot be set from game scripts). Future is heavier; use it only if the owner asks and the game is light.
- **Readable first.** Bright, clear lighting so kids can read the scene; contrast between player, interactables and background.
- **Post effects are subtle:** light bloom, small saturation boost, thin atmosphere. No heavy blur or strong tints on a kids game.
- **Light budget:** few dynamic lights, shadows only on the main sun and key lights, small decorative lights have `Shadows` off. Prefer emissive parts (Neon) or baked-looking color over many PointLights.
- **VFX answers an action.** Burst on collect, sell, hit, upgrade, level up, open, unlock. Short (under about 1.5 s), bright, readable ([[VFX Library]]).
- **Interactables glow when usable:** highlight on proximity/hover, gentle pulse when ready to claim ([[VFX Library]], [[Game Feel]]).
- **Cap effects:** `VFXKit` limits simultaneous bursts (default 24). Fewer particles on mobile.
- **Client-side only:** play VFX on the client from a server event name + position, never replicate big effects as Instances.
- **Match the style:** Swap particle textures to fit the art style (soft sparkles for Glossy Soft 3D, square pixels for Voxel).

## Particle budget rules
- Burst presets use `Rate = 0` and `Emit(count)`, no always-on emitters except small ambient ones.
- Keep `Lifetime` short, sizes small, avoid huge overlapping transparent particles (overdraw cost on phones).
- Ambient (fireflies, dust, leaves): one low-rate emitter per zone, disabled when the player is far.

## Notes in this area
- [[Lighting Presets]] - presets, mapping to styles, tested module
- [[VFX Library]] - particle bursts and interact effects, tested modules

Related: [[Audio]], [[Game Feel]], [[Models and Building]], [[Style Index]]
