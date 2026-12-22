---
tags: [roblox, engine-reference, sound]
---

# SoundService

Reference card for SoundService and `Sound` objects: music, sound effects, and 3D audio. Used on **both** sides; most UI and effect sounds should play on the **client**.

## What it's for
- `SoundService` holds global audio settings and is a good home for template sounds and `SoundGroup`s.
- `Sound` objects play the actual audio.
- Where a Sound is parented decides how it sounds:
  - Inside a **BasePart or Attachment**: 3D sound. Gets quieter with distance and comes from that spot.
  - In **SoundService, Workspace, or PlayerGui**: 2D sound. Same volume everywhere (music, UI clicks).

## Key API: SoundService

| Name | What it does |
|---|---|
| `SoundService:PlayLocalSound(sound)` | Plays a Sound only for this client, without moving it. Client. |
| `SoundService.AmbientReverb` | Echo effect for the whole game (`Enum.ReverbType`). |
| `SoundService.RolloffScale` | How fast 3D sounds fade with distance (global). |
| `SoundService.DistanceFactor` / `DopplerScale` | Global 3D audio tuning. |
| `SoundService.RespectFilteringEnabled` | When `true`, sounds played by a client are not heard by other players. Keep it on. |
| `SoundService:SetListener(listenerType, listener)` | Change where the "ears" are (camera, a part, a CFrame). Client. |

## Key API: Sound

| Name | What it does |
|---|---|
| `SoundId` | `"rbxassetid://123..."` of the audio. |
| `Volume` | Loudness (0 = silent). |
| `Looped` | Repeat forever (music, ambience). |
| `PlaybackSpeed` | Speed and pitch together (1 = normal). Small random changes make repeated effects sound less robotic. |
| `RollOffMinDistance` / `RollOffMaxDistance` / `RollOffMode` | 3D fade settings. |
| `SoundGroup` | Put sounds into groups (Music, SFX) so a settings slider can change a whole group's volume. |
| `Play()` / `Stop()` / `Pause()` / `Resume()` | Control playback. |
| `IsLoaded` / `Loaded` | Whether the audio has downloaded. `TimeLength` is 0 until it has. |
| `IsPlaying`, `TimePosition`, `TimeLength` | Playback info. |
| `Ended` | Event when it finishes (not fired for looped sounds). |

## Example: play a sound effect on the client
Put a template Sound named `Click` inside `SoundService` in Studio. `LocalScript` in `StarterPlayerScripts` or inside your UI.

```lua
local SoundService = game:GetService("SoundService")

local clickTemplate = SoundService:WaitForChild("Click") :: Sound

-- 2D UI sound, only this player hears it
local function playClick()
	SoundService:PlayLocalSound(clickTemplate)
end

-- 3D sound at a part, with a little pitch variety
local function playAt(part: BasePart, template: Sound)
	local sound = template:Clone()
	sound.PlaybackSpeed = 1 + (math.random() - 0.5) * 0.1
	sound.Parent = part
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
end
```

## Gotchas
- **Clean up cloned sounds.** Cloning a Sound for every hit or coin without destroying it leaks memory fast. Use `Ended:Once` to destroy, or reuse one Sound.
- **Who hears it:** a Sound played from a server Script is heard by everyone. A Sound played from a LocalScript is heard only by that player (with `RespectFilteringEnabled` on). Play UI clicks and personal effects on the client.
- **Audio permissions:** an audio asset only plays in your experience if you (or your group) own it or it is allowed for use. If a Sound is silent and the output shows a permission or load error, that's why.
- **Wait for loading** before reading `TimeLength`: `if not sound.IsLoaded then sound.Loaded:Wait() end`.
- **`Ended` never fires on looped sounds.** Stop them yourself.
- **Too many sounds at once** sound messy and cost performance. Limit overlapping copies of the same effect.
- **Music:** use one looping Sound per track in SoundService, fade it with [[TweenService]] on `Volume`, and put it in a `Music` SoundGroup so players can mute it.
- **Deprecated Sound members:** `MaxDistance`, `MinDistance` (use `RollOffMaxDistance`/`RollOffMinDistance`), `Pitch` (use `PlaybackSpeed`), `isPlaying`.
- **Newer audio API:** Roblox also has `AudioPlayer`, `AudioEmitter`, `AudioListener`, and `Wire` objects for advanced mixing and effects. The classic `Sound` object above is still fine for most games; check the Creator Docs before mixing the two.

## Related
- [[Sound Effects and Music]]
- [[Client vs Server]]
- [[TweenService]]
- [[Game Feel and Juice]]
