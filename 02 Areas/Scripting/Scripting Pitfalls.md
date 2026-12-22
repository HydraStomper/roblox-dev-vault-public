---
type: note
tags: [scripting]
status: active
---

# Scripting Pitfalls

- Memory leaks from undisconnected events and uncleaned tables ([[Events and Cleanup]]).
- `WaitForChild` without a timeout on things that may never exist.
- `Touched` for gameplay logic that needs reliability or security: use raycasts and spatial queries ([[Tools and Abilities]]).
- Trusting any RemoteEvent argument. Check type, range, NaN and existence ([[Script Module Library]] RemoteGuard).
- Letting the client decide damage, currency or cooldowns.
- Looping over `workspace:GetDescendants()` repeatedly. Cache, or use `CollectionService` tags.
- Setting properties every frame that rarely change.
- Yielding inside event handlers without realizing it. Use `task.spawn` when a handler must wait.
- Forgetting `Players.PlayerRemoving` and `game:BindToClose` cleanup.
- Relying on `ResetOnSpawn` defaults for GUIs ([[02 Areas/UI/UI]]).
- Using deprecated `wait`, `spawn`, `delay`.
- Waiting on the server for a round trip before giving feedback. Play feedback first, correct later ([[Game Feel]]).
- One `Heartbeat` connection per object. Use one per system.
- NPCs left with client network ownership: jitter and exploitable.
- Posing an avatar as a statue by editing Motor6D `C0`. Rigs from `CreateHumanoidModelFromDescription` now use AnimationConstraint joints, and a server animation track frozen with `AdjustSpeed(0)` poses the rig on the server only. Instead: play the emote on the server, freeze it, record every part's CFrame, anchor every part there, then destroy the joints. Keep the Humanoid (`RequiresNeck = false`) so clothing still shows (Make a Burger lobby statues, 2026-10-26).
- Testing a service by requiring its ModuleScript from the command bar or execute_luau. That gives a fresh, un-started copy, not the one the game is running. Test through the game's own remotes in Play (for example an owner-only dev panel command).
