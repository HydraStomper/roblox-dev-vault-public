---
tags: [roblox, engine-reference, badges]
---

# BadgeService

Reference card for awarding badges (achievements that show on a player's Roblox profile). Awarding is **server only**.

## What it's for
- Rewarding milestones: "Welcome", "Beat level 10", "Found the secret room", "Played during the launch event".
- Badges are created on the Creator Dashboard for your experience. Your script only awards them by ID.

## Key API

| Name | What it does |
|---|---|
| `BadgeService:AwardBadgeAsync(userId, badgeId)` | Gives the badge. Returns `true` if it was awarded. Yields, can error. Server only. |
| `BadgeService:UserHasBadgeAsync(userId, badgeId)` | `true` if they already own it. Yields, can error. |
| `BadgeService:CheckUserBadgesAsync(userId, badgeIds)` | Checks several badges for one user in a single call (fewer requests than many `UserHasBadgeAsync` calls). Yields. |
| `BadgeService:GetBadgeInfoAsync(badgeId)` | Table with `Name`, `Description`, `IconImageId`, `IsEnabled`. |

## Example: award a badge safely
`Script` in `ServerScriptService`.

```lua
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")

local WELCOME_BADGE_ID = 0 -- your badge id from the Creator Dashboard

local function awardBadge(player: Player, badgeId: number)
	-- 1. Skip the award call if they already have it
	local okHas, hasBadge = pcall(function()
		return BadgeService:UserHasBadgeAsync(player.UserId, badgeId)
	end)
	if not okHas then
		warn("Badge check failed: " .. tostring(hasBadge))
		return
	end
	if hasBadge then
		return
	end

	-- 2. Award it
	local okAward, result = pcall(function()
		return BadgeService:AwardBadgeAsync(player.UserId, badgeId)
	end)
	if not okAward then
		warn("Badge award failed: " .. tostring(result))
	end
end

Players.PlayerAdded:Connect(function(player)
	awardBadge(player, WELCOME_BADGE_ID)
end)
```

Award on an in-game milestone (from your own server code):

```lua
local LEVEL_10_BADGE_ID = 0 -- your badge id

local function onLevelReached(player: Player, level: number)
	if level == 10 then
		task.spawn(awardBadge, player, LEVEL_10_BADGE_ID)
	end
end
```

## Gotchas
- **Server only.** A LocalScript can't award badges. The server must decide the player earned it (never award just because a client fired a remote saying "I beat the boss").
- **Wrap every call in `pcall`.** Web calls fail sometimes. A failed badge call must never break your join code or round logic.
- **Calls yield.** Use `task.spawn` so awarding a badge doesn't pause the rest of your code.
- **Check before awarding** to save requests, and cache the result for the session (store owned badges in a table or attribute).
- **The badge must be enabled** and belong to this experience. Disabled or wrong-experience badges fail.
- **Badge IDs are numbers.** Keep them in one config ModuleScript so you don't paste wrong IDs around.
- **Don't spam awards** inside `Touched` handlers. A touch fires many times a second. Debounce per player.
- **Deprecated:** `AwardBadge`, `UserHasBadge`, `IsDisabled`, `IsLegal`. Use the `Async` versions above.

## Limits
- Creating badges (free per day vs paid), request rates, and how many IDs `CheckUserBadgesAsync` accepts: check the Creator Docs for current limits.

## Related
- [[Retention]]
- [[Quests System]]
- [[Players Service]]
- [[Never Trust the Client]]
