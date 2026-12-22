--!strict
-- ImportCars (edit-time tool): regroups a flat FBX import into one model per car, faces it -Z, rigs it and parks it in a row.
-- Parts are named "<ID>_<Part>__<look>", for example "C05_Paint__sand".
-- Command bar: require(game.ServerStorage.Tools.ImportCars:Clone())(workspace.cars_batch1, CARS, CFrame.new(100, 0, 0))
local ServerStorage = game:GetService("ServerStorage")
export type Car = { name: string, config: string, seat: Vector3 }

return function(source: Instance, cars: { [string]: Car }, origin: CFrame): { string }
	local rigger = require(ServerStorage.Tools.VehicleRigger:Clone())
	local byId: { [string]: { MeshPart } } = {}
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			local id = d.Name:match("^(%a%d+)_")
			if id then
				byId[id] = byId[id] or {}
				table.insert(byId[id], d)
			end
		end
	end
	local ids = {}
	for id in byId do table.insert(ids, id) end
	table.sort(ids)
	local done = {}
	for i, id in ids do
		local car = cars[id]
		if not car then continue end
		local model = Instance.new("Model")
		model.Name = car.name
		for _, p in byId[id] do
			p.Name = p.Name:sub(#id + 2)
			p.Parent = model
		end
		model.Parent = workspace
		model:PivotTo(CFrame.new(model:GetPivot().Position) * CFrame.Angles(0, math.pi, 0)) -- imports face +Z
		rigger(model, { config = car.config, seat = car.seat })
		local hull = model.PrimaryPart :: BasePart
		model:PivotTo(origin * CFrame.new((i - 1) * 14, hull.Position.Y, 0))
		table.insert(done, car.name)
		task.wait()
	end
	return done
end
