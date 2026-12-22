---
tags: [roblox, engine-reference, chat]
---

# TextChatService

Reference card for Roblox's in-game text chat: chat tags, system messages, bubble chat, and chat commands. Used on **both** sides (different parts on each).

## What it's for
- The built-in chat window and bubble chat.
- Adding chat tags like `[VIP]` or `[Owner]` in front of names.
- Showing system messages ("Round starting!").
- Custom slash commands (`/spectate`, `/help`).

The old Lua chat system (the `Chat` service with `ChatVersion = LegacyChatService`) is retired. Only use TextChatService.

## Main pieces

| Name | Side | What it does |
|---|---|---|
| `TextChatService.TextChannels.RBXGeneral` | Both | The default channel everyone talks in (made when `CreateDefaultTextChannels` is on). |
| `TextChatService.TextChannels.RBXSystem` | Both | Default channel for system messages. |
| `textChannel:SendAsync(text)` | Client | Sends a chat message as the local player. |
| `textChannel:DisplaySystemMessage(text)` | Client | Shows a message in this player's chat window only. |
| `textChannel:AddUserAsync(userId)` | Server | Adds a player to a custom channel (team chat, party chat). |
| `textChannel.ShouldDeliverCallback` | Server | Decide if a message is delivered to a given player. |
| `TextChatService.OnIncomingMessage` | Client | Callback to change how a message looks (prefix tags, colors). |
| `TextChatService.OnBubbleAdded` | Client | Callback to style bubble chat per message. |
| `TextChatService.MessageReceived` | Client | Event for every message this client receives. |
| `TextChatService:CanUserChatAsync(userId)` | Server | Whether a user is allowed to chat at all. |
| `TextChatCommand` (instance) | Both | A chat command. `PrimaryAlias` / `SecondaryAlias` like `"/help"`. `Triggered(textSource, text)` event. |
| `ChatWindowConfiguration`, `ChatInputBarConfiguration`, `BubbleChatConfiguration` | Studio | Children of TextChatService that change the chat's look. |

`TextChatMessage` fields you'll use: `Text`, `PrefixText` (the name part), `TextSource` (has `UserId`), `TextChannel`, `Status`.

## Example: [VIP] chat tag
`LocalScript` in `StarterPlayerScripts`. The server sets `player:SetAttribute("IsVIP", true)` for pass owners.

```lua
local TextChatService = game:GetService("TextChatService")
local Players = game:GetService("Players")

TextChatService.OnIncomingMessage = function(message: TextChatMessage)
	local properties = Instance.new("TextChatMessageProperties")
	local source = message.TextSource
	if source then
		local player = Players:GetPlayerByUserId(source.UserId)
		if player and player:GetAttribute("IsVIP") then
			properties.PrefixText = "<font color='#FFC83D'>[VIP]</font> " .. message.PrefixText
		end
	end
	return properties
end
```

System message from the server: fire a RemoteEvent, then on the client:

```lua
local TextChatService = game:GetService("TextChatService")
local channel = TextChatService:WaitForChild("TextChannels"):WaitForChild("RBXSystem") :: TextChannel
channel:DisplaySystemMessage("<font color='#7FD1FF'>Round starting in 10 seconds!</font>")
```

Chat command (server `Script`; create a `TextChatCommand` with `PrimaryAlias = "/help"` inside TextChatService in Studio):

```lua
local TextChatService = game:GetService("TextChatService")
local helpCommand = TextChatService:WaitForChild("HelpCommand") :: TextChatCommand

helpCommand.Triggered:Connect(function(textSource: TextSource, _text: string)
	print("User " .. textSource.UserId .. " asked for help")
	-- fire a RemoteEvent to show them a help panel
end)
```

## Gotchas
- **Only one `OnIncomingMessage` callback** per side. Assigning it again replaces the old one. Put all tag logic in one script.
- **`OnIncomingMessage` must return quickly** and must not yield. Read cached values (attributes), never call web APIs there.
- **Change `PrefixText` through the returned `TextChatMessageProperties`,** not by editing `message` directly.
- **`DisplaySystemMessage` is client only.** The server must tell clients (RemoteEvent) to show it.
- **Chat messages are filtered automatically.** But any *other* player-written text you show to others (pet names, sign text, trade notes) must be filtered by you on the server with `TextService:FilterStringAsync`, then `GetNonChatStringForBroadcastAsync()`. Showing unfiltered text breaks Roblox rules.
- **Rich text** (`<font color>`, `<b>`) works in prefixes and system messages. Never put raw player text inside rich text tags without escaping it.
- **Some players can't chat** (age or parent settings). Don't make chat required to play.
- **Commands:** check permissions on the server inside `Triggered` (for example admin-only commands). Anyone can type the alias.
- **Deprecated:** `TextChatService.ChatVersion` and the whole legacy chat system.

## Related
- [[Game Passes]]
- [[Attributes]]
- [[Players Service]]
- [[Never Trust the Client]]
