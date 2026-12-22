--!strict
-- PathMover (SERVER): move an NPC Humanoid to a target using PathfindingService, re-pathing if blocked.
-- Falls back to a direct MoveTo when no path is found. Set NPC root network owner to server for smooth motion.
local PathfindingService = game:GetService("PathfindingService")

local PathMover = {}

export type Options = { agentRadius: number?, agentHeight: number?, agentCanJump: boolean?, timeout: number? }

-- Returns true when the humanoid reached the target (within 4 studs) before the timeout.
function PathMover.MoveTo(humanoid: Humanoid, target: Vector3, opts: Options?): boolean
	local o = opts or {}
	local root = humanoid.RootPart
	if not root then return false end
	local path = PathfindingService:CreatePath({
		AgentRadius = o.agentRadius or 2,
		AgentHeight = o.agentHeight or 5,
		AgentCanJump = o.agentCanJump ~= false,
	})
	local ok = pcall(function() path:ComputeAsync(root.Position, target) end)
	local deadline = os.clock() + (o.timeout or 15)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		humanoid:MoveTo(target) -- fallback: walk straight
		repeat task.wait(0.2) until (root.Position - target).Magnitude < 4 or os.clock() > deadline
		return (root.Position - target).Magnitude < 4
	end
	for _, wp in path:GetWaypoints() do
		if wp.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
		humanoid:MoveTo(wp.Position)
		local reached = false
		local c = humanoid.MoveToFinished:Once(function(r) reached = r end)
		local t0 = os.clock()
		while not reached and os.clock() - t0 < 2 and os.clock() < deadline do task.wait(0.1) end
		c:Disconnect()
		if not reached then return PathMover.MoveTo(humanoid, target, { timeout = math.max(0, deadline - os.clock()), agentRadius = o.agentRadius, agentHeight = o.agentHeight }) end
	end
	return (root.Position - target).Magnitude < 4
end

return PathMover
