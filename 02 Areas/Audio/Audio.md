---
type: area
tags: [area, audio]
status: active
---

# Audio

Sound is half of game feel. A tap that clicks, a coin that chimes and a level up that sings make the same game feel twice as good ([[Game Feel]]). Audio for kids must be friendly, clear and never harsh or loud.

## Rules
- **Every action has a sound.** Buttons, collects, purchases, errors, rewards, level ups, opening/closing menus ([[UI Animation Standards]]).
- **Short and clear.** UI sounds under about 1 second. One sound = one meaning (same sound always means the same thing, [[Kids Audience Rules]]).
- **Pitch variety.** Random +/-5% pitch on repeated sounds so they do not fatigue; rising pitch for chains (coins, combos, streaks) with `SoundKit.Combo`.
- **Volume balance.** Music about 0.25 to 0.4, UI 0.4 to 0.6, rewards/fanfares up to 0.7, nothing near 1.0. Test on phone speakers and headphones.
- **Four volume groups:** `SFX`, `UI`, `Music`, `Ambient` (SoundGroups, shared by every SoundKit). Give players a Music and a Sound slider in Settings (Sound = SFX + UI + Ambient) that call `SoundKit.SetGroupVolume`; save them like other settings (numbers 0..1, validated on the server). Ducking uses `SoundKit.Duck`, not the Music group.
- **Music loops seamlessly,** crossfades between areas/states (1.5 s), and ducks (to about 50%) during big reward moments.
- **Ambient beds (the sound of the place):** a few looped 2D beds (for example sea, city, park) whose volume follows the player's zone (check about 4 times a second, ease over 1 s, pause a bed at zero), plus random one-shots (gulls, a tram bell) every 8 to 40 s. Beds stay well under the engine and music (about 0.1 to 0.2). Pattern: `AmbientController` in [[Sound Library]]. Fewer beds, done well.
- **Mode music:** one `MusicDirector` per game decides what plays outside the car radio (lobby loop, shift loop, race loop) and sets a `MusicLock` player attribute so the radio stays quiet and comes back after.
- **3D sounds for world objects** (parent the Sound to a Part/Attachment; set RollOff distances so far sounds fade). 2D for UI and rewards.
- **Never spam.** SoundKit has a minimum gap per sound; cap simultaneous loud sounds.
- **Preload** important sounds on the loading screen with `ContentProvider:PreloadAsync` so the first play is not late.
- **Friendly tone.** Soft, cartoon, bright sounds. No scary or harsh noises unless the concept needs it.
- **Fairness:** do not use audio to pressure spending.
- **Licensing:** use only audio that is allowed in games (Creator Store free audio, your own uploads).

## Where the sounds come from
The owner chose: the AI picks sound IDs from the Creator Store. [[Sound Library]] lists a verified starter set and how it was found. The AI cannot listen to audio, so the owner should audition them once in a Play test and swap any that do not fit.

## Owner audition
The AI cannot listen. After every audio pass write a numbered **audition sheet** (id, where heard, group, level, source note, verdict column) with a Command Bar script that plays one sound at a time, ask the owner to answer "keep 1-20, swap 5, 12", make swaps in `SoundIds` only, and log the reaction in [[Taste Log]]. Nothing is final before that. Example: [[Alexandria Audio Audition Sheet]].

## Needed sounds checklist (per game)
Click, hover, open, close, collect, sell, purchase, error, reward, level up, upgrade, chest/egg open, notification, daily reward claim, milestone, hit (soft), jump, ambient loop, main music loop, area music, victory jingle.

## Music
Per game: a main loop (calm and cheerful), optional area themes, and a short victory jingle. Choose tracks by ear (Creator Store audio browser: create.roblox.com/store, Audio). The starter library intentionally has no music IDs because keyword search returned unsuitable tracks that cannot be vetted without listening.

Related: [[VFX and Lighting]], [[Game Feel]], [[Sound Library]], [[Game Design]]
