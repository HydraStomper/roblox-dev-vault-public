---
tags: [roblox, engine-reference, analytics, retention]
---
# AnalyticsService Player Segments

`AnalyticsService:GetPlayerSegmentsAsync(player)` tells your server who a player is when they join: new or returning, how hooked they are this week, whether they spend, and how they found your game. Most devs only use AnalyticsService to **send** events. This one **reads** data back.

## The basics
- **Server only.** Call it from a Script in ServerScriptService. It throws on the client.
- **It can yield** the first time while Roblox fetches the data, so call it inside `task.spawn` or after your data has loaded, never in a way that blocks joining.
- **Cached per player** for the rest of that server's life. Calling it again is cheap.
- **Never throws for missing data.** If Roblox has nothing, you get `HasData = false` and every field is `Unknown`. Always handle that.
- Buckets are **coarse** on purpose (ranges, not exact numbers).

## What you get back
| Field | Enum | Values |
|---|---|---|
| `HasData` | bool | `true` if Roblox returned data |
| `UserNewReturningStatus` | `Enum.UserNewReturningStatus` | `New`, `Returning` |
| `WhenUserFirstPlayed` | `Enum.WhenUserFirstPlayed` | `Days0To30`, `Days31To90`, `Days91To180`, `Days181To365`, `Days366Plus` |
| `ExperienceActivationStatus` | `Enum.ExperienceActivationStatus` | `New`, `Active`, `Lapsed`, `Reactivated` (your game, last 30 days) |
| `EngagementLevel` | `Enum.EngagementLevel` | `Inactive`, `Low`, `Medium`, `High` (days played in the last 7) |
| `ActivePayerStatus` | `Enum.ActivePayerStatus` | `Never`, `Lapsed`, `Casual50Percent`, `Intermediate35Percent`, `Top15Percent` (spending in your game) |
| `PlatformSpenderStatus` | `Enum.PlayerPlatformSpenderStatus` | spending across all of Roblox |
| `PlatformActivationStatus` | `Enum.PlayerPlatformActivationStatus` | new / active / lapsed / reactivated on Roblox (last 60 days) |
| `UserAcquisitionSource` | `Enum.UserAcquisitionSource` | `HomeRecommendation`, `ContinueToPlay`, `Curation`, `Friends`, `Search`, `Teleport`, `Ads`, `HomeOther`, `Other`, `PendingAttribution` |

Every enum also has `Unknown`. Check the Creator Docs for the current list, Roblox may add values.

## Example: tailor the first minute
```lua
-- ServerScriptService/PlayerSegments.server.lua
local Players = game:GetService("Players")
local AnalyticsService = game:GetService("AnalyticsService")

local function onPlayerAdded(player: Player)
	local ok, segments = pcall(function()
		return AnalyticsService:GetPlayerSegmentsAsync(player)
	end)
	if not ok or not segments.HasData then
		player:SetAttribute("Segment", "Unknown")
		return
	end

	local segment = "Regular"
	if segments.UserNewReturningStatus == Enum.UserNewReturningStatus.New then
		segment = "New" -- show the short tutorial
	elseif segments.ExperienceActivationStatus == Enum.ExperienceActivationStatus.Reactivated then
		segment = "Comeback" -- show a welcome-back reward and what's new
	elseif segments.EngagementLevel == Enum.EngagementLevel.High then
		segment = "Hooked" -- skip hints, point at new content
	end

	player:SetAttribute("Segment", segment)
	print(`[Segments] {player.Name}: {segment}, source {segments.UserAcquisitionSource.Name}`)
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(onPlayerAdded, player)
end)
```
The client reads `player:GetAttribute("Segment")` to decide which welcome UI to show. The server still decides any reward ([[Never Trust the Client]]).

## Good uses
| Segment | Idea |
|---|---|
| New players | Short tutorial, no shop popup in the first minute ([[The First 30 Seconds]]) |
| Returning after a break (`Reactivated`) | "Welcome back" reward + a quick "what's new" panel ([[Updates and Events]]) |
| Highly engaged | Skip hints, show the next goal or the new update |
| Came from `Friends` | Make inviting and playing together easy ([[SocialService and Invites]]) |
| Came from `Ads` | Log it with your funnel events to see if ad players stay ([[Analytics Basics]]) |

## Be fair with spender data
- Using payer buckets to show **better value** or to stop spamming non-payers with offers is fine.
- Don't make the game worse or harder for people who don't pay, and don't pressure young players. Follow Roblox's monetization rules ([[Monetization Rules]]).
- Never show a player their bucket. It's for your design, not a label.

## Related
- [[Analytics Basics]]
- [[Retention]]
- [[The First 30 Seconds]]
- [[Players Service]]
