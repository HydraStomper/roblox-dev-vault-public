--!strict
-- Billboards: the floating labels over everything you can use. The server places the points (Lib/Interact); this draws them in the game's button style.
-- Owner, Update 3: each label is measured in studs, so it shrinks like anything else as you walk away, and it fades out and goes past its point's Far distance.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Parent.Kit)

local Billboards = {}

local player = Players.LocalPlayer
local NEAR_SHARE = 0.72 -- fully clear inside this share of the point's Far distance
local HEIGHT = 0.05 -- share of the Far distance, in studs: what is read from far away is bigger
local MIN_HEIGHT = 3.6
local WORD_WIDTH = 0.5

type Tag = { point: BasePart, gui: BillboardGui, face: any, alpha: number, parts: { { any } }, text: string }
local tags: { [BasePart]: Tag } = {}
local template: any

local function sizeOf(t: Tag): UDim2
	local far = (t.point:GetAttribute("Far") or 120) :: number
	local h = math.max(far * HEIGHT, MIN_HEIGHT)
	local icon = t.point:GetAttribute("Icon") ~= ""
	local n = #t.text
	-- the words set the width, and an icon adds its own square. Kit.Restyle gives an icon a quarter of the width, so the words keep the rest.
	local w = h * math.max(1.8, n * WORD_WIDTH + 0.6)
	if icon then w = math.max(w * 1.5, h * 2.6) end
	return UDim2.fromScale(w, h)
end
local function refresh(t: Tag)
	local text = (t.point:GetAttribute("Label") or "") :: string
	local icon = (t.point:GetAttribute("Icon") or "") :: string
	t.text = text
	Kit.Restyle(t.face, (t.point:GetAttribute("Pal") or "green") :: string, text, if icon ~= "" then icon else nil)
	t.gui.Size = sizeOf(t)
	t.gui.MaxDistance = (t.point:GetAttribute("Far") or 120) :: number
end

-- what fades: every background, image, word and outline, each from its own starting look
local function collect(root: Instance): { { any } }
	local out = {}
	local function add(o: Instance, prop: string)
		table.insert(out, { o, prop, (o :: any)[prop] })
	end
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") then
			add(d, "TextTransparency")
		elseif d:IsA("ImageLabel") then
			add(d, "ImageTransparency")
		elseif d:IsA("Frame") then
			add(d, "BackgroundTransparency")
		elseif d:IsA("UIStroke") then
			add(d, "Transparency")
		end
	end
	return out
end

local function setAlpha(t: Tag, a: number)
	if a == t.alpha then return end
	t.alpha = a
	t.gui.Enabled = a > 0.01
	for _, e in t.parts do (e[1] :: any)[e[2]] = 1 - (1 - e[3]) * a end
end

local function add(point: BasePart)
	if tags[point] then return end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label_" .. point.Name
	gui.Adornee = point
	gui.LightInfluence = 0
	gui.ClipsDescendants = false
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local face = template:Clone()
	face.Name = "Face"
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.fromScale(1, 1)
	face.Visible = true
	face.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	local t: Tag = { point = point, gui = gui, face = face, alpha = -1, parts = {}, text = "" }
	refresh(t)
	t.parts = collect(gui)
	setAlpha(t, 0)
	tags[point] = t
	point:GetAttributeChangedSignal("Label"):Connect(function()
		if tags[point] then
			setAlpha(t, 1)
			refresh(t)
		end
	end)
end

local function drop(point: BasePart)
	local t = tags[point]
	if t then
		t.gui:Destroy()
		tags[point] = nil
	end
end

local function step(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local at = cam.CFrame.Position
	-- labels stay out of cutscene shots and off the knockout window
	local hide = player:GetAttribute("InCutscene") == true or player:GetAttribute("KnockedOut") == true
	for point, t in tags do
		local far = (point:GetAttribute("Far") or 120) :: number
		local d = (point.Position - at).Magnitude
		local want = if hide then 0 else math.clamp((far - d) / (far * (1 - NEAR_SHARE)), 0, 1)
		local a = t.alpha + (want - t.alpha) * math.min(dt * 8, 1)
		if math.abs(a - want) < 0.02 then a = want end
		setAlpha(t, a)
	end
end

function Billboards.Start()
	template = Kit.Canvas("BillboardTag"):WaitForChild("Tag")
	Kit.Gui("BillboardTag").Enabled = false
	for _, p in CollectionService:GetTagged("Interact") do add(p :: BasePart) end
	CollectionService:GetInstanceAddedSignal("Interact"):Connect(function(p) add(p :: BasePart) end)
	CollectionService:GetInstanceRemovedSignal("Interact"):Connect(function(p) drop(p :: BasePart) end)
	RunService.RenderStepped:Connect(step)
end

return Billboards
