---
tags: [roblox, engine-reference, input]
---

# ContextActionService

Reference card for binding an action (like "Reload") to several inputs at once, with an optional on-screen button for mobile. **Client only** (LocalScripts).

## What it's for
- One function that runs for a keyboard key, a gamepad button, **and** a touch button.
- Turning controls on and off with context: bind when a tool is equipped, unbind when it's put away.
- Overriding default controls for a while (for example, taking over a key while in a vehicle).

## Key API

| Name | What it does |
|---|---|
| `ContextActionService:BindAction(name, handler, createTouchButton, ...inputs)` | Binds `handler` to the inputs (KeyCodes or UserInputTypes). `true` for the 3rd argument adds a mobile button. |
| `ContextActionService:BindActionAtPriority(name, handler, createTouchButton, priority, ...inputs)` | Same, but you choose the priority (higher runs first). |
| `ContextActionService:UnbindAction(name)` | Removes the binding and its touch button. |
| `ContextActionService:SetTitle(name, text)` | Text on the mobile button. |
| `ContextActionService:SetImage(name, imageId)` | Icon on the mobile button. |
| `ContextActionService:SetPosition(name, udim2)` | Where the mobile button sits. |
| `ContextActionService:SetDescription(name, text)` | Description text for the action. |
| `ContextActionService:GetButton(name)` | The mobile `ImageButton`, so you can style it. Yields. |
| `ContextActionService:GetAllBoundActionInfo()` | Table of everything bound (for debugging). |

Handler signature: `function(actionName: string, inputState: Enum.UserInputState, inputObject: InputObject)`.
Return `Enum.ContextActionResult.Sink` (stop here) or `Enum.ContextActionResult.Pass` (let lower bindings also get this input). Returning nothing counts as Sink.

## Example: reload while a tool is equipped
`LocalScript` inside a `Tool`.

```lua
local ContextActionService = game:GetService("ContextActionService")

local tool = script.Parent :: Tool
local ACTION_NAME = "ReloadWeapon"

local function handleReload(_actionName: string, inputState: Enum.UserInputState, _input: InputObject)
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	print("Reloading")
	-- fire a RemoteEvent here so the server does the real reload
	return Enum.ContextActionResult.Sink
end

tool.Equipped:Connect(function()
	ContextActionService:BindAction(
		ACTION_NAME,
		handleReload,
		true, -- show a touch button on phones and tablets
		Enum.KeyCode.R,
		Enum.KeyCode.ButtonX
	)
	ContextActionService:SetTitle(ACTION_NAME, "Reload")
end)

tool.Unequipped:Connect(function()
	ContextActionService:UnbindAction(ACTION_NAME)
end)
```

## Gotchas
- **The handler runs for every state.** It fires on `Begin`, `End`, and sometimes `Change` or `Cancel`. If you don't check `inputState`, one key press runs your code twice.
- **Bindings stack.** Binding a new action to a key that is already bound puts the new one on top. Unbinding it gives control back to the old one.
- **You can block default controls.** Binding `Space`, `W`, or `ButtonA` and returning Sink stops jumping or walking. Return `Pass` if you only want to listen.
- **Touch buttons only show on touch devices** and only while the action is bound. Style them with `GetButton` or `SetImage`, and check they don't cover the jump button or thumbstick.
- **Always unbind** when the context ends (tool unequipped, menu closed, character died). Forgotten bindings are a common source of "my key stopped working" bugs.
- **Action names must be unique.** Binding the same name again replaces the old binding.
- **No `gameProcessedEvent` argument.** Unlike UserInputService, bound actions don't fire while the player is typing in a focused TextBox or the chat bar, so you don't need that check.
- **Client only.** The real effect (damage, reload ammo count) must still be decided on the server.
- **Newer option:** the Input Action System (`InputContext`, `InputAction`, `InputBinding`) is another way to set up cross-device controls. Check the Creator Docs for details. Don't mix both systems for the same action.
- **Deprecated:** `BindActionToInputTypes` (use `BindAction`).

## Related
- [[UserInputService]]
- [[Console and Controller UI]]
- [[Phone and Tablet UI]]
- [[RemoteEvents and RemoteFunctions]]
