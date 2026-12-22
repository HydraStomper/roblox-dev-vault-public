---
tags: [roblox, engine-reference, social]
---

# SocialService and Invites

Reference card for the friend invite prompt and passing data to invited friends. Prompts are shown from the **client**; join data is read on the **server**.

## What it's for
- Showing Roblox's "Invite friends" pop-up from your own button.
- Inviting one specific friend, with a custom message.
- Sending a small piece of **launch data** to the friend who joins (like "join my party" or "spawn at the arena").
- Also on SocialService: experience events and RSVP prompts, party info, and call invites (check the Creator Docs if you need those).

## Key API

| Name | Side | What it does |
|---|---|---|
| `SocialService:CanSendGameInviteAsync(player, recipientId?)` | Client | `true` if this player is allowed to send invites right now. Yields, can error. |
| `SocialService:PromptGameInvite(player, options?)` | Client | Opens the invite pop-up. |
| `SocialService.GameInvitePromptClosed` | Client | Event `(player, recipientIds)` when the pop-up closes. |
| `ExperienceInviteOptions` (instance) | Client | Optional settings for the invite. |
| `options.PromptMessage` | Client | Custom text shown on the sender's pop-up. |
| `options.InviteUser` | Client | UserId of one friend to invite directly. |
| `options.InviteMessageId` | Client | ID of a notification string made on the Creator Dashboard (the message the friend sees). |
| `options.LaunchData` | Client | A short string sent to the joining friend. |
| `player:GetJoinData().LaunchData` | Server | Read the launch data when the invited player joins. |

## Example: invite button
`LocalScript` inside a `TextButton`.

```lua
local SocialService = game:GetService("SocialService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local button = script.Parent :: TextButton

local function canInvite(): boolean
	local ok, result = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	return ok and result == true
end

-- Hide the button on devices or accounts that can't invite
button.Visible = canInvite()

button.Activated:Connect(function()
	if not canInvite() then
		return
	end
	local options = Instance.new("ExperienceInviteOptions")
	options.PromptMessage = "Come play with me!"
	options.LaunchData = HttpService:JSONEncode({ inviter = player.UserId })
	SocialService:PromptGameInvite(player, options)
end)
```

Reading launch data on the server (`Script` in `ServerScriptService`):

```lua
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

Players.PlayerAdded:Connect(function(player)
	local launchData = player:GetJoinData().LaunchData
	if typeof(launchData) ~= "string" or launchData == "" then
		return
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(launchData)
	end)
	if ok and typeof(data) == "table" then
		print(player.Name .. " joined from an invite by " .. tostring(data.inviter))
	end
end)
```

## Gotchas
- **Check `CanSendGameInviteAsync` first** (in `pcall`). Some players and platforms can't send invites. Calling the prompt anyway does nothing and looks broken.
- **Only open the prompt from a player action** (a button press). Popping it up automatically is annoying and players leave.
- **Launch data is short** (a small string, about 200 characters). Encode tables with `JSONEncode`, and decode with `pcall`.
- **Launch data comes from a client**, so treat it as untrusted. Use it for harmless things (which party to join), never for rewards or items.
- **Launch data may arrive late.** If it's empty right at join, check again a few times over the next seconds.
- **Don't reward "invite sent".** `GameInvitePromptClosed` can't prove anyone was invited or joined, and paying for invites invites abuse. If you reward referrals, reward when the friend actually joins and plays, and follow Roblox's rules on incentives.
- **Custom prompt text** that is too long isn't shown. Keep it to one short line.
- **`InviteMessageId`** must point to a notification string you created for this experience on the Creator Dashboard.
- **Studio:** the real invite pop-up may not behave like a live server. Test invites in a published game.
- **Deprecated:** `PromptLinkSharing` (use `PromptLinkSharingAsync`).

## Related
- [[Retention]]
- [[The First 30 Seconds]]
- [[Players Service]]
- [[HttpService and JSON]]
- [[Group Join Reward]]
