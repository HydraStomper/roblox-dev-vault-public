---
tags: [roblox, engine-reference, lighting]
---

# Lighting

Reference card for the `Lighting` service: time of day, brightness, ambient color, fog, sky, and post effects. Set up in **Studio**; change from **server** (for everyone) or **client** (for one player).

## What it's for
- The overall look and mood of your game: bright and happy, dark and scary, sunset, night.
- Day/night cycles.
- Screen effects like bloom, color grading, blur (for menus), and sun rays.

## Key properties

| Name | What it does |
|---|---|
| `ClockTime` | Time of day as a number, 0 to 24 (12 = noon, 18 = sunset-ish). |
| `TimeOfDay` | Same thing as a string, `"14:30:00"`. |
| `Brightness` | Strength of sun/moon light. |
| `Ambient` | Light color in places the sun can't reach (indoors, shadows). |
| `OutdoorAmbient` | Light color in shadowed outdoor areas. |
| `ExposureCompensation` | Makes the whole image brighter or darker. |
| `EnvironmentDiffuseScale` / `EnvironmentSpecularScale` | How much the sky lights and reflects on objects. |
| `GlobalShadows` | Turns sun shadows on or off. |
| `ShadowSoftness` | How blurry shadow edges are. |
| `GeographicLatitude` | Changes the sun's path across the sky. |
| `FogColor` / `FogStart` / `FogEnd` | Simple distance fog (ignored when an `Atmosphere` exists). |
| `LightingStyle` | Overall style of lighting, `Enum.LightingStyle.Realistic` or `Soft`. Pick in Studio. |
| `PrioritizeLightingQuality` | Newer quality setting. Check the Creator Docs for how it trades quality and speed. |

Methods: `GetMinutesAfterMidnight()`, `SetMinutesAfterMidnight(minutes)`, `GetSunDirection()`, `GetMoonDirection()`.

## Objects you put inside Lighting

| Object | What it does |
|---|---|
| `Sky` | Skybox images, sun and moon size, star count. |
| `Atmosphere` | Realistic air: haze, glare, density, color. Replaces old fog. |
| `BloomEffect` | Glow around bright things. |
| `ColorCorrectionEffect` | Brightness, contrast, saturation, tint for the whole screen. |
| `SunRaysEffect` | Light shafts from the sun. |
| `DepthOfFieldEffect` | Blurs near or far things. |
| `BlurEffect` | Blurs the whole screen (nice behind menus). |

Clouds are a `Clouds` object inside `workspace.Terrain`, not Lighting.

## Example: day/night cycle
`Script` in `ServerScriptService`.

```lua
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local MINUTES_PER_FULL_DAY = 10 -- real minutes for 24 game hours
local HOURS_PER_SECOND = 24 / (MINUTES_PER_FULL_DAY * 60)

local elapsed = 0
RunService.Heartbeat:Connect(function(deltaTime: number)
	elapsed += deltaTime
	-- Only update a few times per second to limit network updates
	if elapsed < 0.25 then
		return
	end
	Lighting.ClockTime = (Lighting.ClockTime + HOURS_PER_SECOND * elapsed) % 24
	elapsed = 0
end)
```

Blur the screen while a menu is open (client only):

```lua
local Lighting = game:GetService("Lighting")
local blur = Instance.new("BlurEffect")
blur.Size = 16
blur.Parent = Lighting -- this LocalScript's change is only seen by this player
-- later: blur:Destroy()
```

## Gotchas
- **Server vs client:** Lighting changes made by the server replicate to everyone. Changes from a LocalScript only affect that player (good for menus, cutscenes, "you entered a cave" moods).
- **Per-player effects:** you can also parent post effects to `workspace.CurrentCamera` from the client.
- **Atmosphere overrides fog.** If `FogEnd` seems to do nothing, there's an `Atmosphere` object in Lighting.
- **Day/night on the server** updates `ClockTime` for everyone. Updating every frame is wasteful; a few times per second looks smooth enough. For perfectly smooth skies, sync a start time and run the cycle on each client.
- **Night is too dark** on many phones. Keep `Ambient`/`OutdoorAmbient` high enough that players can still see at night.
- **Too many effects** (strong bloom, high blur, heavy depth of field) look bad on small screens and cost performance. Keep it subtle.
- **Shadows and lots of lights** (PointLight, SpotLight) cost performance, especially on mobile. Turn off `Shadows` on small decorative lights.
- **Deprecated:** `Lighting.Technology`, `Outlines`, `ShadowColor`. Lighting quality is now controlled by `LightingStyle` and `PrioritizeLightingQuality`; check the Creator Docs for exact behavior.

## Related
- [[Lighting Presets]]
- [[Map Layout Rules]]
- [[Performance and Streaming]]
- [[Terrain]]
