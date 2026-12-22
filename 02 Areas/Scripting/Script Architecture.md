---
type: note
tags: [scripting, architecture]
status: active
---

# Script Architecture

Plain ModuleScripts, one entry point per side.

## Folder layout
```
ReplicatedStorage
  Shared            (Folder, modules both sides use: Config, Signal, Maid, Cooldown, Types)
  Remotes           (Folder, RemoteEvents/RemoteFunctions, created by the server entry script)
ServerScriptService
  Main              (Script, the only server Script)
  Services          (Folder, server modules: DataService, AbilityService, SpawnService...)
  Lib               (Folder, server-only helpers: RemoteGuard, HitCheck, PathMover, Spawner)
StarterPlayer
  StarterPlayerScripts
    Main            (LocalScript, the only client script)
    Controllers     (Folder, client modules: InputController, CameraController, UIController...)
```

## Rules
- **One Script per side.** `Main` requires every module in `Services` (or `Controllers`), then calls `Init()` on all, then `Start()` on all. Init sets up state only. Start connects events and may use other modules.
- **Shared code goes in ReplicatedStorage/Shared.** Server-only secrets and logic stay in ServerScriptService, never in ReplicatedStorage.
- **Modules return a table.** Services are singletons (plain table of functions). Objects (enemies, abilities) use the class pattern ([[Module Pattern]]).
- **No circular requires.** If A needs B and B needs A, move the shared part into a third module or pass a Signal.
- **Remotes are created by the server at startup** inside `ReplicatedStorage/Remotes`, then the client uses `WaitForChild`.
- **Config module.** `Shared/Config.luau` holds every tunable number so balance changes never touch logic.

## Server Main (pattern, not run in a place)
```lua
--!strict
local ServerScriptService = game:GetService("ServerScriptService")
local services = {}
for _, mod in ServerScriptService.Services:GetChildren() do
	if mod:IsA("ModuleScript") then
		local ok, result = pcall(require, mod)
		if ok then services[mod.Name] = result else warn("Failed to load", mod.Name, result) end
	end
end
for name, svc in services do if svc.Init then svc.Init() end end
for name, svc in services do if svc.Start then task.spawn(svc.Start) end end
```
The client `Main` is identical with `StarterPlayerScripts.Controllers`.

## Client / server split
| Decision | Where |
|---|---|
| Damage, rewards, currency, inventory, cooldowns | Server |
| Animation, sound, particles, camera, UI feedback | Client, immediately on input |
| Movement of the player character | Client (default Roblox networking) |
| Movement of NPCs | Server, network ownership to the server |
| Visual-only projectiles | Client, server does the real hit check |

## Request flow
1. Client input -> play feedback instantly ([[Game Feel]]).
2. Client fires a RemoteEvent with only the minimum data (ability name, aim direction).
3. Server `RemoteGuard` validates types and rate, `AbilityService` checks cooldown and rules, executes.
4. Server replies with the result; client reconciles (corrects the prediction only if the server disagreed).

Related: [[Scripting]], [[Script Module Library]]
