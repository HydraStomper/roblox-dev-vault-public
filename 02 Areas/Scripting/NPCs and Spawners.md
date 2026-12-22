---
type: note
tags: [scripting, npc, ai]
status: active
---

# NPCs and Spawners

## NPC rules
- **Server runs NPC logic.** `model.PrimaryPart:SetNetworkOwner(nil)` so the server owns physics and movement is smooth for everyone.
- **State machine, not nested ifs.** States: Idle, Chase, Attack, Return, Dead. One `state` string, one transition function, one Heartbeat or `task.wait(0.2)` think loop per NPC (0.2s is enough for AI).
- **Detect with spatial queries**, not `Touched`: `GetPartBoundsInRadius` or distance checks to players, throttled.
- **Move with `PathMover.MoveTo`** for obstacles; use `Humanoid:MoveTo` directly in open areas.
- **Give up rules:** leash distance, lose-target timer, stuck timer (no progress in 2s -> repath or teleport back).
- **Attack through `AbilityService`-style cooldowns** so enemies obey the same rules as players.
- **Death:** disable AI, play effects, drop rewards, `Destroy` after the effect (Maid cleans).

## Spawners
- `Spawner.new({ maxAlive, interval, spawnFn })` keeps a population. `Spawner.RunWave(cfg, count)` runs a wave and returns when all are dead; loop it for wave games with rising `count`.
- Spawn in zones: random point inside a zone part, raycast down to find the floor, never inside players' view distance if avoidable.
- Cap total enemies per server and per zone ([[Performance]]).
- Stop spawners when no players are in range.

## Testing status
Spawner population logic tested. PathMover compiled but not run. State machine and detection are patterns only.

Related: [[Scripting]], [[Script Module Library]], [[Tools and Abilities]], [[Events and Cleanup]]
