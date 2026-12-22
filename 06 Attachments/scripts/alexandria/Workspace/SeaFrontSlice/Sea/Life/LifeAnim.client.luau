--!strict
-- LifeAnim (Script, RunContext = Client, in Workspace.SeaFrontSlice.Sea): makes the map feel alive. Models tagged
-- MapLife with attribute Life = "Bob" (boats, buoys) bob and roll, "Jump" (dolphins) leap every few seconds,
-- "Circle" (seagulls) glide in circles, "Spray" (fountain) only switches its particles off past 300 studs.
-- Client only, so nothing replicates; anything over 700 studs from the camera is skipped. Streamed-out models
-- leave the tag list and come back through the tag signals.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local FAR = 700
type Entry = { model: Model, kind: string, home: CFrame, seed: number, emitters: { ParticleEmitter } }
local entries: { [Model]: Entry } = {}

local function add(m: Instance)
	if not m:IsA("Model") then return end
	local kind = m:GetAttribute("Life")
	if typeof(kind) ~= "string" or entries[m] then return end
	local emitters = {}
	for _, d in m:GetDescendants() do
		if d:IsA("ParticleEmitter") then table.insert(emitters, d) end
	end
	entries[m] = { model = m, kind = kind, home = m:GetPivot(), seed = (m:GetPivot().Position.X * 0.37) % 10, emitters = emitters }
end

for _, m in CollectionService:GetTagged("MapLife") do add(m) end
CollectionService:GetInstanceAddedSignal("MapLife"):Connect(add)
CollectionService:GetInstanceRemovedSignal("MapLife"):Connect(function(m) entries[m :: Model] = nil end)

RunService.RenderStepped:Connect(function()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local camPos = cam.CFrame.Position
	local t = os.clock()
	for m, e in entries do
		local dist = (e.home.Position - camPos).Magnitude
		if e.kind == "Spray" then
			local on = dist < 300
			for _, d in e.emitters do
				if d.Enabled ~= on then d.Enabled = on end
			end
			continue
		end
		if dist > FAR then continue end
		local s = t + e.seed
		if e.kind == "Bob" then
			m:PivotTo(e.home * CFrame.new(0, math.sin(s * 1.3) * 0.35, 0) * CFrame.Angles(math.sin(s * 0.9) * 0.035, 0, math.sin(s * 1.1) * 0.05))
		elseif e.kind == "Jump" then
			-- 1.6 s leap every 7 s, otherwise hidden under the surface
			local phase = (s % 7) / 1.6
			if phase <= 1 then
				local up = math.sin(phase * math.pi) * 9
				local fwd = (phase - 0.5) * 22
				local pitch = (0.5 - phase) * 1.8
				m:PivotTo(e.home * CFrame.new(fwd, up - 2, 0) * CFrame.Angles(0, 0, pitch))
			else
				m:PivotTo(e.home * CFrame.new(0, -12, 0))
			end
		elseif e.kind == "Circle" then
			local a = s * 0.45
			local pos = e.home.Position + Vector3.new(math.cos(a) * 26, math.sin(s * 0.8) * 2, math.sin(a) * 26)
			local ahead = Vector3.new(-math.sin(a), 0, math.cos(a))
			m:PivotTo(CFrame.lookAt(pos, pos + ahead) * CFrame.Angles(0, math.rad(90), math.rad(-14)))
		end
	end
end)
