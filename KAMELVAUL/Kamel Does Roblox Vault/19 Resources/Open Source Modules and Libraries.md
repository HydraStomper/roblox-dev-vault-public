---
tags: [roblox, resources, modules, libraries]
---
# Open Source Modules and Libraries

Free modules the Roblox dev community actually uses, sorted by the job they do. Pulled from GitHub, the awesome-roblox list and the most-liked DevForum Community Resources. Checked 2026-11-18, new entries 2026-12-03.

> [!info] How to use this note
> - Pick **one** module per job. Two data savers or two networking libraries in one game = bugs.
> - GitHub links show the license. DevForum posts: read the post for its terms (most say free to use in any game).
> - Tell Claude which modules your game uses in your `CLAUDE.md` ([[CLAUDE.md Starter]]) so it uses them instead of writing its own.
> - Already covered in [[Tools and Libraries]]: ProfileStore, Promise, RbxUtil, Fusion, Iris, Cmdr, TopbarPlus.

## Player data
| Module | Link | Why | License |
|---|---|---|---|
| **ProfileStore** | https://github.com/MadStudioRoblox/ProfileStore | Session locking, the safe default ([[Player Data Saving]]) | Apache-2.0 |
| **Lyra** | https://github.com/paradoxum-games/lyra | Player data with migrations and a simple API | MIT |
| **Lapis** | https://github.com/nezuo/lapis | DataStore wrapper with schema checks | MIT |
| **Scribe** | https://devforum.roblox.com/t/4738905 | Typed, auto-replicated player data built on ProfileStore | see post |
| **DataScope** | https://devforum.roblox.com/t/4334183 | Plugin to search and edit DataStores, with version history | see post |
| **Carry** | https://devforum.roblox.com/t/4888339 | One-module DataStore system with session locking and autosave | Apache-2.0 |

## Networking (faster remotes)
| Module | Link | Why | License |
|---|---|---|---|
| **Blink** | https://github.com/1Axen/blink | Write your remotes once, get fast typed code | MIT |
| **Zap** | https://github.com/red-blox/zap | Same idea as Blink | MIT |
| **ByteNet** | https://github.com/ffrostfall/ByteNet | Buffer-based networking library | MIT |
| **Packet** | https://devforum.roblox.com/t/3573907 | Simple, fast networking library | see post |
| **BlinkBlox** | https://devforum.roblox.com/t/4898948 | Blink fork that also checks everything the client sends ([[Never Trust the Client]]) | MIT |

Only worth it once you send lots of data every frame (shooters, big simulators). Normal RemoteEvents are fine to start ([[RemoteEvents and RemoteFunctions]]).

## Combat, hitboxes and projectiles
| Module | Link | Why |
|---|---|---|
| **FastCast2** | https://devforum.roblox.com/t/4093890 | Bullets and projectiles with travel time, parallel Luau |
| **Raycast Hitbox** | https://devforum.roblox.com/t/374482 | Melee weapon hitboxes |
| **ClientCast** | https://devforum.roblox.com/t/895217 | Client-side hitboxes with server checks |
| **RollbackHitbox** | https://devforum.roblox.com/t/4553295 | Server-side lag compensation for shooters |
| **RagdollService** | https://devforum.roblox.com/t/4255978 | All-in-one ragdolls |

Never trust hits the client reports without checking on the server ([[Never Trust the Client]]).

## Zones, NPCs and movement
| Module | Link | Why | License |
|---|---|---|---|
| **ZonePlus** | https://github.com/1ForeverHD/ZonePlus | "Player entered this area" without Touched bugs | MIT |
| **QuickZone** | https://devforum.roblox.com/t/4369336 | Faster zones for huge numbers of areas | see post |
| **SimplePath** | https://devforum.roblox.com/t/1196762 | Easy NPC pathfinding ([[PathfindingService]]) | see post |
| **Lightweight NPCs** | https://devforum.roblox.com/t/4224897 | Many NPCs without lag | see post |
| **Jecs** | https://github.com/Ukendio/jecs | Entity Component System for games with thousands of things | MIT |

## UI
| Module | Link | Why | License |
|---|---|---|---|
| **Satchel** | https://github.com/ryanlua/satchel | Modern replacement for the default backpack | MPL-2.0 |
| **Vide** | https://github.com/centau/vide | Reactive UI from code (like Fusion) | MIT |
| **Flux** | https://devforum.roblox.com/t/4998408 | Strictly typed reactive UI library | MIT |
| **Facet** | https://github.com/josha/Facet | Declarative, testable UI library | MIT |
| **Ripple** | https://github.com/littensy/ripple | Springs and tweens for smooth UI animation ([[Animating UI]]) | MIT |
| **ExpressivePrompts** | https://devforum.roblox.com/t/4513598 | Custom animated ProximityPrompt UI ([[ProximityPrompt]]) | see post |
| **HyperText** | https://devforum.roblox.com/t/4176619 | Animated text effects | see post |
| **Twinkle** | https://devforum.roblox.com/t/4512304 | UI animation module | see post |
| **SpotlightUI** | https://devforum.roblox.com/t/4267581 | Tutorial "focus here" highlight ([[The First 30 Seconds]]) | see post |
| **Free Gamepass and Badge Icons** | https://devforum.roblox.com/t/4603719 | 100+ icons with vector files | see post |

## Zones, worlds and vehicles
| Module | Link | Why | License |
|---|---|---|---|
| **QuickZone** | https://github.com/LDGerrits/QuickZone | Fast "is the player in this area" checks without physics parts | MIT |
| **ZoneService** | https://devforum.roblox.com/t/4901073 | Fast zone queries, an alternative to ZonePlus | MIT |
| **Infinite Ocean** | https://devforum.roblox.com/t/4906646 | Endless scriptable ocean plus a setup plugin | MIT |
| **A-Chassis** | https://github.com/lisphm/A-Chassis | The standard car chassis for driving games | MPL-2.0 |
| **alyanum** | https://github.com/evilbocchi/alyanum | Huge numbers for simulator currencies (past the normal number limit) | MIT |

## Effects and polish
| Module | Link | Why |
|---|---|---|
| **Lightning Beams** | https://devforum.roblox.com/t/843534 | Animated lightning |
| **Wind Shake** | https://devforum.roblox.com/t/1039806 | Leaves and grass that move in the wind |
| **SmartBone 2** | https://devforum.roblox.com/t/2728928 | Physics on hair, capes, tails |
| **Realism** | https://devforum.roblox.com/t/898642 | Head look and footstep sounds |
| **EZ Camera Shake V2** | https://devforum.roblox.com/t/4671745 | Camera shake for hits and explosions ([[Game Feel and Juice]]) |
| **coolTransitions** | https://devforum.roblox.com/t/4556340 | Animated screen transitions |
| **Dynamic Culling System** | https://devforum.roblox.com/t/4322958 | Hide far-away parts for more FPS ([[Performance and Streaming]]) |

## Admin and moderation
| Module | Link | License |
|---|---|---|
| **Adonis** | https://github.com/Epix-Incorporated/Adonis | MIT |
| **Kohl's Admin** | https://github.com/kohls-admin/kohls-admin | MIT |
| **HD Admin** | https://github.com/nanoblox/hd-admin | see repo |

Give admin commands only to your own UserId or group ranks, never "everyone".

## Small helpers
| Module | Link | Why | License |
|---|---|---|---|
| **Janitor** | https://github.com/howmanysmall/Janitor | Clean up connections and parts in one call | MIT |
| **t** | https://github.com/osyrisrblx/t | Check remote arguments are the right type ([[Validating Remotes]]) | MIT |
| **Charm** | https://github.com/littensy/charm | Shared state between scripts | MIT |
| **Luau Reference** | https://devforum.roblox.com/t/4887964 | One document of lesser-known Luau features with examples. Good to give Claude as a reference file | MIT |

## Related
- [[Tools and Libraries]]
- [[Community GitHub Skills and Repos]]
- [[Learn from Open Source Games]]
- [[Community Resources]]
