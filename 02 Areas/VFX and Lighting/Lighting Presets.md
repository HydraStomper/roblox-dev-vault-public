---
type: note
tags: [lighting, code, library]
status: active
---

# Lighting Presets

Source `06 Attachments/scripts/scripting/LightingKit.luau` (server, run once at startup). `LightingKit.Apply("BrightCartoon")` sets the lighting properties and rebuilds the post effects (Atmosphere, Bloom, ColorCorrection, SunRays) as children tagged `LK_`. Re-applying replaces them, so it is safe to switch presets (for example day to night).

## Set Technology in Studio
`Lighting.Technology` is not settable from scripts. Select Lighting in Studio, set **Technology = ShadowMap** (default for phones). Future is heavier.

## Presets and which style to start from
| Preset | Mood | Start with styles |
|---|---|---|
| BrightCartoon | Sunny, clean, saturated | Glossy Soft 3D, Cartoon Furniture, Voxel Pixel Items |
| SoftPastel | Soft, dreamy, gentle shadows | Glossy Soft 3D, Stylized Painted Crystal |
| CleanLowPoly | Flat, crisp, low reflections | Low Poly Hex Island, Low Poly Kitchen |
| WarmSunset | Golden hour, cozy | Stylized Fantasy Tavern, Low Poly Medieval Tavern |
| NightMagic | Dark blue, glowing bloom | Stylized Painted Magic Ring, Stylized Painted Crystal (night areas) |

These are starting points. After the owner picks styles, tune values by eye in Studio on a phone-size viewport and record the final numbers in the project note.

## Tuning guide
- **Too flat:** raise `Brightness` or lower `Ambient`; raise `ShadowSoftness` for softer, kinder shadows.
- **Too dark for kids:** raise `Ambient`/`OutdoorAmbient` and `ExposureCompensation`.
- **Washed out:** lower Atmosphere `Density`/`Haze`, raise ColorCorrection `Contrast`.
- **Hard glow/blinding:** raise Bloom `Threshold`, lower `Intensity`.
- **Per-area mood:** call `LightingKit.Apply` when entering an area, or tween `ClockTime`/colors manually for smooth transitions (never snap).

## Tested
All 5 presets: every Lighting property name exists and has the right value type (checked against the real Lighting service by reading, nothing changed); all effects created with valid properties; applying a preset twice leaves no duplicate effects; unknown preset returns false. Not tested: how the presets look in a scene (needs the owner's eye and a Studio viewport) and applying to the live Lighting service.

```lua
--!strict
-- LightingKit (SERVER, once at startup): apply a lighting preset and its post effects.
-- NOTE: Lighting.Technology (ShadowMap/Future/Voxel) cannot be set by game scripts. Set it in Studio's Properties.
-- Presets are starting points: tune per art style (Style Selection Round).
local LightingKit = {}

type Preset = {
	lighting: { [string]: any },
	atmosphere: { [string]: any }?,
	bloom: { [string]: any }?,
	color: { [string]: any }?,
	sunRays: { [string]: any }?,
}

local C = Color3.fromRGB
LightingKit.Presets = {
	BrightCartoon = {
		lighting = { Ambient = C(140, 140, 150), OutdoorAmbient = C(165, 165, 175), Brightness = 3, ClockTime = 14, ColorShift_Top = C(255, 245, 225),
			EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.2, ExposureCompensation = 0.1, GlobalShadows = true, ShadowSoftness = 0.35 },
		atmosphere = { Density = 0.2, Offset = 0.1, Color = C(199, 214, 235), Decay = C(200, 210, 230), Glare = 0, Haze = 0.4 },
		bloom = { Intensity = 0.25, Size = 20, Threshold = 1.2 },
		color = { Brightness = 0, Contrast = 0.06, Saturation = 0.2, TintColor = C(255, 255, 255) },
		sunRays = { Intensity = 0.04, Spread = 0.6 },
	},
	SoftPastel = {
		lighting = { Ambient = C(170, 165, 180), OutdoorAmbient = C(185, 180, 195), Brightness = 2.4, ClockTime = 15, ColorShift_Top = C(255, 235, 230),
			EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.15, ExposureCompensation = 0.2, GlobalShadows = true, ShadowSoftness = 0.6 },
		atmosphere = { Density = 0.3, Offset = 0.15, Color = C(230, 215, 235), Decay = C(235, 210, 225), Glare = 0, Haze = 0.6 },
		bloom = { Intensity = 0.35, Size = 28, Threshold = 1.0 },
		color = { Brightness = 0.02, Contrast = 0, Saturation = 0.1, TintColor = C(255, 245, 250) },
	},
	CleanLowPoly = {
		lighting = { Ambient = C(120, 125, 140), OutdoorAmbient = C(150, 155, 170), Brightness = 3.2, ClockTime = 13, ColorShift_Top = C(255, 250, 235),
			EnvironmentDiffuseScale = 0.4, EnvironmentSpecularScale = 0.1, ExposureCompensation = 0, GlobalShadows = true, ShadowSoftness = 0.2 },
		atmosphere = { Density = 0.15, Offset = 0, Color = C(190, 210, 235), Decay = C(190, 200, 220), Glare = 0, Haze = 0.3 },
		bloom = { Intensity = 0.15, Size = 16, Threshold = 1.3 },
		color = { Brightness = 0, Contrast = 0.1, Saturation = 0.25, TintColor = C(255, 255, 255) },
	},
	WarmSunset = {
		lighting = { Ambient = C(120, 100, 105), OutdoorAmbient = C(150, 120, 120), Brightness = 2.6, ClockTime = 17.6, ColorShift_Top = C(255, 190, 140),
			EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.2, ExposureCompensation = 0, GlobalShadows = true, ShadowSoftness = 0.4 },
		atmosphere = { Density = 0.35, Offset = 0.2, Color = C(255, 200, 160), Decay = C(255, 150, 110), Glare = 0.4, Haze = 1 },
		bloom = { Intensity = 0.4, Size = 24, Threshold = 1.0 },
		color = { Brightness = 0, Contrast = 0.05, Saturation = 0.15, TintColor = C(255, 240, 225) },
		sunRays = { Intensity = 0.1, Spread = 0.8 },
	},
	NightMagic = {
		lighting = { Ambient = C(50, 55, 90), OutdoorAmbient = C(60, 65, 105), Brightness = 1.2, ClockTime = 0, ColorShift_Top = C(120, 140, 255),
			EnvironmentDiffuseScale = 0.3, EnvironmentSpecularScale = 0.2, ExposureCompensation = 0.3, GlobalShadows = true, ShadowSoftness = 0.5 },
		atmosphere = { Density = 0.35, Offset = 0, Color = C(60, 70, 120), Decay = C(40, 40, 90), Glare = 0, Haze = 1.2 },
		bloom = { Intensity = 0.7, Size = 30, Threshold = 0.8 },
		color = { Brightness = 0, Contrast = 0.1, Saturation = 0.1, TintColor = C(225, 230, 255) },
	},
} :: { [string]: Preset }

local function applyProps(inst: any, props: { [string]: any }?)
	if not props then return end
	for k, v in props do inst[k] = v end
end

-- lighting: the Lighting service (default game.Lighting). effectsParent: where post effects go (default the same).
function LightingKit.Apply(presetName: string, lighting: any?, effectsParent: Instance?): boolean
	local preset: Preset? = LightingKit.Presets[presetName]
	if not preset then warn("[LightingKit] unknown preset " .. presetName) return false end
	local L: any = lighting or game:GetService("Lighting")
	local host: Instance = effectsParent or L
	applyProps(L, preset.lighting)
	for _, child in host:GetChildren() do
		if string.sub(child.Name, 1, 3) == "LK_" then child:Destroy() end
	end
	local function effect(class: string, props: { [string]: any }?)
		if not props then return end
		local e = Instance.new(class)
		e.Name = "LK_" .. class
		applyProps(e, props)
		e.Parent = host
	end
	effect("Atmosphere", preset.atmosphere)
	effect("BloomEffect", preset.bloom)
	effect("ColorCorrectionEffect", preset.color)
	effect("SunRaysEffect", preset.sunRays)
	return true
end

return LightingKit
```

Related: [[VFX and Lighting]], [[Style Selection Round]], [[Performance]]
