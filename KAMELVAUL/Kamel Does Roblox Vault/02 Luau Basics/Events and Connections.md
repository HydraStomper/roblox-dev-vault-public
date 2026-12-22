---
tags: [roblox, luau-basics, events, connections]
---

# Events and Connections

How to react to things happening in the game with events, and how to clean up connections so they don't pile up.

## The basics

- An **event** (a signal, type `RBXScriptSignal`) fires when something happens: a player joins, a part is touched, a value changes.
- `:Connect(function)` runs your function every time it fires and gives back a **connection**.
- Use `:Connect`, never the old lowercase `:connect`.

```lua
local Players = game:GetService("Players")

local connection = Players.PlayerAdded:Connect(function(player)
	print("[Join]", player.Name)
end)

-- later, to stop listening:
connection:Disconnect()
```

## Ways to listen

| Method | Does |
|---|---|
| `event:Connect(fn)` | Run `fn` every time. Returns a connection |
| `event:Once(fn)` | Run `fn` only the next time, then disconnect itself |
| `event:Wait()` | Pause this thread until it fires, then return its values |

```lua
local character = player.Character or player.CharacterAdded:Wait()
```

## Events you'll use all the time

| Event | Side | Fires when |
|---|---|---|
| `Players.PlayerAdded` | Server | A player joins |
| `Players.PlayerRemoving` | Server | A player is leaving (save data here) |
| `player.CharacterAdded` | Both | Their character spawns or respawns |
| `humanoid.Died` | Both | The character dies |
| `part.Touched` | Both | Something touches the part |
| `instance:GetPropertyChangedSignal("Name")` | Both | That one property changes |
| `instance:GetAttributeChangedSignal("Level")` | Both | That attribute changes |
| `intValue.Changed` | Both | A ValueObject's value changes (passes the new value) |
| `button.Activated` | Client | A GUI button is clicked or tapped |
| `remote.OnServerEvent` | Server | A client fires a RemoteEvent |
| `remote.OnClientEvent` | Client | The server fires a RemoteEvent |
| `RunService.Heartbeat` | Both | Every frame, after physics |

## Players who joined before your script

In Studio especially, a player can join before your `PlayerAdded` connection exists. Handle both:

```lua
local Players = game:GetService("Players")

local function onPlayerAdded(player: Player)
	print("[Join]", player.Name)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
```

Same idea for characters: connect `CharacterAdded`, then also run your function on `player.Character` if it already exists.

## Touched needs a debounce

`Touched` fires many times per touch (every body part, every frame of contact). Without a debounce, one step gives 20 coins.

```lua
local Players = game:GetService("Players")
local pad = workspace:WaitForChild("CoinPad")
local cooldowns: { [Player]: boolean } = {}

pad.Touched:Connect(function(hit)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if not player or cooldowns[player] then return end
	cooldowns[player] = true
	print("[Pad]", player.Name, "touched")
	task.delay(1, function()
		cooldowns[player] = nil
	end)
end)
```

## Cleaning up

Connections stay alive until you disconnect them or the object is destroyed. Leftover connections cause memory leaks and code running twice.

- Calling `:Destroy()` on an instance disconnects the connections on that instance's own events.
- Connections to **other** things (like `RunService.Heartbeat` or a remote) keep running until you disconnect them.
- Store them and disconnect when done:

```lua
local RunService = game:GetService("RunService")
local connections: { RBXScriptConnection } = {}

-- update, remote and onMessage are your own function / RemoteEvent
table.insert(connections, RunService.Heartbeat:Connect(update))
table.insert(connections, remote.OnClientEvent:Connect(onMessage))

local function cleanup()
	for _, conn in connections do
		conn:Disconnect()
	end
	table.clear(connections)
end
```

- Clear per-player tables in `PlayerRemoving`, like the cooldowns above.

## Your own events

- **BindableEvent**: send a signal between scripts on the **same** side (server to server, or client to client). `:Fire(...)` and `.Event:Connect(...)`.
- **RemoteEvent**: send between server and client. See [[RemoteEvents and RemoteFunctions]].

## Common mistakes

- Connecting inside a loop or inside another event without disconnecting (connections stack up, code runs 2x, 3x, 10x).
- Connecting `CharacterAdded` inside `CharacterAdded`.
- No debounce on `Touched`.
- Heavy work inside `Heartbeat` / `RenderStepped` every frame.
- Using `.Changed` on a regular Instance and expecting just one property; use `GetPropertyChangedSignal` instead.

## Related
- [[Client vs Server]]
- [[RemoteEvents and RemoteFunctions]]
- [[RunService]]
- [[Players Service]]
- [[Common Luau Errors]]
