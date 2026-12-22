---
type: note
tags: [design, game-feel, polish, core-rule]
status: active
---

# Game Feel

**Standing owner rule: every game must be fun AND smooth and satisfying. Builds feel interactable, the screen reacts, every action gives feedback. Smoothness and satisfaction are what keep players in the game longer.** Apply this to every system the AI builds, not as a final polish pass.

## The six pillars
1. **Instant response.** Feedback within one frame of input, before the server replies. The client predicts; the server confirms ([[Script Architecture]]).
2. **Every action has juice.** Each meaningful action gets at least a visual, a sound and a motion response.
3. **The world is interactable.** Builds, props and pickups react to the player: highlight on hover or proximity, squash or bounce when used, open and close smoothly, particles when touched.
4. **Rewards are celebrated.** Gaining anything shows it: number pop-up, fly-to-HUD, counter count-up, sound pitch rising with combos ([[UI Animation Standards]]).
5. **Nothing snaps.** Open, close, move, appear and change are tweened. Instant jumps feel cheap.
6. **No dead time.** Always a visible next goal, a progress bar closer to full, or something to do. Waits (loading, cooldown, respawn) get feedback and are kept short.

## Per-feature checklist (run on every mechanic)
- Input feedback: press animation, sound, effect on the same frame.
- Result feedback: hit flash, damage number, reward pop, sound, short camera reaction.
- State change feedback: tween between states, never a hard cut.
- Anticipation and follow-through: small wind-up, overshoot (`Back` easing), settle.
- Audio: a distinct sound per action, slight random pitch (0.95 to 1.05) so repeats do not fatigue ([[Audio]]).
- Mobile: touch targets large, optional haptics (`HapticService`) on key hits.
- Progress visible: bar, counter or unlock tease updated with an animation.

## Technique menu (start values; tune by feel)
| Effect | Start values |
|---|---|
| Hover/proximity highlight on a build | `Highlight` instance, fade FillTransparency 1 -> 0.7 in 0.15s, OutlineColor white |
| Use squash and bounce | Scale 1 -> 0.9 in 0.06s, then 1.1 in 0.18s `Back Out`, settle to 1 |
| Open/close (doors, chests, lids) | Tween CFrame 0.35s `Quad Out`, tiny overshoot on open |
| Pickup collect | Pop scale, particle burst, fly to player/HUD over 0.4s `Quad In`, sound with pitch up per combo step |
| Hit | White flash 0.08s, hit-stop (animation speed 0 for 0.05 s), knockback, damage number rising 2 studs and fading |
| Screen shake | Camera offset noise, amplitude 0.2 to 0.6 studs for 0.15 to 0.3 s, decaying; heavier events bigger. Add a setting to reduce it |
| Camera kick | FOV +4 to +8 for 0.1s on dash or big hit, return over 0.3s |
| Reward numbers | Count up over 0.25s ([[UI Animation Standards]]) |
| Level up / unlock | Big pop 1.25 scale with rotation wiggle, confetti particles, rising sound, short slow-mo optional |
| Idle life | Pickups bob and rotate, buttons subtly pulse when ready to claim, NPCs idle animation |
| Transitions | Fade or wipe 0.25 to 0.4 s, never a blank cut |
| Sprint/speed | FOV widen, speed lines, footstep rate matches speed |

## Code patterns (not yet run in a place; test with the first real game)
```lua
-- Client: squash on interact
local TweenService = game:GetService("TweenService")
local function squash(part: BasePart, original: Vector3)
	TweenService:Create(part, TweenInfo.new(0.06, Enum.EasingStyle.Quad), { Size = original * 0.9 }):Play()
	task.delay(0.06, function()
		TweenService:Create(part, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = original }):Play()
	end)
end

-- Client: decaying camera shake, call every RenderStepped while time remains
local function shakeOffset(t: number, duration: number, amplitude: number): Vector3
	local fade = 1 - math.clamp(t / duration, 0, 1)
	local n = os.clock() * 40
	return Vector3.new(math.noise(n, 0), math.noise(0, n), 0) * amplitude * fade
end
```
Models that must stay physically correct should be moved with `PivotTo` tweens instead of resizing; use the squash pattern on visual-only parts.

## Rules for the AI
- When building any system, list its feedback moments and implement them in the same pass, not later.
- Reuse [[UI Animation Standards]] values for UI and this table for the world so everything feels like one game.
- Give the owner a settings toggle for screen shake and camera effects.
- Do not hurt performance for juice: pool particles, cap simultaneous effects, keep effects client-side ([[Performance]]).
- Playtest for feel: tap everything. If something does nothing visible, it is unfinished.

Related: [[Game Design]], [[Core Loop and Progression]], [[Scripting]], [[Tools and Abilities]], [[VFX and Lighting]], [[Audio]], [[UI Animation Standards]]
