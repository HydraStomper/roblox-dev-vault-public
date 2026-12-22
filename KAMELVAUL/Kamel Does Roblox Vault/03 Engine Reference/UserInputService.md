---
tags: [roblox, engine-reference, input]
---

# UserInputService

Reference card for reading raw keyboard, mouse, touch, and gamepad input. **Client only** (LocalScripts).

## What it's for
- Detecting key presses, clicks, taps, and gamepad buttons.
- Knowing which device the player is using, so you can show the right UI and button hints.
- Locking or hiding the mouse (shooters, custom cameras).

For actions that also need an on-screen mobile button, see [[ContextActionService]].

## Key API

| Name | What it does |
|---|---|
| `UserInputService.InputBegan` | Event `(input, gameProcessedEvent)` when a key/button/touch starts. |
| `UserInputService.InputEnded` | Event `(input, gameProcessedEvent)` when it is released. |
| `UserInputService.InputChanged` | Event for movement: mouse move, scroll wheel, thumbsticks. |
| `UserInputService:IsKeyDown(Enum.KeyCode.X)` | `true` if that key is held right now. |
| `UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)` | Is the mouse button held. |
| `UserInputService:GetMouseLocation()` | Mouse position on screen (`Vector2`). |
| `UserInputService.PreferredInput` | The player's main input type: `Enum.PreferredInput.KeyboardAndMouse`, `Gamepad`, or `Touch`. |
| `UserInputService:GetLastInputType()` / `LastInputTypeChanged` | The last device used (switches when they pick up a controller). |
| `TouchEnabled` / `KeyboardEnabled` / `MouseEnabled` / `GamepadEnabled` | Which devices exist. |
| `UserInputService.MouseBehavior` | `Default`, `LockCenter`, or `LockCurrentPosition`. |
| `UserInputService.MouseIconEnabled` | Show or hide the mouse cursor. |
| `UserInputService.JumpRequest` | Fires when the player tries to jump (any device). |
| `UserInputService:GetStringForKeyCode(keyCode)` | Text for a key on the player's keyboard layout. |

`InputObject` fields: `KeyCode` (keys and gamepad buttons), `UserInputType` (`Keyboard`, `MouseButton1`, `Touch`, `Gamepad1`...), `UserInputState`, `Position`, `Delta`.

## Example: hold Shift to sprint
`LocalScript` in `StarterPlayerScripts`.

```lua
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local WALK_SPEED = 16
local SPRINT_SPEED = 26

local function setSpeed(speed: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = speed
	end
end

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return -- typing in chat or clicking a button, ignore
	end
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
		setSpeed(SPRINT_SPEED)
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
		setSpeed(WALK_SPEED)
	end
end)
```

## Gotchas
- **Check `gameProcessedEvent`.** It is `true` when the input was used by the game already (typing in chat, clicking a GUI button). If you ignore it, pressing "E" while chatting fires your ability.
- **Client only.** UserInputService does nothing useful in a server Script. To make input do something real, the client fires a remote with the **intent** ("use ability"), and the server checks and acts.
- **Don't send raw input to the server** every frame. Send actions, not key states.
- **Mobile has no keys.** Anything bound only to a keyboard key is impossible on phones. Add a button or use [[ContextActionService]].
- **Device checks:** `TouchEnabled` is also `true` on touchscreen laptops. To decide which UI to show, use `PreferredInput` and react when it changes (`GetPropertyChangedSignal("PreferredInput")`).
- **Mouse lock** (`LockCenter`) can be overwritten by the default camera scripts. If it keeps unlocking, set it again each frame in a `BindToRenderStep` callback.
- **`KeyCode` vs `UserInputType`:** mouse clicks and touches have `KeyCode = Unknown`. Check `UserInputType` for those.
- **Deprecated:** `ModalEnabled`, `VREnabled`, `UserHeadCFrame`. For new code, prefer UserInputService over the older `Player:GetMouse()` object.
- **Newer option:** Roblox also has the Input Action System (`InputContext`, `InputAction`, `InputBinding` instances) for cross-device bindings set up in Studio. Check the Creator Docs if you want to use it.

## Related
- [[ContextActionService]]
- [[Console and Controller UI]]
- [[Phone and Tablet UI]]
- [[GuiService and Selection]]
- [[Client vs Server]]
