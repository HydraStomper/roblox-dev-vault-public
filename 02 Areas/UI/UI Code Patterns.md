---
type: note
tags: [ui, code]
status: draft
---

# UI Code Patterns

## Tween a button on hover
```lua
local TweenService = game:GetService("TweenService")
local info = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function hover(button: GuiButton, scale: UIScale)
	button.MouseEnter:Connect(function()
		TweenService:Create(scale, info, {Scale = 1.08}):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, info, {Scale = 1}):Play()
	end)
end
```

## Rules
- Keep UI logic in LocalScripts or client modules, driven by server-replicated data.
- Never let UI be the authority on anything (see [[Networking and Security]]).
- One controller module per screen; a small manager opens/closes screens.

Related: [[02 Areas/UI/UI]], [[Scripting]]
