--!strict
-- HitCheck (SERVER): server-side hit detection helpers. Client sends origin/direction, server verifies.
local HitCheck = {}

-- Client-claimed origin must be near the player's real position (blocks teleporting shots).
function HitCheck.ValidateOrigin(player: Player, origin: Vector3, maxDistance: number): boolean
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return false end
	return (root.Position - origin).Magnitude <= maxDistance
end

-- Raycast from the server. Returns RaycastResult or nil. Direction is normalized and scaled to range.
function HitCheck.Cast(origin: Vector3, direction: Vector3, range: number, ignore: { Instance }?): RaycastResult?
	if direction.Magnitude < 1e-3 then return nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore or {}
	return workspace:Raycast(origin, direction.Unit * range, params)
end

-- Walk up from a hit part to a Model that has a Humanoid.
function HitCheck.GetHumanoid(part: Instance?): Humanoid?
	local model = part and part:FindFirstAncestorOfClass("Model")
	return model and model:FindFirstChildOfClass("Humanoid") or nil
end

return HitCheck
