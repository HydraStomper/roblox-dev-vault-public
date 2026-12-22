---
type: project
tags: [project, alexandria, audio, plan]
status: built-awaiting-audition
---

# Alexandria Audio Plan

Project: [[Alexandria Driving Game]]. Rules: [[Audio]], [[Sound Library]], [[Game Feel]], [[Kids Audience Rules]], [[Performance]]. Runs next to [[Alexandria Visual Overhaul]] (that note owns the look; this one owns the sound).

## Why
The game now looks modern (UI, map, cars), but sounds like 2017. Measured 2026-11-19 (code read, not heard):
- UI sounds, coin/fare sounds, engine loop (pitch and volume already follow speed, `VehicleController`), skid, turbo whoosh, door, horn, friend horn and a two-station radio (only while seated) exist.
- Missing: ambient world sound, any music outside the car (lobby, menus, showrooms), a win sting for Checkpoint and Racing, bike-specific sounds, tram/traffic/crowd life, a Music/SFX volume slider (Settings has switches only).
- Known defects: "Fanfare" is a 170 s track (the vault already says to use a short sting); door, horn and friend horn were picked by name and never heard; the owner has never auditioned any sound.
- The AI cannot listen. Every pick is verified by name, length and load test only, then the owner auditions once.

## Sound identity (one line)
**Sunny sea-front taxi ride:** warm, bright, friendly. Light percussion (darbuka, tambourine, hand claps), plucked strings (oud, qanun) and a soft ney or flute over a simple modern beat. Instrumental only. Never harsh, never loud, never spooky ([[Kids Audience Rules]]). Brief rules still win: no outside/famous music, no Arabic text anywhere.

## Layers (what the player hears, in order of importance)
| Layer | Role | Group | Level |
|---|---|---|---|
| 1. Driving feel | Engine, skid, turbo, horn, bumps, bike wheelie, landing | SFX | the loudest world layer; must always be clear |
| 2. Reward and UI | Fare, coins (rising pitch), purchase, level up, win sting, notify | UI | 0.4 to 0.7, ducks music |
| 3. Music | Lobby/menu loop, Free Roam radio, Checkpoint, Racing, win/lose stings | Music | 0.25 to 0.35 |
| 4. Ambient beds | Waves and gulls on the Corniche, city hum, tram bell, park birds | Ambient (new group) | 0.1 to 0.2, never covers the engine |

## Ambient zones (5 beds, not 12: fewer, perfect)
| Zone | Bed | One-shots (random, 8 to 25 s apart) |
|---|---|---|
| Corniche / sea front | gentle waves, soft breeze | gull cry, distant horn |
| Old harbour / Qaitbay | water lap, rope and boats | gull, bell |
| City streets (Raml, Sidi Gaber, Smouha) | soft traffic hum | far horn, voices murmur, tram bell near Raml |
| Montaza gardens | birds, leaves, fountain | bird call |
| Bridges / open road | wind | none |
Design: one Sound per bed that is kept playing, only its Volume is tweened (equal-power crossfade, 1.5 s, hysteresis so edges do not flicker); zone found by a 4 Hz distance check to a few anchor points in the map (no hundreds of emitters). One-shots from a fixed pool of 4 voices (no `Instance.new` per play).

## Music plan
| Track | Where | Feel | Length |
|---|---|---|---|
| Lobby/Menu loop | lobby, Showroom, Store | welcoming, bouncy | 60 to 120 s loop |
| Radio 1 Sunny Chill | Free Roam in the car (exists, re-judge) | relaxed sea-front | loop |
| Radio 2 Upbeat | Free Roam in the car (exists, re-judge) | dance-pop | loop |
| Radio 3 Baladi Groove (new) | Free Roam in the car | darbuka + oud, instrumental | loop |
| Checkpoint | shift in progress | light, a bit tense but playful | loop |
| Racing | race countdown to finish | fast, driving | loop |
| Win sting / Lose sting | race end, checkpoint verdict, shift end | 2 to 4 s each | one-shot |
The radio stays a player choice (CHILL / UPBEAT / BALADI / OFF). Music dips to 50% under reward sounds (already built in `RadioController`, reuse its `DUCK` idea in one shared place).

## Sound inventory (new or replaced)
- Driving: bike engine (smaller, higher), bike wheelie whoosh, landing thud, soft bump on kerb, brake hiss, passenger door open + close (replace unheard pick), horn (re-pick), tyre skid on dirt if any.
- Taxi job: pickup ding, "meter running" soft tick loop, drop-off cash chime with rising pitch for combos, fuel pump click, low-fuel soft warning, tow whoosh.
- Rewards: short Fanfare (2 s) in place of the 170 s one, sticker pop, gift open sparkle, daily claim, 7-star week bonus.
- World life: tram bell + rumble near the tram line, gulls, crowd murmur at stations, lamp post/bench bonk (exists).
- Checkpoint: stamp thump, ticket tear, "wave on" whoosh, wrong verdict buzz (soft, not scary).
- Racing: 3-2-1 beeps (+ higher GO), lap ding, final lap sting.

## Where it lives in code (no frameworks, plain ModuleScripts)
- `Shared.SoundIds`: one table for every id (add `Ambient` group and per-entry `loop`, `zone`, `credit`).
- `Shared.SoundKit`: add 3 small features: an `Ambient` group, `SetGroupVolume` curve (squared so the slider works below half), and a one-shot voice pool with a cap (about 8 at once on phones).
- New `AmbientController` (client): zone check at 4 Hz, bed crossfades, one-shot scheduler.
- New `MusicDirector` (client): one owner of music per mode (lobby/menu, Free Roam radio, Checkpoint, Racing) and stings, replacing music calls scattered in controllers; `RadioController` keeps the button and asks the director.
- `SettingsController`: add Music and Sound sliders (saved in the existing `Settings` remote).
- `VehicleController`: bike variant of the engine loop, landing/bump hooks. Server-only sounds (door, horn) stay on the server, volume set once.
- Register the two new controllers in `PlaceConfig` per mode (Ambient: FreeRoam, Bike; Music: all).
- Every runtime Sound gets a `SoundGroup` (the vault's most common audio bug).
Owner of these files: this plan's session. Do not edit `UITheme`/`UIKit` look code (UI overhaul session owns it); only the sound calls inside them.

## How sounds are found and vetted
1. Search with the Studio `search_asset` / Creator Store audio search, filters: verified creators, duration window, tag. Prefer Roblox-licensed libraries (APMOfficial, Pro Sound Effects) because they are allowed in games and known to load.
2. Per candidate, check: asset type Audio, name, length, loads in a Play test (SoundCheck snippet in [[Sound Library]]), creator.
3. Record every pick in `SoundIds` with name, creator and length in a comment, and in an **Audition sheet** (a numbered list in this note: id, name, where it plays, a test command).
4. The owner listens once and answers "keep" or "swap N". Log the reaction in [[Taste Log]].
5. Nothing is called final until step 4. Unvetted ids never ship in a public update.
Fallback if the Creator Store gives nothing good: generate or synthesize simple sounds (the Studio audio-generation tools if present, or procedural Luau/ffmpeg for beeps and ticks) and upload them under the owner's account only with the owner's yes.

## Mix and phone rules
- Levels in the layer table; peak never near 1.0; engine always audible over ambient and music.
- Test on phone speaker and headphones (owner), and at 30 FPS on the low-end phone budget: audio adds no per-frame work except engine pitch and the 4 Hz zone check.
- Cap simultaneous sounds (about 24 playing, 8 one-shots). Stream long tracks; preload only UI, engine and top rewards on the loading screen (`ContentProvider:PreloadAsync`).
- Settings: Music slider, Sound slider, both saved. Muting music never mutes the engine.
- Fairness: no sound is used to push spending.

## Phases (each ends: Play test, save place, commit and push)
| # | Phase | Output | Check |
|---|---|---|---|
| 1 | **Foundation** | SoundKit additions, Ambient group, sliders in Settings, ids moved to one table, replace "Fanfare" with a short sting | Studio Play: sliders change volume, no console errors, SoundCheck lists load results |
| 2 | **Driving and job sounds** | bike engine, landing, door, horn, pickup/drop/fuel sounds, taxi meter tick | drive test of car and bike, nothing double-plays or loops forever |
| 3 | **Ambient** | 5 zone beds + one-shots, `AmbientController` | walk and drive through each zone, crossfade without pops, engine still clear |
| 4 | **Music** | `MusicDirector`, lobby loop, Baladi radio, Checkpoint, Racing, stings | switch modes, music changes in 1.5 s and ducks under rewards |
| 5 | **Audition and tune** | numbered audition sheet, owner feedback, swaps, final mix pass, phone check | owner says keep/swap; Taste Log entry |
| 6 | **Docs** | fold new patterns (ambient zones, director, voice pool) into [[Audio]] and [[Sound Library]] | notes updated, wikilinks kept |

## Phase 1 result (2026-11-20)
Done in Studio and the repo (place save timed out repeatedly; re-save before the next phase):
- `SoundKit`: shared groups (SFX, UI, Music, Ambient, plus Music > Duck), squared slider curve, `Duck()` for reward dips, SFX cap of 8 per kit. `RadioController` now calls `Duck` instead of touching the Music group.
- `SoundIds`: "Fanfare" is now a 3.66 s sting (`1848281810`, APMOfficial, loads; not yet auditioned).
- Settings: MUSIC and SOUND sliders (tenths, drag, saved on release as `{ key, vol }`); `PlayerData` stores `musicVol` / `sfxVol` and rejects values outside 0..1.
- Play test: sliders set groups (0.5 -> 0.25, 0.3 -> 0.09), duck leaves the slider alone, invalid vol rejected, 8 of 12 rapid SFX played, no errors from our scripts. Radio tracks load (134 s, 171 s).
- Not checked: how the panel looks (screenshot timed out; layout measured only), the sound itself, touch dragging on a real phone.

## Phase 2 result (2026-11-20, partial)
Place saved as v367 (phase 1 and 2 together; Studio had reloaded and lost the unsaved phase 1 edits, re-applied from the repo).
- Done: bike engine (same loop, higher and quieter), landing thud (bonk, volume by air time; Play test: one thud at 0.54 after a jump), low-fuel chime (`LowFuel`, Notify sound pitched down, every 6 s). Car engine unchanged (pitch 0.7 to 1.28 under throttle).
- Not tested: the low-fuel chime (the test harness gets its own copy of `DriveInput`, so fuel could not be forced; the code compiled and ran with no errors) and the bike engine on a real bike.
- Search retried (worked): door swapped to Pro Sound Effects "Audi Car Door Movement Opening Closing 5" (9113205539, 0.65 s); horn (9114402335, 0.60 s) and friend horn (2.19 s) kept, all load in Play. LowFuel now the short bubble pop (the Notify chime was 2.2 s, too long). Still unheard.
- Not done: pickup, fuel-pump and meter-tick sounds (Pop and Purchase already cover pickup and payout).

## Phase 3 result (2026-11-20)
`AmbientController` (client, FreeRoam and Bike) is in Studio and the repo, registered in `PlaceConfig`. Simplified from the plan: three beds instead of five (harbour merged into sea, bridges/wind skipped).
- Beds (2D loops, volume by zone, paused at zero, eased over 1 s, zone check 4 Hz): sea "Soothing ocean waves" (DistrokidOfficial, 143 s) full on the shore road z <= -2050 fading to nothing at z = -1750; city "Traffic Ca 3 (SFX)" (Pro Sound Effects, 56 s) everywhere, quieter by the sea; park "Morning Birds 1 (SFX)" (36 s) within 350 studs of the Memorial Park.
- One-shots: gulls (two Pro Sound Effects clips, 3.5 s and 6 s, every 8 to 25 s near the sea), tram bell ("Tram bell 2", 1.4 s, every 20 to 40 s within 300 studs of Raml Station and the railway square tram stop).
- Play test: all six ids load; shore gave sea 0.22 / city 0.06, inland city 0.14 only, park birds 0.20 + sea 0.22; gulls and bell both played in the Ambient group (the SOUND slider reaches them).
- Not checked: how it sounds (levels are guesses), the real car with the engine on top (engine should stay clear; confirm by ear), phone performance, Bike mode.

## Phase 4 result (2026-11-20)
`MusicDirector` (client, Lobby / Checkpoint / Racing) plus a third radio station, in Studio and the repo.
- Radio: CHILL -> UPBEAT -> BALADI -> OFF. Baladi = "Arabian Souk (C)" (APMOfficial, 63 s), picked by title only; saved as `radioBal` in PlayerData.
- Director: Lobby loop "Playtime" (105 s); Checkpoint loop "Playing it Straight (c)" (144 s, quirky pizzicato); Racing loop "Best Of Friends" (61 s) from GO until Finish/Ended. While one plays, the player attribute `MusicLock` silences the radio and it resumes after.
- Play test: lobby loop plays in Music > Duck at 0.3; all four new tracks load; in Free Roam the radio started on Chill, switched to Baladi, went silent under `MusicLock`, resumed on unlock.
- Not done / not checked: win and lose stings (Fanfare stays), a Free Roam menu loop (Free Roam is the hub, music there is the radio only), real race and checkpoint runs with the music, how any of it sounds (all picks are by title or description). Racing music is a bright indie track, the heavier rock candidates were skipped as too harsh for kids.

## Phase 5 result (2026-11-21)
Prepared, waiting for the owner: [[Alexandria Audio Audition Sheet]] lists all 33 sounds (number, id, where heard, group, level, source) in listening order (driving first), with a Command Bar script (`A(n)`, `ALL()`, `STOP()`) that plays them with labels, and a Verdict column. Owner answers "keep 1-20, swap 5, 12"; swaps happen in `SoundIds` and the result is logged in [[Taste Log]].
- Mix pass by numbers only (cannot hear): ambience lowered so the engine stays clear: sea 0.22 -> 0.14, city 0.14 -> 0.08, park 0.2 -> 0.12, gulls and tram bell 0.3 -> 0.25. Engine idles at 0.25 (no group) so the sea at the shore is about 5 dB under it.
- Open: the owner's listening pass, phone-speaker check, and any swaps it produces. Phase 6 (docs) can run now.

## Phase 6 result (2026-11-21)
Docs folded in: [[Audio]] (four shared groups, sliders, ambient beds, mode music and `MusicLock`, owner audition process) and [[Sound Library]] (shared groups and `Duck`, squared slider curve, SFX cap, search tips, the Alexandria picks). The generic `06 Attachments/scripts/scripting/SoundKit.luau` now matches the Alexandria version (it was a strict subset). Games that already copied the old SoundKit are unchanged.
**Status:** all six phases built. Remaining work is the owner's listening pass ([[Alexandria Audio Audition Sheet]]) and the swaps it produces; stings for race and checkpoint results, a Free Roam menu loop, bridge wind and engine variety per car are later ideas.

## Risks
- Cannot listen: mitigated by the audition sheet. Biggest risk is a track that fits the name but not the vibe.
- Creator Store audio can be removed or fail to load in a live server: keep a fallback id per key sound and warn once, never error.
- Audio privacy: only ids that load in a Play test in this place count; re-check after publish.
- Studio drops (happened twice): save before each Play, re-check edits after reconnect.
- Two sessions touching the same scripts: this plan edits only the files listed above.

## Out of scope
Voice acting, text-to-speech, licensed or famous music, Arabic speech or text, dynamic music layering per speed (maybe later), spatial audio for every passer-by car (traffic engine hum can be added later if the phone budget allows).
