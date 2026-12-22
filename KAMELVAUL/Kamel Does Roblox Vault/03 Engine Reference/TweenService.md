---
tags: [roblox, engine-reference, tween]
---

# TweenService

Reference card for smoothly animating properties over time (UI pop-ins, doors, glowing parts). Works on **both** sides, but visual tweens belong on the **client**.

## What it's for
- Moving a value from where it is now to a goal value with an easing curve.
- Common uses: UI that slides or bounces in, buttons that grow on hover, doors and platforms, color fades, camera moves.

## Key API

| Name | What it does |
|---|---|
| `TweenInfo.new(time, easingStyle?, easingDirection?, repeatCount?, reverses?, delayTime?)` | Settings: seconds, curve shape, repeats (`-1` = forever), play back in reverse, start delay. |
| `TweenService:Create(instance, tweenInfo, goals)` | Makes a `Tween`. `goals` is a table like `{ Size = UDim2.fromScale(1, 1) }`. Doesn't start it. |
| `tween:Play()` | Starts (or resumes) the tween. |
| `tween:Pause()` | Pauses where it is. |
| `tween:Cancel()` | Stops and resets the tween's progress (the property stays where it got to). |
| `tween.Completed` | Event, fires with an `Enum.PlaybackState` when it ends or is cancelled. |
| `tween.PlaybackState` | Current state (Playing, Completed, Cancelled...). |
| `TweenService:GetValue(alpha, easingStyle, easingDirection)` | Returns the eased number for `alpha` (0 to 1). Handy for custom animations. |

Common easing styles: `Linear`, `Quad`, `Sine`, `Back` (overshoots, nice for pop-ups), `Bounce`, `Elastic`, `Exponential`.

## Example: popup that bounces in (client)
`LocalScript` inside a `Frame` in a `ScreenGui`.

```lua
local TweenService = game:GetService("TweenService")

local frame = script.Parent :: Frame
local OPEN_SIZE = UDim2.fromScale(0.4, 0.5)

local popInfo = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local closeInfo = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local function openPopup()
	frame.Size = UDim2.fromScale(0, 0)
	frame.Visible = true
	TweenService:Create(frame, popInfo, { Size = OPEN_SIZE }):Play()
end

local function closePopup()
	local tween = TweenService:Create(frame, closeInfo, { Size = UDim2.fromScale(0, 0) })
	tween:Play()
	tween.Completed:Wait()
	frame.Visible = false
end
```

Tweening a whole Model (models have no tweenable CFrame property):

```lua
local model = workspace:WaitForChild("Elevator") :: Model
local cframeValue = Instance.new("CFrameValue")
cframeValue.Value = model:GetPivot()
cframeValue.Changed:Connect(function(newCFrame)
	model:PivotTo(newCFrame)
end)

local goal = { Value = model:GetPivot() + Vector3.new(0, 20, 0) }
TweenService:Create(cframeValue, TweenInfo.new(3), goal):Play()
```

## Gotchas
- **Server tweens look choppy.** A tween on the server sends property updates over the network, so players see it stutter, and it costs bandwidth. For pure visuals, tween on the client. If everyone must see it, have the server fire a remote and each client runs the tween.
- **Gameplay collision:** if a moving part must block or carry players the same for everyone, the server must own its real position. A common pattern: the server sets the final state, clients tween the visuals.
- **Tweened anchored platforms don't carry players** well. Players slide off because a tween just sets position each frame. Use physics constraints (like `AlignPosition` / `PrismaticConstraint`) on an unanchored platform if riders matter.
- **Two tweens on the same property:** the newer one cancels the older one.
- **Full spins with CFrame don't work.** A goal CFrame that is a full 360 turn equals the start, so nothing moves. Tween `Orientation`, use a repeating smaller turn, or spin with [[RunService]] instead.
- **Only some types tween:** numbers, booleans, `Vector2`, `Vector3`, `CFrame`, `Color3`, `UDim`, `UDim2`, `Rect`, and similar value types. Strings, Instances, and attributes can't be tweened directly (tween a NumberValue and copy it over).
- **Tweens don't yield.** `Play()` returns right away. Use `tween.Completed:Wait()` if you need to wait.
- **Create once, play many.** For things that repeat (hover effects), make the tween once and call `Play()` again, instead of creating a new one every time.
- **Don't tween `Position` of a character's parts.** Move characters with `Humanoid:MoveTo` or `PivotTo`.

## Related
- [[Animating UI]]
- [[Game Feel and Juice]]
- [[RunService]]
- [[Client vs Server]]
- [[Buttons and Feedback]]
