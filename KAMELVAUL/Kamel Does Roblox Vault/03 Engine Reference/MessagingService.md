---
tags: [roblox, engine-reference, messaging]
---

# MessagingService

Reference card for sending quick messages between live servers of the same experience. **Server only.**

## What it's for
- "Shout" a small message to every server that is listening on a topic.
- Good for: global announcements, "a rare item just dropped" pop-ups, telling a server to teleport its players, live event start signals, kicking a banned player from whatever server they are in.
- It is a **nudge**, not storage. Servers that start later never see old messages.

## Key API

| Name | What it does |
|---|---|
| `MessagingService:PublishAsync(topic, message)` | Sends `message` to every server subscribed to `topic`. Yields. |
| `MessagingService:SubscribeAsync(topic, callback)` | Starts listening. Returns an `RBXScriptConnection`. Yields. |
| `callback(packet)` | Gets a table: `packet.Data` is the message you sent, `packet.Sent` is when it was sent (Unix time). |
| `connection:Disconnect()` | Stops listening to that topic. |

`message` can be a string, number, boolean, or a table of those (it is sent as JSON).

## Example: global announcement
`Script` in `ServerScriptService`. A `RemoteEvent` named `Announce` lives in `ReplicatedStorage`.

```lua
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local announceRemote = ReplicatedStorage:WaitForChild("Announce") :: RemoteEvent
local TOPIC = "GlobalAnnouncement"

-- Subscribe once when the server starts
local subscribed, result = pcall(function()
	return MessagingService:SubscribeAsync(TOPIC, function(packet)
		local text = packet.Data
		if typeof(text) == "string" then
			announceRemote:FireAllClients(text)
		end
	end)
end)
if not subscribed then
	warn("Subscribe failed: " .. tostring(result))
end

-- Call this from your admin command or event system
local function announceEverywhere(text: string)
	local ok, err = pcall(function()
		MessagingService:PublishAsync(TOPIC, text)
	end)
	if not ok then
		warn("Publish failed: " .. tostring(err))
	end
end

-- Example: announceEverywhere("Double coins event starts now!")
```

## Gotchas
- **Not guaranteed delivery.** Messages are best effort. They can arrive late, out of order, or not at all. Never send something that must happen exactly once (like giving currency) only through MessagingService.
- **Pattern for important stuff:** write the truth to a [[DataStoreService]] or [[MemoryStoreService]] key, then publish a message that says "go check key X". Servers that miss the message can still read the key later.
- **The sending server gets its own message** if it is subscribed to that topic. Don't double-handle it.
- **Subscribe once per topic per server**, at startup. Subscribing inside `PlayerAdded` or a loop wastes your limit.
- **Wrap both calls in `pcall`.** Both can fail and both are rate limited.
- **Keep messages tiny.** Send IDs and short strings, not whole player profiles.
- **Server only.** A LocalScript cannot publish. If a player triggers a global action, they fire a remote, the server checks it, then the server publishes.
- **Filter player text.** If a message contains text a player typed, filter it with TextService before showing it to other players.

## Limits
- Message size is small (about 1 KB). Topic name length, publish rate, and subscription counts all have limits that scale with server size: check the Creator Docs for current limits.

## Related
- [[MemoryStoreService]]
- [[DataStoreService]]
- [[TeleportService]]
- [[Updates and Events]]
