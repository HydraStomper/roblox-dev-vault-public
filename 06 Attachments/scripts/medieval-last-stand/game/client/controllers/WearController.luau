--!strict
-- WearController (CLIENT, MLS Library pass 2026-11-19): what every fighter wears, drawn on this screen only.
--   Armor set   the Locker armor (player attribute Armor; bots: model attribute Armor): chest, belt, shoulders,
--               forearms, shins, sometimes a helmet (ReplicatedStorage.WearKit.Armor)
--   Extras      WearHead / WearBack / WearWaist (Cosmetics.Extras): a helmet replaces the armor's own helmet
--   Backpack    the one found in the match (model attribute Pack = 1 or 2): on the back, it adds bag slots
--   Quiver      on the back while a bow or longbow is in hand
-- Looks only (GDD: armor sets are cosmetic). Each piece is welded to its body part and resized to that player's
-- body (the kit was fitted on a standard R15 body, attribute RefSize). Hats and hair hide under a helmet.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))

local WearController = {}

local QUIVER_WEAPONS = { Bow = true, Longbow = true }
local SOURCE_ATTRS = { "Armor", "WearHead", "WearBack", "WearWaist" }

type Worn = { key: string, folder: Folder?, connections: { RBXScriptConnection }, hidden: { BasePart } }
local worn: { [Model]: Worn } = {}
local kit: Instance? = nil

local function attr(model: Model, name: string): any
	local player = Players:GetPlayerFromCharacter(model)
	local v = if player then player:GetAttribute(name) else nil
	if v == nil then v = model:GetAttribute(name) end
	return v
end

-- the pieces this fighter should wear now, and a key that changes when they do
local function wanted(model: Model): ({ Instance }, string, boolean)
	local list: { Instance } = {}
	local keyParts: { string } = {}
	local k = kit
	if not k then return list, "", false end
	local head = Cosmetics.ExtraByName(tostring(attr(model, "WearHead") or ""))
	local helmet = false
	local armorName = attr(model, "Armor")
	local armor = if type(armorName) == "string" then Cosmetics.ArmorByName(armorName) else nil
	local set = if armor and armor.model then k:FindFirstChild("Armor") and (k :: any).Armor:FindFirstChild(armor.model) else nil
	if set then
		for _, p in set:GetChildren() do
			if p.Name == "Helmet" then
				if head then continue end
				helmet = true
			end
			table.insert(list, p)
		end
		table.insert(keyParts, set.Name)
	end
	for _, slot in Cosmetics.ExtraSlots do
		local e = Cosmetics.ExtraByName(tostring(attr(model, "Wear" .. slot) or ""))
		local m = if e then (k :: any).Extras:FindFirstChild(e.model) else nil
		if m then
			for _, p in m:GetChildren() do table.insert(list, p) end
			table.insert(keyParts, m.Name)
			if slot == "Head" then helmet = true end
		end
	end
	local pack = model:GetAttribute("Pack")
	if type(pack) == "number" and pack > 0 then
		local m = (k :: any).Gear:FindFirstChild("BackpackT" .. pack)
		if m then
			for _, p in m:GetChildren() do table.insert(list, p) end
			table.insert(keyParts, m.Name)
		end
	end
	if QUIVER_WEAPONS[tostring(model:GetAttribute("Weapon"))] then
		local m = (k :: any).Gear:FindFirstChild("Quiver")
		if m then
			for _, p in m:GetChildren() do table.insert(list, p) end
			table.insert(keyParts, "Quiver")
		end
	end
	return list, table.concat(keyParts, "|"), helmet
end

local function hideHair(model: Model, w: Worn, hide: boolean)
	for _, p in w.hidden do p.LocalTransparencyModifier = 0 end
	table.clear(w.hidden)
	if not hide then return end
	for _, acc in model:GetChildren() do
		if acc:IsA("Accessory") then
			local handle = acc:FindFirstChild("Handle")
			local att = if handle then handle:FindFirstChildWhichIsA("Attachment") else nil
			if handle and handle:IsA("BasePart") and att and (att.Name == "HatAttachment" or att.Name == "HairAttachment") then
				handle.LocalTransparencyModifier = 1
				table.insert(w.hidden, handle)
			end
		end
	end
end

local function dress(model: Model)
	local w = worn[model]
	if not w then return end
	local list, key, helmet = wanted(model)
	if key == w.key and w.folder and w.folder.Parent then return end
	w.key = key
	if w.folder then w.folder:Destroy() end
	w.folder = nil
	hideHair(model, w, helmet)
	if #list == 0 then return end
	local folder = Instance.new("Folder")
	folder.Name = "Wear"
	for _, piece in list do
		if not piece:IsA("BasePart") then continue end
		local boneName = piece:GetAttribute("Bone")
		local bone = if type(boneName) == "string" then model:FindFirstChild(boneName) else nil
		local offset = piece:GetAttribute("Offset")
		local ref = piece:GetAttribute("RefSize")
		if not (bone and bone:IsA("BasePart") and typeof(offset) == "CFrame" and typeof(ref) == "Vector3") then continue end
		-- this body's size against the reference body: move the piece with it and resize it
		local ratio = bone.Size / ref
		local k = (ratio.X + ratio.Y + ratio.Z) / 3
		local c = piece:Clone()
		c.Size = piece.Size * k
		c.Anchored = false
		c.CanCollide = false
		c.CanQuery = false
		c.CanTouch = false
		c.Massless = true
		c.CFrame = bone.CFrame * CFrame.new(offset.Position * ratio) * offset.Rotation
		local weld = Instance.new("Weld")
		weld.Part0 = bone
		weld.Part1 = c
		weld.C0 = CFrame.new(offset.Position * ratio) * offset.Rotation
		weld.Parent = c
		c.Parent = folder
	end
	folder.Parent = model
	w.folder = folder
end

local function setup(model: Model)
	if worn[model] then return end
	local w: Worn = { key = "", folder = nil, connections = {}, hidden = {} }
	worn[model] = w
	-- wait for the body (and for a player's character to be theirs)
	model:WaitForChild("UpperTorso", 15)
	model:WaitForChild("Head", 15)
	if worn[model] ~= w then return end
	local function redo() task.defer(dress, model) end
	for _, a in { "Pack", "Weapon", "Armor", "WearHead", "WearBack", "WearWaist" } do
		table.insert(w.connections, model:GetAttributeChangedSignal(a):Connect(redo))
	end
	local player = Players:GetPlayerFromCharacter(model)
	if player then
		for _, a in SOURCE_ATTRS do
			table.insert(w.connections, player:GetAttributeChangedSignal(a):Connect(redo))
		end
	end
	-- accessories that load after the character still hide under a helmet
	table.insert(w.connections, model.ChildAdded:Connect(function(c)
		if c:IsA("Accessory") then
			w.key = ""
			redo()
		end
	end))
	dress(model)
end

local function teardown(model: Model)
	local w = worn[model]
	if not w then return end
	worn[model] = nil
	for _, c in w.connections do c:Disconnect() end
	if w.folder then w.folder:Destroy() end
end

-- Dress any model (the Locker preview): armor / extras by name, nil = none.
function WearController.DressPreview(model: Model, armor: string?, extras: { [string]: string }?)
	model:SetAttribute("Armor", armor)
	for _, slot in Cosmetics.ExtraSlots do
		model:SetAttribute("Wear" .. slot, if extras then extras[slot] else nil)
	end
	if not worn[model] then
		task.spawn(setup, model)
	else
		dress(model)
	end
end

function WearController.Start()
	kit = ReplicatedStorage:WaitForChild("WearKit", 20)
	CollectionService:GetInstanceAddedSignal("Fighter"):Connect(function(model)
		if model:IsA("Model") then task.spawn(setup, model) end
	end)
	CollectionService:GetInstanceRemovedSignal("Fighter"):Connect(function(model)
		if model:IsA("Model") then teardown(model) end
	end)
	for _, model in CollectionService:GetTagged("Fighter") do
		if model:IsA("Model") then task.spawn(setup, model) end
	end
end

return WearController
