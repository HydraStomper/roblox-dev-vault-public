--!strict
-- MLSUIImport (edit-time tool): rebuilds the Medieval Last Stand screens from the packed specs stored in
-- ServerStorage.DevTools.FigmaSpecs.MedievalLastStand (Dict, Assets, Sums, one StringValue per screen).
-- Source of the specs: vault 06 Attachments/medieval-last-stand/ui/ (studio_spec.js -> studio/pack.js).
-- Use a fresh clone (Studio caches required modules):
--   require(game.ServerStorage.DevTools.MLSUIImport:Clone()).BuildAll()   or .Build("Settings")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")

local Import = {}
local FOLDER_NAME = "Medieval Last Stand UI"

local function store(): Folder
	return game.ServerStorage.DevTools.FigmaSpecs.MedievalLastStand :: Folder
end

local function checksum(s: string): number
	local h = 0
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % 2147483647
	end
	return h
end

-- expand the dictionary tokens (a later entry may sit inside an earlier one, so loop until none is left)
function Import.Expand(name: string): string
	local f = store()
	local dict = {}
	for line in string.gmatch((f :: any).Dict.Value, "[^\n]+") do
		local tok, val = string.match(line, "^(..)\t(.*)$")
		if tok then
			table.insert(dict, { tok, val })
		end
	end
	local s = (f:FindFirstChild(name) :: StringValue).Value
	for _ = 1, 40 do
		if not string.find(s, "[~`]") then
			break
		end
		for _, d in dict do
			local tok, val = d[1], d[2]
			local out, i = {}, 1
			while true do
				local a, b = string.find(s, tok, i, true)
				if not a then
					table.insert(out, string.sub(s, i))
					break
				end
				table.insert(out, string.sub(s, i, a - 1))
				table.insert(out, val)
				i = b + 1
			end
			s = table.concat(out)
		end
	end
	local sums = HttpService:JSONDecode((f :: any).Sums.Value)
	local want = sums[name]
	if #s ~= want[1] or checksum(s) ~= want[2] then
		error(string.format("%s: checksum mismatch (len %d vs %d, sum %d vs %d)", name, #s, want[1], checksum(s), want[2]))
	end
	return s
end

local function assetMaps(): ({ [string]: string }, { [string]: { any } })
	local ids, sizes = {}, {}
	for key, id, w, h in string.gmatch((store() :: any).Assets.Value, "(h%d+)=(%d+),(%d+),(%d+)") do
		ids[key] = "rbxassetid://" .. id
		sizes[key] = { tonumber(w), tonumber(h) }
	end
	return ids, sizes
end

function Import.Build(name: string): ScreenGui
	local json = Import.Expand(name)
	local ids, sizes = assetMaps()
	local parent = StarterGui:FindFirstChild(FOLDER_NAME) or Instance.new("Folder")
	parent.Name = FOLDER_NAME
	parent.Parent = StarterGui
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local Builder = require(game.ServerStorage.DevTools.FigmaUIBuilder:Clone()) :: any
	local sg = Builder.Build(json, ids, sizes, parent, false)
	sg:SetAttribute("UiBuild", "MedievalLastStand")
	return sg
end

function Import.BuildAll(): { string }
	local built = {}
	for _, v in store():GetChildren() do
		if v:IsA("StringValue") and v.Name ~= "Dict" and v.Name ~= "Assets" and v.Name ~= "Sums" then
			local sg = Import.Build(v.Name)
			table.insert(built, v.Name .. " " .. #sg:GetDescendants())
			task.wait()
		end
	end
	return built
end

return Import
