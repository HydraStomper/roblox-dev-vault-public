---
tags: [roblox, engine-reference, ui]
---

# GuiService and Selection

Reference card for gamepad UI selection (which button is highlighted on console) and other GuiService helpers. **Client only** (LocalScripts).

## What it's for
- Console and controller players can't click. They move a highlight between buttons with the D-pad or thumbstick and press A. GuiService controls that highlight.
- Opening a menu with the first button already selected, and clearing selection when the menu closes.
- Knowing when the Roblox menu is open, and how much space the top bar takes.

## Key API: GuiService

| Name | What it does |
|---|---|
| `GuiService.SelectedObject` | The GUI object currently highlighted by gamepad. Set it to select a button; set `nil` to clear. |
| `GuiService:Select(parent)` | Selects the first selectable object inside `parent`. |
| `GuiService.GuiNavigationEnabled` | Whether gamepad navigation of your UI is allowed. |
| `GuiService.AutoSelectGuiEnabled` | Whether pressing the select button jumps into your UI automatically. |
| `GuiService.MenuIsOpen` | `true` while the Roblox escape menu is open. |
| `GuiService.MenuOpened` / `MenuClosed` | Events for the Roblox menu (pause timers, hide prompts). |
| `GuiService.TopbarInset` | `Rect` area the Roblox top bar uses, so your UI can avoid it. |
| `GuiService.ViewportDisplaySize` | Rough screen size class (`Enum.DisplaySize`), handy for layout choices. |
| `GuiService.PreferredTextSize` | Player's text size setting, for accessible UI. |

## Key API: GuiObject selection

| Name | What it does |
|---|---|
| `Selectable` | Can the gamepad highlight this object. Buttons default to `true`. Turn off for decoration. |
| `SelectionImageObject` | A custom GUI to use as the highlight instead of the default outline. |
| `NextSelectionUp` / `Down` / `Left` / `Right` | Force which object the highlight moves to in each direction. |
| `SelectionOrder` | Lower numbers are picked first when the engine chooses automatically. |
| `SelectionGroup` | Keeps navigation inside this container when it's set on a parent. |
| `SelectionGained` / `SelectionLost` | Events when this object gets or loses the highlight (good for hover effects on gamepad). |

## Example: open a shop with gamepad support
`LocalScript` inside a `ScreenGui` that has a `Shop` Frame with buttons in it.

```lua
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local shop = script.Parent:WaitForChild("Shop") :: Frame
local firstButton = shop:WaitForChild("BuyButton") :: GuiButton
local closeButton = shop:WaitForChild("CloseButton") :: GuiButton

local function usingGamepad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

local function openShop()
	shop.Visible = true
	if usingGamepad() then
		GuiService.SelectedObject = firstButton
	end
end

local function closeShop()
	shop.Visible = false
	-- Clear selection if it is still inside the hidden menu
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(shop) then
		GuiService.SelectedObject = nil
	end
end

closeButton.Activated:Connect(closeShop)
-- Call openShop() from your shop button, a ProximityPrompt remote, etc.

-- B button closes the shop on controller
UserInputService.InputBegan:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.ButtonB and shop.Visible then
		closeShop()
	end
end)
```

## Gotchas
- **Use `Activated`, not `MouseButton1Click`,** on buttons. `Activated` fires for mouse, touch, and gamepad A.
- **Always pick a starting button** when a menu opens on gamepad. Otherwise the player has no highlight and can't use the menu.
- **Clear the selection on close.** If `SelectedObject` stays on a hidden button, pressing A can trigger it or the highlight gets "lost".
- **Only visible objects can be selected.** Setting `SelectedObject` to a button whose frame is hidden doesn't work.
- **Turn off `Selectable` on decoration** (background images, labels) so the highlight doesn't land on things that do nothing.
- **Weird jumps:** if the highlight skips buttons or goes to the wrong side, set `NextSelection*` links or use `SelectionGroup` on the menu frame.
- **Give a clear highlight.** The default outline is thin. Use `SelectionImageObject` or `SelectionGained` to scale or color the button.
- **Pair with a back button.** Console players expect `ButtonB` to close menus.
- **Top bar:** keep important UI out of `TopbarInset`. `ScreenGui.ScreenInsets` (for example `CoreUISafeInsets`) also keeps UI away from the top bar and phone notches.
- **Deprecated:** `GuiService:IsTenFootInterface()` (use `UserInputService.PreferredInput` or `ViewportDisplaySize`), `AddSelectionParent`, `AddSelectionTuple`, `RemoveSelectionGroup`.

## Related
- [[Console and Controller UI]]
- [[UserInputService]]
- [[Popups and Menus]]
- [[UI Scale and Anchor Points]]
- [[Buttons and Feedback]]
