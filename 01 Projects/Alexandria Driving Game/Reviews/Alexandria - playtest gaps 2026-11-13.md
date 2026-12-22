---
type: inbox
tags: [alexandria, playtest]
---

# Sea Road Rush: what is missing (playtest, 2026-11-13)

Project: [[Alexandria Driving Game]]. Handoff: [[Alexandria Handoff Phase 10]].

**The live link could not be played.** roblox.com/games/<place id> says "Content not accessible: this experience is unrated". All the work so far is only *saved* (Team Create, version 157), never published. So this playtest was done in Studio Play, which runs the same code, with real mouse and keyboard, in every mode.

**Owner steps before anyone can play the link:**
- Publish (File > Publish to Roblox).
- Fill in the Experience Questionnaire (maturity rating) on the Creator Dashboard.
- Choose the audience.

## Biggest problems found (in play)
1. **No road edges anywhere.**
   - The taxi drove onto the pavement and under the buildings' arcades at 82 km/h.
   - In Sea Road Dash, one short tap of steering took the bike across all four lanes into a shop front.
   - The race car leaves the course on the first bend, because the road curves and nothing guides or stops it.
2. **Sea Road Dash soft-lock:** stuck against a wall at 0 km/h, the run never ends (it only ends on touching a car, falling or getting off).
3. **Steering is too twitchy** for kids on the bike (and the race car) at 60 to 90 km/h, with no lane-keeping help.
4. **Free Roam start:** you spawn facing a wall, with nothing pointing to your taxi. The first passenger appears *behind* the taxi, so a new player following the tutorial drives away from them.
5. **Racing has no way back** to the course (no reset to the last gate).

## UI
- All screens are the temporary navy and yellow look. No final designs (Figma), no game logo, no real icons (the coin is a plain yellow circle).
- GET IN is Roblox's small grey default prompt, not the game's style.
- SETTINGS and ADMIN overlap the Racing card in the lobby, and crowd the right side in every mode.
- Phone buttons (GAS, BRAKE, DRIFT, TURBO, WHEELIE) show on PC in Racing and Sea Road Dash (Free Roam hides them on PC).
- No coin counter outside Free Roam. No loading screen. No music or ambient sound; the sounds were never heard by a person.
- **No leaderboards**, though the brief says "leaderboards free for all" (bike best, best lap, checkpoint rank, coins).
- No daily reward or quests (the vault's quality checklist expects them). No bike choice screen.

## Code
- Road edge collision, or a soft push back onto the road, for cars and bikes.
- Steering assist and lower steering at speed for the bike and race car.
- Sea Road Dash: end the run, or put the bike back in its lane, when it stops for 2 s. Move the start spot away from the car in front.
- Racing: RESET button (and an automatic one when off-course or stopped) back to the last gate.
- Free Roam: the first passenger always ahead of the taxi; an arrow or marker to your own taxi before you get in.
- Leaderboards: global best lists (OrderedDataStore), skipping admin-touched players.
- Daily reward and simple quests.
- Not testable until published: teleports between modes, saving across places and rejoins, a second player.
- No analytics events yet (the vault's Publishing and Analytics area expects some).

## Builds
- Kerb-side barriers or bollards where cars must not go: pavements, arcades, the promenade edge.
- Racing: barriers or fences along the race route at the bends, start grid marks and a chequered line on the road, maybe a small grandstand.
- Checkpoint:
  - Officer uniform for the player.
  - Real different faces on the licences.
  - The boot items as actual props (ducks, watermelons, the cat).
  - A queue of waiting cars.
  - Walking up to the window, not only buttons.
- Lobby: only a menu over a moving camera; no place to walk, meet friends or see the showroom.
- Sea Road Dash: only one bike (Commuter). The other 9 built bikes are not offered.
- Map: one slice of the sea road (about 3 km). The full city is a later update, as planned.
- Store page: icon, thumbnails, description.

## Compared across modes
- **Free Roam** is the most complete: tutorial, jobs, fuel, shop, traffic, drift, close passes. Its weak spots are the start and no road edges.
- **Sea Road Dash** has the fun parts (wheelie, passes, result card, endless road) but is the most fragile in play: twitchy steering, no edges, soft-lock.
- **Checkpoint** works and is clear, but it's a menu game: you press buttons and never move.
- **Racing** has the nicest art now, but you can't stay on the course without careful steering, and there's no way back.
- **Lobby** works as a menu; teleports only work after publishing.
