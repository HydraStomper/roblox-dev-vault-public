---
type: prompt
tags: [prompt, project, driving, alexandria]
status: draft
created: 2026-11-11
---

# Alexandria Driving Game: build prompt

Copy everything below the line into a new session that has this vault open, plus Roblox Studio, Blender and Figma connected.

Related: [[Game Creation Process]], [[Game Design Document]], [[Style Selection Round]], [[UI Creation Workflow]], [[Kids Audience Rules]], [[Game Feel]]

---

## Your job

Build a new Roblox game for me: an open-city driving game set in Alexandria, Egypt, with four game modes. It takes its design from a browser game called Alexandria Taxi (https://alextaxigame.com/), which I describe in full below so you do not need to guess. The look should be close to the Roblox game Bike Universe. The whole game is in English: no Arabic anywhere, including shop signs, road signs, menus and voice lines.

You are working inside my Obsidian vault, "Roblox Dev Vault". The vault holds my standards for every game, and they overrule your own habits. Where this prompt and the vault disagree, this prompt wins for this game only, and you tell me about the conflict.

The bar for this project is the models. Every vehicle, building, character and prop must look finished and correct: right proportions, no gaps, no floating or overlapping parts, clean shading, wheels that sit on the ground. I would rather have fewer models that look perfect than many that look rough.

## Read these first, in this order

1. `CLAUDE.md` and `00 Home.md`.
2. `02 Areas/Game Design`: Game Creation Process, Kids Audience Rules, Game Feel, Core Loop and Progression, Economy and Balancing, Onboarding and Tutorials, Retention Systems, Genre Patterns.
3. `02 Areas/Models and Building`: all of it, with most care on Style Selection Round, Modeling Rules and Techniques, Asset Creation Workflow, Model QA Checklist, Category Recipes (Vehicles, Buildings, Characters), Functional Model Rules (Vehicles), Budgets and Scale, Texturing and Color Workflow, Blender to Roblox Export, Level and Scene Assembly, Level Building Checklist.
4. `02 Areas/UI`: UI Creation Workflow, UI Style Guide, UI Layout Rules, UI Scaling and Anchor Rules, UI Animation Standards, UI Icons, Figma to Studio Import.
5. `02 Areas/Scripting`, `Data and Saving`, `Networking and Security`, `Performance`, `Audio`, `VFX and Lighting`, `Monetization`, `Publishing and Analytics`.
6. `03 Resources`: Style Index, UI Style Index, Game Quality Checklist.
7. `05 Templates/Game Design Document.md` and `05 Templates/Project Template.md`.

Then create the project note in `01 Projects` from the Project Template, fill in the GDD from this prompt, and list every gap you filled under Assumptions.

## Vault rules that apply to everything you build

- **Audience:** kids of all ages. A 6 year old and a 14 year old both understand it without help. One goal on screen at a time, icons and arrows over text, text of one short line, big forgiving controls, failure costs seconds and never progress. Run the 6 year old test on every screen and mechanic.
- **Game feel:** every action is smooth and satisfying, built in the same pass as the feature and not as late polish. Instant response, a visual plus a sound plus a motion for each action, rewards celebrated, nothing snaps, no dead time. Add a settings toggle for screen shake and camera effects.
- **Process:** follow Game Creation Process step by step: Game Brief, systems on paper, economy simulation, grey-box prototype, style selection and UI design, vertical slice, content, polish, fresh-eyes test, launch. The first upgrade is reachable in 10 to 30 seconds.
- **Models:** no part-built finals. Every model goes through the Style Selection Round: built in Blender in every style in the Style Index, QA'd, shown in one labelled overview per model, and I pick. Nothing is built final before my pick is recorded in the project note. Meshes over unions, a set pivot, clear names, anchored statics, simple collision, shared MeshIds, StreamingEnabled for the city.
- **Confirm new visuals first:** show me options before adding any new visible element to the world or the screen.
- **Map edge:** players never see past the edge of the map. Buildings stand shoulder to shoulder with a backdrop wall behind them, and roads leave through dark tunnels. The sea side is open water to the horizon.
- **UI:** designed in Figma on a 1920x1080 canvas in a style from the UI Style Index that I choose, with round shapes for new UI. Show me every frame and wait for my approval before importing anything into Studio. Everything in Scale, AnchorPoint 0.5, 0.5 on buttons and animated elements, icons only from the Vectors folder unless one is missing. If Figma refuses a call or hits a limit, make a draft and carry on (the local plugin route is in my memory notes); do not stop to ask me.
- **Code:** plain ModuleScripts, strict typed Luau, no frameworks, server-authoritative. The client predicts for feel and the server confirms. Use the vault's module library and data module.
- **Defaults:** ShadowMap lighting, a low-end phone at 30 FPS or better, phone first and then tablet, PC and console.
- **Monetization:** fair, never pay-to-win, no paid random items, no pressure on kids, no purchase prompt unless the player tapped a shop button. Racing and leaderboards stay level for everyone.
- **Owner admin panel:** build an owner-only admin panel with a phone-sized button. The server checks my user id, and admin actions give no leaderboard credit.
- **Honesty:** test everything you build and tell me what was tested and what was not. Never claim an untested result.
- **Review on my phone:** I review on my phone. Send small JPEGs and short numbered questions, and send them without being asked.
- **Leave alone:** do not modify my game "Loot The Luggage", do not reuse art from my other games (Make a Burger, Shear the Sheep, Fire Game) even as a stand-in, and do not save reference-game analysis notes into the vault beyond the project note.

## What must be original

The reference game is where the design comes from, not where the content comes from. Make all of this new:

- The game's name, logo and menu art. Do not call it Alexandria Taxi. Offer me three or four English names to choose from.
- Every model, texture, sound, song, icon and line of text. Take nothing from the reference site's files.
- The mode names. The bike mode in particular needs its own English name.
- The characters. The reference has a named driver; ours are our own.
- Vehicles: no real brands, badges or model names. The reference uses real makes (for example a Lada taxi and a line of real supercars); ours are unbranded look-alikes with invented names such as "Classic Saloon" or "Seven-Seater Wagon".
- Shops, malls and billboards: invented English names only. No real companies, no real people and no politicians on billboards.

Alexandria itself is a real place, so real districts and landmarks are fine to depict: the Corniche, the Citadel of Qaitbay, Stanley Bridge, Montaza, Raml Station and its trams, Sidi Gaber, Smouha and so on. Lay the map out yourself from real-world references instead of tracing the reference game's map.

## The reference game, in full

I studied it on 2026-11-11 (build v2026.11.02, in beta). I drove the taxi briefly and opened every mode's menu; the rest comes from its in-game briefings, key lists and full update log. Play it yourself in Chrome before you design anything, and tell me where it differs from this description.

### Overall shape

- A 3D driving game in a low-to-mid-poly, lightly realistic style: flat-shaded buildings with balconies and shutters, shop fronts with awnings, a wide sea-front road with a tiled promenade, black-and-yellow striped kerbs, palm trees, twin-headed street lamps, a stone sea wall, billboards and a double-decker bus. Time of day is day, sunset or night, with warm street lights on wet-looking road at night.
- The main menu shows four mode cards: Checkpoint, the bike mode, Free Roam and Racing. Along the top are Leaderboard, Friends and What's New, plus a live player count.
- Each mode has its own setup screen: pick a vehicle, solo or online, a room (auto, a room list, or a private room with a key), then Start.
- Menu styling is dark navy panels with a yellow outline, yellow headings, chunky white capital letters and taxi-check stripes on bars and edges.
- Progress saves to an account. Money is one currency shared across the taxi side.

### Mode 1: Free Roam

The player picks one of four roles on the way in, and everyone shares one city, with up to 20 players seeing the same traffic.

**Taxi**
- Drive along the sea front between the old fort at one end and the palace gardens at the other. Passengers show as dots on the minimap. Stop next to one, they get in, a destination is set, and the meter runs.
- The fare screen shows time, meter and distance. The HUD shows this shift's total and all-time earnings, a round minimap in the corner, a speedometer, a turbo bar and a fuel gauge.
- Tricks pay: drifting with the handbrake, jumps and air time, and close passes next to traffic build a combo that adds money.
- Turbo on one button, with flames from the exhaust. A horn. Camera views include chase and a driver's-eye view from inside.
- The taxi uses fuel. Fill up at stations along the road; running dry costs a fine.
- Police checkpoints and traffic violations cost money.
- Lamp posts and street furniture break when hit and vanish in a puff of dust.
- A radio with several stations, and a phone in the taxi for music.
- A full city map on one key.
- The game opens with a short cutscene of the driver walking to his taxi and getting in, with a Skip button.

**Garage and showroom**
- Eight cars to buy and drive as the taxi, each in the yellow-and-black taxi colours. The first is free; the others cost 25,000, 40,000, 50,000, 75,000, 175,000, 300,000 and 700,000.
- Categories: Classics, Saloons, SUV and 4x4, Sport. Sort by class, price or speed.
- Each car has six stat bars: top speed, acceleration, handling, brakes, toughness and seats. The car turns on a round platform and can be dragged to spin it.
- Seven-seaters and minibuses carry several passengers on one trip.
- The street traffic is made of the same cars as the garage.

**Motorcycle**
- One passenger on the back, and the bike fits through gaps in traffic. One bike is free; a faster one costs 100,000. Bikes need fuel too.

**Minibus**
- Runs a fixed line along the sea front from one end to the other. Carries up to 14 riders, each getting off at their own stop. Free to play.

**Police**
- A patrol car with a siren. The player can open a checkpoint on any street, stop cars and ask for licences.

**Online events**
- A rich passenger appears now and then; the first taxi to deliver them gets the money.
- Every 15 minutes a wedding procession of taxis forms: players gather and honk along the sea front, with a band and a song.
- Players idle for too long are sent back to the menu to free the place.

**The living city**
- 22 kinds of pedestrians: passers-by, passengers, police and workers. A driver sits at the wheel of every car.
- Tram stops with platforms and canopies, a main station with a hall and a clock tower, a sea-front bridge, a tunnel, a flyover, a mall, a sports club, a bay, a university, a public garden, and local shops along the sea front.
- Motorbikes and three-wheeled tuk-tuks run in the traffic.

### Mode 2: the bike mode (an endless traffic run)

- A motorbike on an endless straight road with the sea beside it. Weave through traffic at speed for the highest score. A crash ends the run.
- The HUD shows points, distance in km, best score and speed.
- Wheelies (hold a button while on the gas) and four numbered tricks build combos. Close passes pay.
- Time of day sets a score multiplier: day x1, sunset x1.5, night x2.5.
- Two roads: the sea-front road, and a long city bridge with exits, on-ramps and lanes that narrow and widen. Each has its own leaderboard.
- Traffic signals before it changes lane. A warning sign shows for people crossing ahead, and another for something coming up behind.
- Bikes unlock by best score, from a small scooter up to large sport bikes. A new unlock shows as a small corner notice that does not cover the road.
- A garage with 43 mods: LEDs and flashers, popping exhausts, decorations, paint jobs and a speaker box. Mods are bought with gears, and every 100,000 points earns one gear.
- 12 riders to choose from. Steering sensitivity in 5 levels from calm to sharp.
- My Stats: the best 10 runs, the player's rank among all riders and all their numbers.
- Ride Together: up to 5 friends on the same road in 5-minute rounds, with a teams leaderboard.
- Three songs play in turn, with a sound panel for all, engine and songs.
- The run opens on a title card with a safety line telling players to do this in the game and not in the street.

### Mode 3: Checkpoint

- The player is a police officer on foot at a roadside checkpoint, in first person. Their lane is the one beside the central median; computer colleagues work the other lanes.
- A shift lasts 6 minutes with a quota (9 stops on the first shift). Meeting the quota adds a 25% bonus to the shift's pay.
- A briefing screen before each shift shows the quota, the shift length, today's date, the player's rank, today's rule, a small diagram of the lanes, and what is coming next.
- The loop: stop a car, ask for papers, read them, decide.
- The first shift checks the driving licence only: the expiry date against today's date, the photo against the driver, and the licence class against the vehicle. Out of date means a ticket. Wrong class means the licence is withdrawn. Someone else's photo means an arrest.
- The four verdicts are wave on, ticket, withdraw and arrest.
- The officer can question the driver with numbered questions and take a close look.
- New checks arrive one at a time: the vehicle licence from the second shift, searching the car from the fifth shift (boot, doors, seats), and a windscreen sticker and tinted glass at a higher rank.
- A standing rule: tuk-tuks are not allowed on the sea-front road, so any that arrives gets a ticket.
- If a driver runs, the player gets in the patrol car and chases them.
- Six ranks from the lowest up to colonel, with pay every shift. The screen shows what the next rank unlocks.
- A help button explains the whole job at any time and can replay the step-by-step guide.
- Online: 2 to 4 officers at the same post. Cars keep coming if a colleague leaves.

### Mode 4: Racing

- Street races on four circuits through the city, each with its own leaderboard:
  1. The full sea-front road, out and back: 1 lap, 9.1 km.
  2. A palace-and-tunnel loop: 2 laps of 2.6 km.
  3. A flyover loop: 4 laps of 1.3 km.
  4. A district loop on wide avenues: 2 laps of 3.8 km.
- Eight supercars, all with the same speed, so the choice is looks only. Each has its own dashboard in the inside view.
- Race Online with 2 to 4 racers, starting when everyone is ready, or Practice alone against the clock. Computer cars fill empty places.
- The track picker shows each circuit as a yellow line drawing with its lap count and length.

### Controls in the reference

- Keyboard: gas, brake and reverse, steer, handbrake and drift, turbo, camera, horn, radio, map, pause.
- Phone: the player picks from stick plus pedals, stick only, buttons, or tilt, and which hand steers. There is a steering-wheel horn button. The camera stays close at speed.
- Gamepad is supported throughout, menus included.

## How our game differs from the reference

These are my decisions and the vault's. Build to these, not to the reference.

**Language and setting.** English only. Set in Alexandria, with real landmarks and invented businesses.

**Kid-safe changes**
- No smoking anywhere. The reference's opening shows the driver with a water pipe; ours opens with the driver waving and hopping in.
- Checkpoint stays cartoon-soft. Searches turn up silly harmless things (a boot full of rubber ducks, a hidden cat, far too many watermelons), never drugs, weapons or stolen goods. "Arrest" becomes a friendly "Pull over". Drivers who run are caught with a bump and a comic spin, never a crash with injury.
- Pedestrians always jump clear. Nobody is ever hurt, and there is no ragdoll on people who are hit.
- Fines are small and never take a player below zero. Running out of fuel means a short free tow, not a penalty that stings.
- A crash in the bike mode is a soft tumble with stars and an instant "Go again" button.
- The licence check must work for weak readers: big photo match, a green or red date stamp, a vehicle icon for the class. The reference's keyboard-heavy controls become three or four big buttons.
- Keep the safety card before the bike mode.

**Roblox changes**
- Accounts, friends, rooms and private rooms become Roblox's own: servers, friends, private servers. No sign-up, no room keys.
- The low, medium and high graphics picker goes. Build for the low-end phone and let Roblox scale up.
- No outside music services. The radio uses only audio we have the rights to use on Roblox.
- No rewards for following social accounts.
- Leaderboards are light and weekly, with the player's own rank shown.
- The reference's on-screen list of keys is replaced by on-screen touch buttons and a short playable tutorial.

**Simplified first**
- Start each mode with its simplest loop and add one mechanic at a time as the player needs it. The reference grew over six weeks of updates; do not show all of it in the first minute.
- Suggest which reference features belong in version 1 and which are later updates, and ask me to confirm before building past the vertical slice.

## Art direction

**Target look: Bike Universe.** I want a look similar to the Roblox game Bike Universe (place id 10768284407). I could not open its Roblox page while writing this, so its look is not described here: what I confirmed from written guides is that it is an open-map vehicle game with realistic bike physics, real Roblox avatars riding, a dealership near spawn showing four stat bars per bike, a phone-style menu, and cash earned from riding and tricks. Before the style round, study it first-hand (its store page images, its thumbnails and gameplay footage, and the game itself if you can join), write down what you see about proportions, materials, lighting, colour and how detailed the vehicles and roads are, and show me that summary with pictures so I can confirm you read it the way I do.

**How that fits the Style Selection Round.** The round still runs. Add the Bike Universe look to the Style Index as a new style using the Pack Analysis Checklist, then build every model in all styles including that one, and I pick per model. Do not skip the other styles because I named a favourite.

**Model quality bar.** For every model before I see it:
- Run the Model QA Checklist until it passes. A variant with overlaps, gaps, off-centre parts or a wrong pivot is not shown.
- Vehicles: one strong silhouette, clear front and back, separate wheels pivoted at the hub, glass, lights, a seat for each rider, low centre of mass, wheels touching the ground at rest and at speed. Test each one with a driver in Studio.
- Check each model at the distance and angle the player sees it, on a phone-sized screen, next to a reference character for scale.
- Look at real photos of the thing first. Study similar Toolbox models for how detail is built, as the vault describes, without copying them.
- Stay inside the vault's triangle and texture budgets, and reuse meshes.

**Model list for the round** (add what is missing):
- Vehicles: starter taxi and seven more taxis across the four classes, two motorcycles for free roam, the minibus, the patrol car, eight race supercars, the bike-mode bikes from scooter to sport bike, traffic cars, a tuk-tuk, a double-decker bus, a tram.
- City: apartment blocks with balconies and shutters, shop fronts with awnings, sea wall and railing, tiled promenade, striped kerbs, road pieces, lamp posts, palms, benches, billboards, bus and tram stops, a fuel station, the showroom, the fort, the bridge with its towers, the palace gardens gate, the main station with clock tower, a flyover, a tunnel mouth, the checkpoint booth, cones and barriers.
- People: the drivers and riders, the officer uniform, passengers and pedestrians. The vault has no avatar specification yet, so read Roblox's official avatar pages first and add what you learn to the Models and Building notes.
- Props: licence card, ticket pad, fuel pump, the search finds, race start gantry, checkpoint flags, pickups.

## Questions to ask me at the start, all together

Ask only what changes the build. I expect these:
1. The game's name, from your shortlist.
2. One place with a mode menu, or a lobby place plus a place per mode.
3. Which features are in version 1.
4. The UI style from the UI Style Index, and whether I will draw the first frame myself.
5. Whether the second bike-mode road should be an Alexandria road (the reference uses a bridge in another city).
6. Anything in the kid-safe changes I want different.

Decide everything else yourself and record it under Assumptions.

## What I want back

- After reading: the filled GDD in the project note, your questions, and your version 1 scope suggestion.
- After the economy simulation: the numbers and what the first ten minutes of each mode earn.
- After the grey box: a playable loop for each of the four modes with plain parts, and what you tested.
- At the style round: one labelled overview per model, sent to my phone.
- At the UI gate: every Figma frame, and nothing imported until I approve.
- At the vertical slice: one fully polished stretch of the sea-front road with the taxi loop, final models, UI, sound, effects, tutorial and saving.
- At every step: what was tested, on which device, and what was not.
