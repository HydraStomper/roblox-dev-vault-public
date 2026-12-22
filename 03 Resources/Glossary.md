---
type: resource
tags: [resource]
status: active
---

# Glossary

## Roblox and code
- **Luau**: Roblox's Lua-derived typed language. We write `--!strict`.
- **ModuleScript**: a reusable code file returned with `require` ([[Script Architecture]]).
- **Remote (RemoteEvent/RemoteFunction)**: client-server messaging; always validated ([[Networking and Security]]).
- **Server-authoritative**: the server decides results; the client only asks and shows feedback.
- **Signal**: a custom event object ([[Script Module Library]]). **Maid**: collects things to clean up ([[Events and Cleanup]]).
- **DataStore / session lock**: saved data and the rule that only one server owns a profile at a time ([[Data and Saving]]).
- **ProcessReceipt**: the callback that grants developer-product purchases ([[Purchase Handling]]).
- **Streaming**: loading only the map parts near the player.
- **Pivot**: the point a model rotates and positions around.
- **MicroProfiler**: built-in frame timing profiler. **Heartbeat/RenderStepped**: per-frame events (server+client / client only).
- **Network ownership**: which machine simulates a part's physics.
- **ShadowMap / Future**: lighting technologies; ShadowMap is our default ([[VFX and Lighting]]).

## UI
- **Canvas (1920x1080)**: the design frame; everything is built in Scale ([[UI Scaling and Anchor Rules]]).
- **AnchorPoint 0.5, 0.5**: required for buttons and animated elements.
- **UIStroke / UICorner**: outline and rounded corners, set as Scale values.
- **Figma frame**: a designed screen; approved by the owner before import ([[UI Creation Workflow]]).

## Design and business
- **Core loop**: the repeating action -> reward -> spend -> stronger cycle ([[Core Loop and Progression]]).
- **Game feel / juice**: feedback that makes actions satisfying ([[Game Feel]]).
- **FTUE / onboarding**: first-time user experience, the first minute ([[Onboarding and Tutorials]]).
- **Sink / source**: where currency leaves / enters the economy ([[Economy and Balancing]]).
- **Rebirth / prestige**: a reset that gives a permanent bonus.
- **Index / collection**: the screen showing everything discoverable ([[Retention Systems]]).
- **Game pass / developer product / subscription**: one-time, repeatable and monthly Robux purchases ([[Monetization]]).
- **Paid random item**: any random reward bought with Robux; avoided in our games.
- **D1 / D7**: percent of players returning after 1 / 7 days ([[Analytics Plan]]).
- **Vertical slice**: one fully polished piece of the game ([[Game Creation Process]]).
- **Style Selection Round**: the owner picks an art style per model ([[Style Selection Round]]).
