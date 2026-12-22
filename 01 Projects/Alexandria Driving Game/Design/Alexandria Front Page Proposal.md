---
type: project
tags: [project, alexandria, proposal, discovery, retention]
status: proposal
---
# Alexandria: front page proposal (2026-11-20)

Project: [[Alexandria Driving Game]]. Related: [[Alexandria Release Plan]], [[Alexandria Playtime and Monetization Plan]], [[Alexandria Visual Overhaul]], [[Alexandria Audio Plan]], [[Visual Quality Bar]], [[Taste Log]], [[Kids Audience Rules]], [[Game Feel]], [[Retention Systems]].

Status: **proposal for the owner to accept, change or reject.** Nothing here is built. Nothing here changes the owner's rules (kids of all ages, never pay-to-win, plain ModuleScripts, ShadowMap default).

## 1. Summary

Alexandria is a complete game: taxi loop, 20 vehicles, four modes, quests, weekly boards, passes, referral, fleet, sticker book. Systems are not the problem. The problem is the **first 10 seconds and the pitch**. A calm sea-road taxi job in a real Egyptian city is a good game and a weak click. Roblox's front page ranks on measured behaviour (thumbnail click rate, bounce in the first minute, session length, return days), so a weak click or a slow start caps the game no matter how much is built behind it.

This proposal asks for four things, in order:
1. **One sharp hook** so the thumbnail and the first minute say the same exciting thing.
2. **A first minute that is spectacular**, not calm.
3. **Real data from real kids** before more features are built.
4. **A look that passes the Visual Quality Bar** on a phone screenshot.

Honest odds: front page is unlikely and cannot be predicted from design. The realistic goal is **a healthy, growing niche game that earns a shot at recommendation**, and this plan maximises the chance of that shot.

## 2. Where the game stands (from the notes, 2026-11-20)

| Area | State |
|---|---|
| Loop | Taxi fares, fuel, turbo, drift and close-pass tricks, special passengers (tourist, wedding, VIP) |
| Content | 20 vehicles for coins plus a Gold VIP taxi, 5 modes (Free Roam, Sea Road Dash, Checkpoint, Racing with 4 circuits, mode switching in Free Roam) |
| Retention | Daily gift, quests (all modes), weekly goal, playtime gifts, rush hour, taxi fleet, 40-sticker book, tomorrow card, referral, wedding convoy |
| Money | 6 passes, coin packs, Starter Pack, Rush Boost, Premium +10 percent; all fair, each with a free path |
| Funnel | `AnalyticsService` (joined, seated, first pickup, first fare, 5/15/30 min) records only in a published game |
| Look | UI overhaul done (icon rail, theme module); map and car look overhaul in progress; direction is bright, chunky, glossy |
| Unproven | Phone FPS, real Robux purchase, real invite and teleport, two-player friend features, any real kid's first minute |

## 3. Problem statement

1. **Click.** The store assets show a real taxi on a calm sea road. Roblox kids click on spectacle: speed, jumps, crashes, huge or odd vehicles, chaos. Calm reads as boring in a thumbnail.
2. **Start.** The player begins seated in a taxi, then a tutorial asks them to wait for a passenger. Driving is fun only once speed and weight feel good; a slow start sits right in the bounce window the notes already warn about.
3. **Pitch.** Four modes plus a large map spread the message. Front-page games usually do one thing very well and say it in five words.
4. **Look risk.** Older renders show flat plastic cars and a dark flat sea. The overhaul was set to fix this but the current live world has not been re-checked against the Visual Quality Bar.
5. **No evidence.** Every judgement about fun and retention is by code reading and Studio tests. Nobody outside the team has played it.
6. **Audience gap.** The game is about a real Arabic-speaking city but the build brief forbids Arabic anywhere. This protects kid safety and simplicity, but it also removes the cheapest way to make the Arabic-speaking audience feel at home.

## 4. Goals and measures

Targets below are **starting guesses to be replaced by real numbers after soft launch.** They are not Roblox benchmarks. Do not treat them as facts.

| Goal | Measure | Starting target |
|---|---|---|
| Thumbnail wins clicks | Click rate in Roblox's thumbnail experiment, variant vs variant | Variant B (spectacle) beats variant A (calm) |
| First minute holds | Funnel: Joined to First pickup to First fare | Most players reach First fare; find where the rest leave |
| Session length | Played 5 / 15 / 30 min events | Rising share past 15 min after each fix |
| Come back | Day-2 return | Measured first, then improved |
| Friends | Friend bonus and invite use | Seen at least once in a real test |
| Phone | Dev console FPS and memory on a real low-end phone | 30+ FPS after streaming fills |

## 5. The proposal

### 5.1 Choose one hook (decision for the owner)

Pick **one** line that the thumbnail, title, first minute and trailer all say. Three candidates:

| Option | Hook line | Why it could work | Risk |
|---|---|---|---|
| A. Speed taxi | "Weave a taxi through traffic at crazy speed" | Fits what exists best: traffic, close passes, drift, turbo, Sea Road Dash. Cheapest to deliver | Crowded space; needs the driving to feel excellent |
| B. Car collector | "Earn cash, collect 20 cars, fill your garage" | Ladder, fleet, sticker book, paint already built; collection loops keep kids returning | Thumbnail needs a strong car lineup; look quality is critical |
| C. Alexandria adventure | "Drive across Alexandria: sea road, bridge, tunnels, tram" | Unique setting; real landmarks are done | Weakest click for most kids unless paired with A or B |

**Recommendation:** lead with **A** and let **B** be the reason to stay. Alexandria is the flavour, not the headline. Checkpoint and Racing stay in the game but are not in the pitch.

### 5.2 First-minute redesign (target: wow within 10 seconds)

- Open with a **scripted 10 second moment**: the taxi is already moving fast on the sea road with a turbo kick (FOV, flame, sound), a close pass chain and a coin burst, then hand control to the player. This is one short scripted intro, not a cutscene, and is skippable by just driving.
- Move the first passenger **closer and sooner** (first fare within about 20 seconds of control). The vault already sets first purchase at 10 to 30 seconds; check the real numbers with the funnel.
- Tutorial stays "do it, not read it" ([[Onboarding and Tutorials]]) but shrinks to what a kid needs to drive: gas, steer, turbo. Hide the rest until needed.
- The goal pill always shows one next job ([[Kids Audience Rules]]).

### 5.3 Make the driving the star

The game's own pillar 1 is "driving feels great". Treat this as the product, not a feature.
- A **driving feel pass** judged by feel, not code: turbo kick, drift smoke and sound, landing thud, camera at speed, bump and bonk reactions. Run the per-feature checklist in [[Game Feel]].
- One **signature moment** players clip: a ramp or jump on the sea road or bridge (a short, safe, optional jump with a coin trail). The Stanley Bridge already exists; give it a reason to be driven fast.
- Keep the grip fix from 2026-11-19 (cars no longer slide); verify on a real keyboard and a phone, not just by script.

### 5.4 Look pass that passes the Visual Quality Bar

Follow the bar exactly; do not shortcut.
1. Capture **five live phone-size screenshots** of the current game (spawn, sea road, district street, showroom, a car close-up).
2. Score each 1 to 5 on silhouette, consistency, clarity, polish, wow. Anything under 4 gets another round.
3. For anything the owner has not settled, show **3 options as images**, record the reaction in [[Taste Log]].
4. Prioritise the four things a kid sees in 3 seconds: **sea colour and light, the player's own car, the road surface, the HUD.** Building detail matters less than these.
5. Keep the budget: no more than 20 percent more triangles or draw calls than today.

### 5.5 Store page and thumbnails

- Rebuild the thumbnail set from the **new look** and the **hook**, not from the old calm views. Show motion: a car mid-drift, a jump, a close pass, a coin burst.
- Title with a search word the notes already chose ("Taxi" or "Car"); keep the plain description rule (no AI voice).
- Run **two thumbnails** in Roblox's thumbnail experiments and keep the winner.
- Icon: one car, one bright colour, readable at tiny size.

### 5.6 Soft launch with real kids (the most important step)

1. Publish (the owner does) to a **small audience first**: friends, family, a group. 20 to 50 players.
2. Watch the funnel in Creator Hub (Funnels, Custom events, Economy); data shows about a day after publish.
3. Sit in at least **three live sessions** with a phone player and note where they hesitate or leave.
4. Fix the **single biggest drop** each day. One fix per day beats many fixes.
5. Only when first-minute and day-2 numbers look healthy, spend on promotion (small sponsored ad test is already in the release plan).

### 5.7 Audience: the Arabic question (owner decision)

The brief says **no Arabic anywhere**. Options:
- **Keep as is.** Safest, simplest, consistent with the brief.
- **Add Arabic only where it is a world detail**, for example shop signs and the tram, with invented names and no player-facing text. This keeps the HUD English and simple but gives Arabic-speaking kids a recognisable city.
- **Full localisation later**, after the funnel shows who is actually playing.
Recommendation: keep as is for launch, decide after the first week's audience data. Do not change the brief without the owner's word.

### 5.8 Scope discipline

- Treat Free Roam taxi as the product. Keep Sea Road Dash because it matches hook A. **Freeze** Checkpoint and Racing at grey-box plus current polish until the funnel proves they are used (the data already has a `SecondModeTried` event).
- Do not add new systems until the first-minute and look fixes are measured. The retention stack is already large.

### 5.9 Revisit monetization only after data

The monetization is fair and complete. Hold. Do not add products before there are returning players. Check the Economy events for where coins pile up or run dry, and tune with the economy simulator ([[Economy and Balancing]]).

## 6. Plan and order

| Phase | Work | Output | Gate |
|---|---|---|---|
| 0 | Owner picks the hook (5.1) and answers 5.7 | Decision logged in the project note | Owner |
| 1 | Live look check and score (5.4), first-minute intro and tutorial trim (5.2) | Screenshots, scores, before/after video or frames | Owner reaction in Taste Log |
| 2 | Driving feel pass and one signature moment (5.3) | Feel checklist done, a clip | Hand-driven test, phone and keyboard |
| 3 | New thumbnails, icon and description (5.5) | Two thumbnail variants | Owner picks |
| 4 | Phone measurement and fixes ([[Performance]]) | FPS and memory numbers on a real phone | 30+ FPS |
| 5 | Soft launch and daily fix loop (5.6) | Funnel numbers, session notes | First-minute and day-2 trend |
| 6 | Promotion test and update rhythm | Update every 2 to 3 weeks | Only if phase 5 is healthy |

Each phase: build, test in Studio Play, show the owner, save, push (the vault push rule). One Studio, one writer at a time per the existing Studio etiquette.

## 7. Risks and what we do about them

| Risk | Effect | Mitigation |
|---|---|---|
| Hook A is crowded | Looks like every other driving game | Alexandria flavour, strong feel, and the collection loop as the reason to stay |
| Thumbnail still loses | Low click, no recommendation | Two-thumbnail experiment, iterate on the winner |
| Phone drops under 30 FPS | Low-end kids leave | Measure first; fewer client traffic cars, lower streaming radius, hollow-building shadows off (already listed in the phone pass note) |
| Soft launch audience is not representative | Misleading numbers | Include kids outside the team's circle; read the funnel, not feelings |
| Scope creep | Delays launch | Freeze list in 5.8; one fix per day |
| Real purchases untested | Receipt bugs after launch | Test with a non-owner account before any promotion |
| Owner hasn't auditioned audio | Bad sound ruins feel | Owner listens once; swap by owner's word (the AI cannot listen) |
| Release date pressure (target 2026-12-01) | Rushed launch | Soft launch first; move the public date if phase 1 or 2 fails the gate |

## 8. What this proposal does not claim

- It does **not** predict front-page placement. That depends on measured behaviour we do not have yet.
- The targets in section 4 are guesses, not Roblox figures.
- I did not view live Roblox charts or competitor stats. The market reading comes from general knowledge and the vault's own discovery notes (see KAMELVAUL: Discovery and the Algorithm, From CTR to CCU, Retention and Return Hooks).
- I did not see the current live world, only the HUD and older renders, so section 3 point 4 is a risk, not a finding.

## 9. Decisions needed from the owner

1. Which hook: A, B, or C (5.1)?
2. Approve the freeze of Checkpoint and Racing (5.8)?
3. Arabic: keep as is for launch (5.7)?
4. Soft launch date and who plays (5.6)?
5. Is the 2026-12-01 public date firm, or can it move if a gate fails?

## 10. Log
- 2026-11-20 Proposal written after reviewing the project, release and monetization notes, the Visual Quality Bar, Taste Log and code layout. Not yet reviewed by the owner.
