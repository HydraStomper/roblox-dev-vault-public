---
type: area
tags: [area, scripting]
status: active
---

# Scripting

How the AI writes game code: plain ModuleScripts, strict typed Luau, server-authoritative, event driven, and built to feel smooth ([[Game Feel]]).

## Standards
- **Plain ModuleScripts.** One server entry Script and one client entry LocalScript that require modules. No frameworks, no dependencies. See [[Script Architecture]].
- **`--!strict` typed Luau** in every module. Annotate function parameters and returns, export the types other modules use.
- **Services at the top.** `local Players = game:GetService("Players")`.
- **Modern APIs only.** `task.wait`, `task.spawn`, `task.delay`, `task.defer`. Never `wait`, `spawn`, `delay`.
- **Event driven, not polling.** Signals and `GetPropertyChangedSignal` instead of `while true do wait()` loops. Per-frame work goes through one `RunService` connection.
- **Clean up everything.** Every connection, instance and thread gets a [[Events and Cleanup|Maid]]. Handle `PlayerRemoving` and `game:BindToClose`.
- **Never trust the client.** Every RemoteEvent goes through `RemoteGuard` ([[Script Module Library]], [[Networking and Security]]).
- **Server owns results, client owns feel.** The server decides damage, rewards and cooldowns. The client plays the animation, sound and effect immediately so the game never feels laggy ([[Game Feel]]).
- **Small modules, one job each.** Tunables (cooldowns, damage, speeds) live in a config module, not as magic numbers.
- **Wrap failures.** `pcall` anything that can fail (DataStore, HTTP, Marketplace) and retry ([[Data and Saving]]).
- **Naming.** `PascalCase` modules/classes/services, `camelCase` locals/functions, `UPPER_SNAKE` constants.

## Notes in this area
- [[Script Architecture]] - folder layout, entry scripts, loading order
- [[Script Module Library]] - tested modules to copy: Signal, Maid, Cooldown, RemoteGuard, AbilityService, HitCheck, Spawner, PathMover
- [[Events and Cleanup]] - signals, Maid, leak-free patterns
- [[Tools and Abilities]] - abilities, cooldowns, hit detection, projectiles
- [[NPCs and Spawners]] - enemy AI, pathfinding, spawners, waves
- [[Module Pattern]] - class template
- [[Scripting Pitfalls]]

Back to [[00 Home]]
