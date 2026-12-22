---
tags: [roblox, engine-reference, interaction]
---

# ProximityPrompt

Reference card for the "Press E to open" pop-up that appears when a player walks near something. Handle the result on the **server**; customize the look on the **client**.

## What it's for
- Interacting with the world: open doors, talk to NPCs, open a shop, pick up items, sit, start a quest.
- Works on keyboard, gamepad, and touch automatically (players tap it on mobile).
- Put it inside a `BasePart`, an `Attachment` (to place it exactly), or a `Model`.

## Key properties

| Name | What it does |
|---|---|
| `ActionText` | The verb shown, like `"Open"` or `"Talk"`. |
| `ObjectText` | The thing's name, like `"Door"` or `"Shopkeeper"`. |
| `HoldDuration` | Seconds to hold before it triggers. `0` = instant press. |
| `MaxActivationDistance` | How close the player must be (studs). |
| `KeyboardKeyCode` / `GamepadKeyCode` | Which keys trigger it (defaults: `E` and `ButtonX`). |
| `RequiresLineOfSight` | If `true`, hidden when something blocks the view. |
| `Enabled` | Turn the prompt on or off. |
| `Style` | `Enum.ProximityPromptStyle.Default` or `Custom` (you draw your own UI). |
| `Exclusivity` | Whether other prompts can show at the same time (`OnePerButton`, `OneGlobally`, `AlwaysShow`). |
| `ClickablePrompt` | Can be clicked/tapped with the mouse or finger. |
| `UIOffset` | Moves the prompt UI on screen (pixels). |

## Key events

| Name | Side | What it does |
|---|---|---|
| `Triggered` | Server and client | `(player)` when the press or hold completes. Do the real action here, on the server. |
| `TriggerEnded` | Server and client | `(player)` when the key is released after triggering. |
| `PromptButtonHoldBegan` / `PromptButtonHoldEnded` | Server and client | `(player)` when holding starts / stops. |
| `PromptShown` / `PromptHidden` | Client | The prompt appeared / disappeared for this player. Used for custom UI. |
| `ProximityPromptService.PromptTriggered` | Both | `(prompt, player)` for **every** prompt in the game. Good for one central handler. |

## Example: shop prompt
`Script` in `ServerScriptService`. A part `workspace.ShopStand` contains a ProximityPrompt; a RemoteEvent `OpenShop` is in `ReplicatedStorage`.

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local prompt = workspace:WaitForChild("ShopStand"):WaitForChild("ProximityPrompt") :: ProximityPrompt
local openShop = ReplicatedStorage:WaitForChild("OpenShop") :: RemoteEvent

prompt.ActionText = "Shop"
prompt.ObjectText = "Item Stand"
prompt.HoldDuration = 0.3
prompt.MaxActivationDistance = 10

local lastUse: { [Player]: number } = {}

prompt.Triggered:Connect(function(player: Player)
	-- small per-player cooldown
	local now = os.clock()
	if lastUse[player] and now - lastUse[player] < 1 then
		return
	end
	lastUse[player] = now

	openShop:FireClient(player)
end)
```

Central handler using tags + ProximityPromptService:

```lua
local ProximityPromptService = game:GetService("ProximityPromptService")

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, player: Player)
	if prompt:HasTag("Collectible") then
		-- give the item, then remove it
		prompt.Parent:Destroy()
	end
end)
```

## Gotchas
- **Do the action on the server.** `Triggered` fires on the server, so you don't need a remote to tell the server it was pressed. Still check the game state there (cooldown, enough coins, item still exists).
- **"Triggered" doesn't mean "allowed".** For anything valuable, check on the server that the player's character is actually close to the prompt, and check team, level, or whether the door is locked.
- **Line of sight:** with `RequiresLineOfSight = true`, an invisible part or the object's own model can hide the prompt. Place it on an Attachment in front of the object, or turn line of sight off.
- **Hold vs press:** use a short hold (0.2 to 0.5 s) for important actions so players don't trigger them by accident. Use instant for doors.
- **Too many prompts** close together are confusing. Use `Exclusivity` and keep `MaxActivationDistance` small.
- **Custom style:** with `Style = Custom`, nothing shows until your client code builds UI in `PromptShown` and removes it in `PromptHidden`.
- **Destroyed parents:** if you destroy the object, the prompt goes with it. Clean up per-player tables like `lastUse` in `PlayerRemoving`.
- **Gamepad and mobile:** the default prompt already shows the right button icon per device. Custom prompts must handle that themselves.

## Related
- [[Shop System]]
- [[Never Trust the Client]]
- [[Rate Limiting]]
- [[Console and Controller UI]]
- [[CollectionService]]
