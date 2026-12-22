---
tags: [roblox, engine-reference, players]
---

# Players Service

Reference card for the `Players` service and `Player` objects: who is in the server, when they join and leave, and their characters. Used on **both** sides.

## What it's for
- Running code when a player joins or leaves (load data, make leaderstats, save data).
- Finding a player from a character, a UserId, or a touched part.
- On the client, `Players.LocalPlayer` is "me".

## Key API: Players

| Name | What it does |
|---|---|
| `Players.PlayerAdded` | Event `(player)` when someone joins. |
| `Players.PlayerRemoving` | Event `(player, reason)` just before someone leaves. `reason` is an `Enum.PlayerExitReason`. |
| `Players:GetPlayers()` | Array of everyone in the server now. |
| `Players.LocalPlayer` | The local player. **Client only** (it is `nil` on the server). |
| `Players:GetPlayerFromCharacter(model)` | Player for a character model, or `nil` (great for `Touched`). |
| `Players:GetPlayerByUserId(userId)` | Player in this server with that UserId, or `nil`. |
| `Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)` | Avatar picture for an ImageLabel. Yields. |
| `Players:GetNameFromUserIdAsync(id)` / `GetUserIdFromNameAsync(name)` | Look up users who may be offline. Yields, can error. |
| `Players:BanAsync(config)` / `UnbanAsync(config)` | Official ban system. Server only. |
| `Players.CharacterAutoLoads` | Turn off to control spawning yourself. |
| `Players.RespawnTime` | Seconds before respawn. |
| `Players.MaxPlayers` | Server size (read only, set in Game Settings). |

## Key API: Player

| Name | What it does |
|---|---|
| `player.UserId` | Unique number that never changes. Use it for saving. |
| `player.Name` / `player.DisplayName` | Username / display name (display names are not unique). |
| `player.Character` | Their current character Model, or `nil` while dead or loading. |
| `player.CharacterAdded` / `CharacterRemoving` | Events each time a character spawns / is removed. |
| `player.CharacterAppearanceLoaded` | Fires once accessories and clothes are loaded. |
| `player:LoadCharacterAsync()` | Spawn or respawn the character. Server only. |
| `player:Kick(message)` | Removes the player with a message. |
| `player:IsInGroupAsync(groupId)` | `true` if in the group. Yields, can error. |
| `player:GetJoinData()` | Server only. Info about how they arrived (teleport data and more). |
| `player.Team` | Their `Team`, if you use teams. |

## Example: safe join handling
`Script` in `ServerScriptService`.

```lua
local Players = game:GetService("Players")

local function onCharacterAdded(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Connect(function()
		print(character.Name .. " died")
	end)
end

local function onPlayerAdded(player: Player)
	print(player.Name .. " joined (UserId " .. player.UserId .. ")")
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
-- Players who joined before this script started running:
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player: Player)
	print(player.Name .. " left")
end)
```

Client (`LocalScript`):

```lua
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
```

## Gotchas
- **PlayerAdded can fire before your script connects** (common in Studio, and when your script yields first). Always also loop `GetPlayers()` after connecting.
- **Characters respawn.** Each respawn is a brand-new Model. Old references to the character, Humanoid, or parts are dead. Re-grab them in `CharacterAdded`.
- **Parts may not exist yet** in `CharacterAdded`. Use `WaitForChild("Humanoid")` and `WaitForChild("HumanoidRootPart")`.
- **`player.Character` can be `nil`.** Check before using it, especially in loops and remotes.
- **Save with `UserId`, not `Name`.** Usernames can change.
- **`LocalPlayer` is client only.** On the server, you get the player from events (`PlayerAdded`, `OnServerEvent`, `Touched` + `GetPlayerFromCharacter`).
- **PlayerRemoving + shutdown:** when the last player leaves, the server may close quickly. Also save in `game:BindToClose`. See [[DataStoreService]].
- **Kicking from the client** only works on yourself. Kick other players from the server.
- **Deprecated:** `LoadCharacter` (use `LoadCharacterAsync`), `IsInGroup` (use `IsInGroupAsync`), `GetRankInGroup`, `NumPlayers`.

## Related
- [[Currency and Leaderstats]]
- [[Player Data Saving]]
- [[Teams]]
- [[Events and Connections]]
- [[Client vs Server]]
