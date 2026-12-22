--!strict
-- Interact (SERVER): the invisible points the floating labels hang on. Every interactable gets one, in a model that is always streamed in, so a
-- label is there on a phone before the thing under it has loaded. Attributes the clients read: Label, Pal, Icon, Far. UI/Billboards draws them.
local CollectionService = game:GetService("CollectionService")

local Interact = {}

local holder: Model? = nil

local function model(): Model
	if holder then return holder end
	local m = Instance.new("Model")
	m.Name = "InteractPoints"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	m.Parent = workspace
	holder = m
	return m
end

function Interact.Add(name: string, at: Vector3, label: string, pal: string, icon: string?, far: number?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.one
	p.Position = at
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Transparency = 1
	p:SetAttribute("Label", label)
	p:SetAttribute("Pal", pal)
	p:SetAttribute("Icon", icon or "")
	p:SetAttribute("Far", far or 120)
	CollectionService:AddTag(p, "Interact")
	p.Parent = model()
	return p
end

return Interact
