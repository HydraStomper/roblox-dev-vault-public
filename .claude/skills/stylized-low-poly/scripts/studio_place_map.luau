--!strict
-- Studio side of slp_maps.py: places a whole map from its manifest. Run with execute_luau in Edit mode.
-- Needs: the map's <Name>_map.json served on 127.0.0.1:8765 (blender_serve_json.py in the vault) and one
-- finished Model per entry in data.models inside ServerStorage.MeshLibrary, its pivot at the base centre
-- (Blender to Roblox Export, section "Making it permanent").
-- NOTE: written to the vault's route, not yet run in Studio. Check the first map against a character.
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")

local URL = "http://127.0.0.1:8765/Village_map.json" -- change to your map's manifest
local CHUNK = 40 -- copies per frame, so Studio never freezes

type Copy = { model: string, pos: { number }, rotY: number, scale: number }
type Wall = { pos: { number }, size: { number } }
type Manifest = { name: string, spawn: { number }, walls: { Wall }, models: { string }, copies: { Copy } }

local data: Manifest = HttpService:JSONDecode(HttpService:GetAsync(URL))
local library = ServerStorage:FindFirstChild("MeshLibrary")
assert(library, "ServerStorage.MeshLibrary is missing: build the models first")

local map = Instance.new("Model")
map.Name = data.name

local missing: { [string]: boolean } = {}
local batch = Instance.new("Folder")
batch.Name = "Props"
local placed = 0

for index, copy in data.copies do
	local template = library:FindFirstChild(copy.model)
	if template and template:IsA("Model") then
		local clone = template:Clone()
		clone:ScaleTo(copy.scale)
		clone:PivotTo(CFrame.new(copy.pos[1], copy.pos[2], copy.pos[3]) * CFrame.Angles(0, math.rad(copy.rotY), 0))
		clone.Parent = batch
		placed += 1
	else
		missing[copy.model] = true
	end
	if index % CHUNK == 0 then
		task.wait()
	end
end
batch.Parent = map

-- invisible walls on every edge (closed maps only)
local walls = Instance.new("Folder")
walls.Name = "Walls"
for _, wall in data.walls do
	local part = Instance.new("Part")
	part.Name = "EdgeWall"
	part.Anchored = true
	part.Transparency = 1
	part.CanTouch = false
	part.CanQuery = false
	part.Size = Vector3.new(wall.size[1], wall.size[2], wall.size[3])
	part.Position = Vector3.new(wall.pos[1], wall.pos[2], wall.pos[3])
	part.Parent = walls
end
walls.Parent = map

local spawn = Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Size = Vector3.new(6, 1, 6)
spawn.Position = Vector3.new(data.spawn[1], data.spawn[2], data.spawn[3])
spawn.Parent = map

map.Parent = workspace

local names: { string } = {}
for name in missing do
	table.insert(names, name)
end
return ("placed %d of %d copies; missing models: %s"):format(placed, #data.copies, table.concat(names, ", "))
