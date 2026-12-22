---
type: note
tags: [scripting, combat, abilities]
status: active
---

# Tools and Abilities

Every active thing a player does (swing, shoot, dash, collect, use item) is an **ability**. The server owns cooldowns and results, the client plays the feel instantly.

## Flow
1. Client: input -> play swing animation, sound, effect **now** ([[Game Feel]]) -> fire the remote with `abilityName` and aim data only.
2. Server: `RemoteGuard` (type check, rate limit) -> `AbilityService.Use(player, name, payload)`.
3. `validate` checks the rules (alive, has the item, payload sane). Cooldown starts only after validation passes.
4. `execute` does the real work: hit check, damage, reward, then tells clients to show confirmation effects (hit sparks, damage numbers).

## Registering an ability (server)
```lua
AbilityService.Register("Swing", {
	cooldown = 0.5,
	validate = function(player, payload)
		return RemoteGuard.IsVector3(payload.origin) and RemoteGuard.IsVector3(payload.direction)
			and HitCheck.ValidateOrigin(player, payload.origin, 8)
	end,
	execute = function(player, payload)
		local hit = HitCheck.Cast(payload.origin, payload.direction, 10, { player.Character :: Instance })
		local hum = hit and HitCheck.GetHumanoid(hit.Instance)
		if hum then hum:TakeDamage(Config.SwingDamage) end
	end,
})
```
(Register/Use/validation and ValidateOrigin were tested with fakes; the Cast-on-real-geometry path was not.)

## Hit detection
- **Melee:** server raycast (or `workspace:GetPartBoundsInBox` in front of the player) from a validated origin. Never use `Touched` for damage: it is unreliable and exploitable.
- **Hitscan:** one server raycast. The client draws the beam instantly.
- **Projectiles:** server simulates one raycast per step (`origin -> origin + velocity*dt`, apply gravity) on Heartbeat. Clients render a purely visual copy that starts immediately. Fast bullets are a ray, not a moving part.
- **Area hits:** `workspace:GetPartBoundsInRadius`, dedupe by model so one target is hit once.
- **Tolerance:** allow a small lag margin (origin distance 6 to 10 studs) so real players are never rejected.

## Cooldown feel
Show the cooldown on the client from the same duration in `Config` (radial fill or button dim). The server's `Remaining()` is the authority if they disagree.

Related: [[Scripting]], [[Script Module Library]], [[Networking and Security]], [[Game Feel]]
