---
tags: [roblox, luau-basics, explorer, script-locations]
---

# Where Scripts Go

Which Explorer folder each kind of script and object belongs in, and why putting it in the wrong place makes it silently do nothing.

## The main containers

| Container | Runs | Seen by clients? | Put here |
|---|---|---|---|
| **ServerScriptService** | Scripts run on server | No | All server Scripts, server-only ModuleScripts |
| **ServerStorage** | Nothing runs | No | Server-only models, tools, maps to clone in later |
| **ReplicatedStorage** | Nothing runs on its own | Yes | Shared ModuleScripts, RemoteEvents, models both sides need |
| **ReplicatedFirst** | LocalScripts run first on client | Yes | Loading screen only |
| **StarterPlayer > StarterPlayerScripts** | LocalScripts run once per player | Yes | Most client code: input, camera, client controllers |
| **StarterPlayer > StarterCharacterScripts** | Copied into the character each spawn | Yes | Code that resets when the character respawns |
| **StarterGui** | Copied into each player's PlayerGui | Yes | ScreenGuis and the LocalScripts that drive them |
| **StarterPack** | Copied into each player's Backpack | Yes | Tools every player starts with |
| **Workspace** | Server Scripts run here (avoid) | Yes | The 3D world: parts, models, map |
| **Teams**, **Lighting**, **SoundService** | Settings containers | Yes | Teams, sky/atmosphere, sound groups |

## Simple layout to copy

```
ServerScriptService
  Main (Script)            -- or one Script per system
  Systems
    DataServer (ModuleScript or Script)
    ShopServer
  ServerConfig (ModuleScript)   -- secrets: admin ids, code rewards

ServerStorage
  Maps
  Tools

ReplicatedStorage
  Shared
    Config (ModuleScript)       -- prices, cooldowns, speeds
    Util (ModuleScript)
  Remotes (Folder)
    BuyItem (RemoteEvent)
    RequestData (RemoteFunction)

StarterPlayer
  StarterPlayerScripts
    ShopClient (LocalScript)
    InputClient (LocalScript)

StarterGui
  ShopGui (ScreenGui)
    ShopGuiClient (LocalScript)
```

## Where each script type runs

- **Script**: runs on the server when it's in Workspace or ServerScriptService.
- **LocalScript**: runs on the client only when it's inside something the player owns: StarterPlayerScripts, StarterCharacterScripts, PlayerGui (from StarterGui), Backpack (from StarterPack), the player's character, or ReplicatedFirst.
- **A LocalScript in Workspace or ServerScriptService does nothing.** No error, it just never runs.
- **ModuleScript**: never runs by itself. It runs when something calls `require` on it, on whichever side called it.
- **RunContext**: Scripts have a `RunContext` property (Legacy, Server, Client) that can change where they run. If you don't know you need it, leave it on Legacy and use the layout above.

## Rules of thumb

- Server code goes in **ServerScriptService**, not Workspace. Scripts in Workspace are easy to lose, duplicate, or delete along with a model.
- Anything a client must `require` or `WaitForChild` must be in a replicated place (usually **ReplicatedStorage**).
- Anything secret goes in **ServerScriptService** or **ServerStorage**. Clients (and exploiters) can read everything that replicates.
- UI LocalScripts live **inside their ScreenGui**, so they get copied along with it.
- If a ScreenGui should keep its state after the player dies, set `ResetOnSpawn = false` on it.

## Paths in code

```lua
-- Server
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

-- Client: use WaitForChild, because things may not have arrived yet
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local player = game:GetService("Players").LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
```

On the server, things placed in Studio exist when the game starts. On the client, they stream in, so use `WaitForChild` for anything the client reaches for at startup.

## Common mistakes

- LocalScript in Workspace or ServerScriptService (never runs).
- Server Script inside StarterGui or a ScreenGui. UI code belongs in LocalScripts; the server should only send the UI data through remotes.
- Editing `StarterGui` from code to change a player's screen. Change `player.PlayerGui` instead; StarterGui is only the template.
- Putting RemoteEvents in ServerStorage (clients can't find them; `WaitForChild` hangs forever).
- Putting the config with code rewards in ReplicatedStorage (anyone can read the codes).

## Related
- [[Client vs Server]]
- [[ModuleScripts]]
- [[RemoteEvents and RemoteFunctions]]
- [[Common Luau Errors]]
- [[CLAUDE.md Starter]]
