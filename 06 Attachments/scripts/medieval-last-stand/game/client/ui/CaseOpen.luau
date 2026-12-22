--!strict
-- CaseOpen (StarterPlayerScripts.UI, 2026-11-20): opening a crate, after the owner's reference video.
--   1. THE REEL: a long strip of cards (rarity colour + the real 3D item) slides fast past a gold line and slows
--      down; every card that passes the line ticks; it stops on what you won (the server already picked it).
--   (2026-11-21) Both steps now fill in the imported screens CrateOpen and CrateResult (Figma design, game style).
--   2. THE SHOWCASE: the screen cuts to a small torch-lit stone hall; what you won turns slowly on a stand in the
--      middle (an armor set is worn by you, a copy of your own character), with its rarity and name on top and big
--      CLAIM / OPEN AGAIN buttons (easy to tap on a phone). Sounds: ticks, a whoosh, a reward sting by rarity.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Swords = require(Shared:WaitForChild("Swords"))
local UIAnim = require(script.Parent.UIAnim)
local SwordMenus = require(script.Parent.SwordMenus)
local Screens = require(script.Parent.Screens)

local CaseOpen = {}

local player = Players.LocalPlayer
local CREAM = Color3.fromRGB(246, 220, 156)
local DARK = Color3.fromRGB(28, 22, 18)
local GOLD = Color3.fromRGB(255, 205, 70)
local CARDS = 36
local WIN_INDEX = 30
local SPIN_TIME = 5.4

-- skipReel: straight to the showcase (a daily reward skin, nothing to spin for)
export type Result = { name: string, rarity: string, kind: string, line: string, crate: number?, skipReel: boolean? }
export type Buttons = { claim: () -> (), again: (() -> ())?, againPrice: number?, againGems: boolean? }

local busy = false
local sound: ((name: string, pitch: number?) -> ())? = nil

-- Sounds come from the SoundController (set by Menus so this module does not reach into Controllers).
function CaseOpen.SetSound(play: (name: string, pitch: number?) -> ())
	sound = play
end
local function play(name: string, pitch: number?)
	if sound then sound(name, pitch) end
end

function CaseOpen.Busy(): boolean
	return busy
end

------------------------------------------------------------------------------------------------
-- What could come out of a crate (for the cards that are not the prize)
------------------------------------------------------------------------------------------------
type Item = { kind: string, name: string, rarity: string }
local pools: { [string]: { Item } }? = nil
local function poolFor(rarity: string): { Item }
	if not pools then
		local p: { [string]: { Item } } = {}
		local function add(i: Item)
			p[i.rarity] = p[i.rarity] or {}
			table.insert(p[i.rarity], i)
		end
		for _, a in Cosmetics.Armor do
			if not a.earn then add({ kind = "ARMOR", name = a.name, rarity = a.rarity }) end
		end
		for _, s in Swords.Skins do
			if s.source == "Crate" then add({ kind = "SWORD", name = s.name, rarity = s.rarity }) end
		end
		for _, e in Cosmetics.Extras do
			if e.earn == "Crate" then add({ kind = "EXTRA", name = e.name, rarity = e.rarity }) end
		end
		pools = p
	end
	return (pools :: any)[rarity] or {}
end
local function randomItem(crate: number?): Item
	local c = Cosmetics.Crates[crate or 2] or Cosmetics.Crates[1]
	local total = 0
	for _, r in Cosmetics.Rarities do total += c.rates[r] or 0 end
	local pick = math.random() * total
	local rarity = "Common"
	for _, r in Cosmetics.Rarities do
		pick -= c.rates[r] or 0
		if pick <= 0 then
			rarity = r
			break
		end
	end
	local pool = poolFor(rarity)
	if #pool == 0 then pool = poolFor("Common") end
	return pool[math.random(#pool)]
end

local function rarityColor(r: string): Color3
	return Swords.RarityColor[r] or Color3.new(1, 1, 1)
end

-- the 3D picture of an item inside `holder`
local function picture(holder: ImageLabel, item: Item)
	if item.kind == "SWORD" then
		SwordMenus.Viewport(holder, item.name)
	elseif item.kind == "ARMOR" then
		local a = Cosmetics.ArmorByName(item.name)
		if a and a.model then SwordMenus.WearView(holder, "Armor", a.model) end
	elseif item.kind == "EXTRA" then
		local e = Cosmetics.ExtraByName(item.name)
		if e then SwordMenus.WearView(holder, "Extras", e.model) end
	else
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.Text = "$"
		l.TextColor3 = GOLD
		l.Parent = holder
	end
end

------------------------------------------------------------------------------------------------
-- UI pieces (2026-11-21): the screens CrateOpen (the reel) and CrateResult (words and buttons over the showcase
-- room) are imported from the Figma design like every other screen; this only fills them in.
------------------------------------------------------------------------------------------------
local function find(root: Instance, name: string): any
	return root:FindFirstChild(name, true)
end
local function hex(n: number): Color3
	return Color3.fromRGB(n // 65536, (n // 256) % 256, n % 256)
end
-- the design's rarity colours (dark edge, bright middle)
local PAIRS: { [string]: { number } } = {
	Common = { 0x8f969f, 0xc9ced6 }, Uncommon = { 0x2f8f4a, 0x62cf7c }, Rare = { 0x1c5fb8, 0x5aa2f2 },
	Epic = { 0x6a2fb0, 0xa873ec }, Legendary = { 0xd98a02, 0xf9d43c }, Mythic = { 0xa0183c, 0xff5078 },
}
local function pair(rarity: string): (Color3, Color3)
	local p = PAIRS[rarity] or PAIRS.Common
	return hex(p[1]), hex(p[2])
end
local function band(a: Color3, b: Color3): ColorSequence
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.4, b), ColorSequenceKeypoint.new(0.6, b), ColorSequenceKeypoint.new(1, a) })
end
-- a rarity tag (gradient plate + text) in a rarity's colours
local function paintTag(tag: Instance, rarity: string)
	local a, b = pair(rarity)
	local g = tag:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = band(a, b)
	elseif tag:IsA("GuiObject") then
		tag.BackgroundColor3 = b
	end
	local t = tag:FindFirstChildWhichIsA("TextLabel", true)
	if t then
		t.Text = rarity:upper()
		t.TextColor3 = if rarity == "Legendary" then Color3.fromRGB(20, 12, 0) else Color3.new(1, 1, 1)
		-- the imported label is as wide as the design's sample word: give long words the whole tag
		t.AnchorPoint = Vector2.new(0.5, t.AnchorPoint.Y)
		t.Position = UDim2.new(0.5, 0, t.Position.Y.Scale, t.Position.Y.Offset)
		t.Size = UDim2.new(0.92, 0, t.Size.Y.Scale, t.Size.Y.Offset)
	end
end
CaseOpen.PaintTag = paintTag
CaseOpen.RarityPair = pair
-- the coin / gem picture from the lobby's money plates
local function moneyImage(gems: boolean): string
	local ok, canvas = pcall(function() return Screens.Get("LobbyHUD").canvas end)
	local icon = if ok then find(canvas, if gems then "GemsIcon" else "CoinsIcon") else nil
	return if icon and icon:IsA("ImageLabel") then icon.Image else ""
end

------------------------------------------------------------------------------------------------
-- The showcase room (built once, far above the map, only on this screen)
------------------------------------------------------------------------------------------------
local ROOM_AT = Vector3.new(0, 1800, 0)
local room: Model? = nil
local function part(parentM: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	if shape then p.Shape = shape end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parentM
	return p
end
local function buildRoom(rarity: Color3): Model
	if room then room:Destroy() end
	local m = Instance.new("Model")
	m.Name = "CaseShowcaseRoom"
	local o = CFrame.new(ROOM_AT)
	part(m, Vector3.new(40, 1, 30), o * CFrame.new(0, -0.5, 0), Color3.fromRGB(120, 84, 52), Enum.Material.WoodPlanks)
	part(m, Vector3.new(40, 22, 1), o * CFrame.new(0, 10.5, -10), Color3.fromRGB(165, 128, 96), Enum.Material.Cobblestone)
	part(m, Vector3.new(1, 22, 30), o * CFrame.new(-14, 10.5, 0), Color3.fromRGB(150, 116, 88), Enum.Material.Cobblestone)
	part(m, Vector3.new(1, 22, 30), o * CFrame.new(14, 10.5, 0), Color3.fromRGB(150, 116, 88), Enum.Material.Cobblestone)
	for _, x in { -6.5, 6.5 } do
		-- pillars and a banner in the rarity colour on each side
		part(m, Vector3.new(2.2, 16, 2.2), o * CFrame.new(x * 1.5, 8, -8.6), Color3.fromRGB(190, 160, 128), Enum.Material.Slate)
		part(m, Vector3.new(4, 9, 0.3), o * CFrame.new(x, 9.5, -9.3), rarity, Enum.Material.Fabric)
		part(m, Vector3.new(4.4, 0.5, 0.5), o * CFrame.new(x, 14.2, -9.2), Color3.fromRGB(90, 62, 36), Enum.Material.Wood)
	end
	-- two warm torches so the hall is lit warm whatever the map light is
	for _, x in { -9, 9 } do
		local torch = part(m, Vector3.new(0.6, 1.4, 0.6), o * CFrame.new(x, 7, -9.2), Color3.fromRGB(255, 170, 70), Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 190, 120)
		light.Range = 40
		light.Brightness = 4
		light.Parent = torch
	end
	-- the stand
	part(m, Vector3.new(1.4, 6, 6), o * CFrame.new(0, 0.7, -2) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 140, 128), Enum.Material.Slate, Enum.PartType.Cylinder)
	local glow = part(m, Vector3.new(0.2, 5.4, 5.4), o * CFrame.new(0, 1.45, -2) * CFrame.Angles(0, 0, math.rad(90)), rarity, Enum.Material.Neon, Enum.PartType.Cylinder)
	glow.Name = "Glow"
	-- soft sparkles rising from the stand in the rarity colour
	local a = Instance.new("Attachment")
	a.Parent = glow
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(rarity)
	e.LightEmission = 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(1.2, 2)
	e.Rate = 14
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(25, 25)
	e.EmissionDirection = Enum.NormalId.Right
	e.Parent = a
	m.Parent = workspace
	room = m
	return m
end

-- what turns on the stand
local function showItem(m: Model, result: Result): Model?
	local o = CFrame.new(ROOM_AT + Vector3.new(0, 1.6, -2))
	local item: Model? = nil
	if result.kind == "SWORD" then
		local src = ReplicatedStorage.WeaponKit.Swords:FindFirstChild(result.name)
		if src and src:IsA("Model") then
			local c = src:Clone()
			local _, size = c:GetBoundingBox()
			local k = math.clamp(4.6 / math.max(size.X, size.Y, size.Z), 0.3, 3)
			c:ScaleTo(c:GetScale() * k) -- relative: the kit models are not at scale 1
			item = c
		end
	elseif result.kind == "ARMOR" or result.kind == "EXTRA" then
		-- you, wearing it
		local ch = player.Character
		if ch then
			ch.Archivable = true
			local ok, copy = pcall(function() return ch:Clone() end)
			ch.Archivable = false
			if ok and copy then
				for _, d in copy:GetDescendants() do
					if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") then d:Destroy() end
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				local wear = copy:FindFirstChild("Wear")
				if wear then wear:Destroy() end
				-- not a fighter: no tags (the game would arm and dress it again) and no fighter attributes
				for _, d in { copy, table.unpack(copy:GetDescendants()) } do
					for _, tag in CollectionService:GetTags(d) do CollectionService:RemoveTag(d, tag) end
				end
				for name in copy:GetAttributes() do copy:SetAttribute(name, nil) end
				-- only you and the armor: no weapon or shield in the way
				for _, c in copy:GetChildren() do
					local bodyPart = c:IsA("BasePart") and (c.Name == "HumanoidRootPart" or (copy:FindFirstChildOfClass("Humanoid") :: Humanoid):GetBodyPartR15(c) ~= Enum.BodyPartR15.Unknown)
					if c:IsA("Model") or c:IsA("Tool") or c:IsA("Folder") or (c:IsA("BasePart") and not bodyPart) then c:Destroy() end
				end
				local hum = copy:FindFirstChildOfClass("Humanoid")
				if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
				local kit = ReplicatedStorage:FindFirstChild("WearKit")
				local set: Instance? = nil
				if kit and result.kind == "ARMOR" then
					local a = Cosmetics.ArmorByName(result.name)
					set = if a and a.model then kit.Armor:FindFirstChild(a.model) else nil
				elseif kit then
					local e = Cosmetics.ExtraByName(result.name)
					set = if e then kit.Extras:FindFirstChild(e.model) else nil
				end
				copy:PivotTo(CFrame.new(ROOM_AT + Vector3.new(0, 3.3, -2)) * CFrame.Angles(0, math.pi, 0)) -- facing the camera
				if set then
					for _, piece in set:GetChildren() do
						if piece:IsA("BasePart") then
							local bone = copy:FindFirstChild(piece:GetAttribute("Bone") :: string)
							local off = piece:GetAttribute("Offset")
							if bone and bone:IsA("BasePart") and typeof(off) == "CFrame" then
								local p = piece:Clone()
								p.Anchored = true
								p.CFrame = bone.CFrame * off
								p.Parent = copy
							end
						end
					end
				end
				item = copy
			end
		end
	else
		-- coins: a stack of gold
		local c = Instance.new("Model")
		for i = 1, 9 do
			part(c, Vector3.new(0.35, 1.6, 1.6), CFrame.new(math.random() * 0.2, 0.2 + i * 0.36, math.random() * 0.2) * CFrame.Angles(0, 0, math.rad(90)),
				GOLD, Enum.Material.Metal, Enum.PartType.Cylinder)
		end
		item = c
	end
	if item then
		for _, d in item:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
		local cf = item:GetBoundingBox()
		item:PivotTo(o * cf:ToObjectSpace(item:GetPivot()) * CFrame.new(0, 0, 0))
		local _, size = item:GetBoundingBox()
		item:PivotTo(item:GetPivot() + Vector3.new(0, size.Y / 2 - 0.2, 0))
		item.Parent = m
	end
	return item
end

------------------------------------------------------------------------------------------------
-- Play: the reel, then the showcase
------------------------------------------------------------------------------------------------
-- Neutral, warm light for the showcase hall; returns a function that puts the map's light back.
local Lighting = game:GetService("Lighting")
local function warmLight(): () -> ()
	local saved: { { any } } = {}
	local function set(obj: Instance, prop: string, value: any)
		table.insert(saved, { obj, prop, (obj :: any)[prop] })
		;(obj :: any)[prop] = value
	end
	-- WorldController leaves the light alone while this is set (it would tween the map's light back in)
	Lighting:SetAttribute("Showcase", true)
	set(Lighting, "Brightness", 2)
	set(Lighting, "ExposureCompensation", 0)
	set(Lighting, "EnvironmentDiffuseScale", 0)
	set(Lighting, "EnvironmentSpecularScale", 0)
	set(Lighting, "Ambient", Color3.fromRGB(120, 96, 78))
	set(Lighting, "OutdoorAmbient", Color3.fromRGB(120, 96, 78))
	for _, e in Lighting:GetChildren() do
		if e:IsA("Atmosphere") then set(e, "Density", 0) end
		if e:IsA("ColorCorrectionEffect") or e:IsA("DepthOfFieldEffect") or e:IsA("SunRaysEffect") then set(e, "Enabled", false) end
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "ShowcaseWarm"
	cc.TintColor = Color3.fromRGB(255, 238, 220)
	cc.Saturation = 0.15
	cc.Contrast = 0.1
	cc.Parent = Lighting
	return function()
		cc:Destroy()
		for i = #saved, 1, -1 do
			local e = saved[i]
			if e[1].Parent then (e[1] :: any)[e[2]] = e[3] end
		end
		Lighting:SetAttribute("Showcase", nil)
	end
end

local onClaim: (() -> ())? = nil
local onAgain: (() -> ())? = nil
local wired = false
local function wire(rc: Instance)
	if wired then return end
	wired = true
	UIAnim.Button(find(rc, "ClaimButton"), function()
		local f = onClaim
		onClaim, onAgain = nil, nil
		if f then f() end
	end)
	UIAnim.Button(find(rc, "AgainButton"), function()
		local f = onAgain
		onClaim, onAgain = nil, nil
		if f then f() end
	end)
end

function CaseOpen.Play(result: Result, buttons: Buttons)
	if busy then return end
	busy = true
	local openS, resS = Screens.Get("CrateOpen"), Screens.Get("CrateResult")
	local og, rg = openS.gui, resS.gui
	og.DisplayOrder, rg.DisplayOrder = 40, 41
	local oc, rc = openS.canvas, resS.canvas
	wire(rc)
	-- everything else steps aside while the crate opens (the HUD, the windows); checked every frame, because the
	-- HUD switches its layers back on when the match changes state
	local hidden: { ScreenGui } = {}
	local playerGui = player:WaitForChild("PlayerGui")
	local function hideOthers()
		for _, other in playerGui:GetChildren() do
			if other:IsA("ScreenGui") and other.Enabled and other ~= og and other ~= rg and other.Name ~= "RewardFx" then
				other.Enabled = false
				if not table.find(hidden, other) then table.insert(hidden, other) end
			end
		end
	end
	hideOthers()
	local keepHidden = RunService.Heartbeat:Connect(hideOthers)
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.ZIndex = 50
	local _, bright = pair(result.rarity)

	if not result.skipReel then
		-- 1. THE REEL
		local crate = Cosmetics.Crates[result.crate or 0]
		local title = find(oc, "OpenTitle") :: TextLabel
		local hint = find(oc, "OpenHint") :: TextLabel
		title.Text = if crate then crate.name:upper() else "CRATE"
		hint.Text = "Good luck!"
		hint.TextColor3 = CREAM
		local crateIcon = find(oc, "OpenCrateIcon") :: ImageLabel?
		local shopIcon = find(Screens.Get("ShopCrates").canvas, "Crate" .. tostring(result.crate or 2) .. "Icon") :: ImageLabel?
		if crateIcon and shopIcon then crateIcon.Image = shopIcon.Image end
		local strip = find(oc, "ReelBand") :: GuiObject
		strip.ClipsDescendants = true
		local templ = find(oc, "ReelCard4") :: GuiObject
		local second = find(oc, "ReelCard5") :: GuiObject
		local old = strip:FindFirstChild("Reel")
		if old then old:Destroy() end
		og.Enabled = true
		flash.Parent = og
		for i = 1, 9 do
			local card = find(oc, "ReelCard" .. i)
			if card then card.Visible = true end
		end
		task.wait() -- the layout is ready now
		local cardW, cardH = templ.AbsoluteSize.X, templ.AbsoluteSize.Y
		local step = second.AbsolutePosition.X - templ.AbsolutePosition.X
		local top = templ.AbsolutePosition.Y - strip.AbsolutePosition.Y
		for i = 1, 9 do
			local card = find(oc, "ReelCard" .. i)
			if card then card.Visible = false end
		end
		UIAnim.Pop(title, 0, 0.6)
		local fade = find(oc, "ReelFadeLeft") :: GuiObject?
		local line = find(oc, "ReelLine") :: GuiObject
		local reel = Instance.new("Frame")
		reel.Name = "Reel"
		reel.BackgroundTransparency = 1
		reel.Size = UDim2.fromScale(1, 1)
		reel.ZIndex = if fade then fade.ZIndex - 1 else templ.ZIndex
		reel.Parent = strip
		local win: Item = { kind = result.kind, name = result.name, rarity = result.rarity }
		local cards: { GuiObject } = {}
		for i = 1, CARDS do
			local item = if i == WIN_INDEX then win else randomItem(result.crate)
			local a, b = pair(item.rarity)
			local card = templ:Clone()
			card.Name = "Card" .. i
			card.Visible = true
			card.AnchorPoint = Vector2.zero
			card.Size = UDim2.fromOffset(cardW, cardH)
			card.Position = UDim2.fromOffset((i - 1) * step, top)
			for _, d in card:GetDescendants() do
				-- the rarity strip along the bottom of the card
				local host = d.Parent
				if d:IsA("UIGradient") and host and host:IsA("GuiObject") and host ~= card and host.Position.Y.Scale > 0.8 then d.Color = band(a, b) end
			end
			local name = find(card, "ReelCard4Name") :: TextLabel?
			if name then
				name.Text = item.rarity:upper()
				name.TextColor3 = b
				name.AnchorPoint = Vector2.new(0.5, name.AnchorPoint.Y)
				name.Position = UDim2.new(0.5, 0, name.Position.Y.Scale, name.Position.Y.Offset)
				name.Size = UDim2.new(0.9, 0, name.Size.Y.Scale, name.Size.Y.Offset)
			end
			local icon = find(card, "ReelCard4Icon") :: ImageLabel?
			if icon then
				icon.Image = ""
				picture(icon, item)
			end
			card.Parent = reel
			cards[i] = card
		end
		-- slide: the prize card stops under the line (a little off centre, like a real reel)
		local stripW = strip.AbsoluteSize.X
		local jitter = (math.random() - 0.5) * cardW * 0.7
		local goal = -((WIN_INDEX - 1) * step + cardW / 2 + jitter - stripW / 2)
		local start = stripW * 0.3
		local x = Instance.new("NumberValue")
		x.Value = start
		local lastCard = -1
		local lineSize = line.Size
		local conn = x.Changed:Connect(function(v: number)
			reel.Position = UDim2.fromOffset(math.floor(v), 0)
			local under = math.floor((stripW / 2 - v) / step)
			if under ~= lastCard then
				lastCard = under
				play("ReelTick", 0.9 + math.random() * 0.2)
				line.Size = UDim2.new(lineSize.X.Scale * 2, lineSize.X.Offset * 2, lineSize.Y.Scale, lineSize.Y.Offset)
				TweenService:Create(line, TweenInfo.new(0.1), { Size = lineSize }):Play()
			end
		end)
		reel.Position = UDim2.fromOffset(math.floor(start), 0)
		local slide = TweenService:Create(x, TweenInfo.new(SPIN_TIME, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Value = goal })
		slide:Play()
		slide.Completed:Wait()
		conn:Disconnect()
		x:Destroy()
		-- the prize card lights up
		local winCard = cards[WIN_INDEX]
		local ws = winCard:FindFirstChildWhichIsA("UIStroke", true)
		if ws then
			-- imported outlines are sized relative to the card: change them only through UIAnim.StrokeTo
			UIAnim.StrokeTo(ws, 3, Color3.new(1, 1, 1), 0.05)
			task.delay(0.1, function() UIAnim.StrokeTo(ws, 3, bright, 0.5) end)
		end
		UIAnim.Bump(winCard, 1.12)
		local ri = table.find(Cosmetics.Rarities, result.rarity) or 1
		play(if ri >= 5 then "RewardEpic" elseif ri >= 3 then "RewardBig" else "RewardSmall")
		hint.Text = result.rarity:upper() .. "!"
		hint.TextColor3 = bright
		UIAnim.Bump(hint, 1.4)
		task.wait(1.1)
	else
		play("RewardEpic")
	end

	-- 2. THE SHOWCASE
	-- (2026-11-21) the match map's sky light and haze turned the hall blue: warm, neutral light while it is up
	local restoreLight = warmLight()
	play("HeavySwing", 1.3)
	og.Enabled = false
	flash.BackgroundTransparency = 0
	flash.Parent = rg
	local m = buildRoom(bright)
	local item = showItem(m, result)
	local camera = workspace.CurrentCamera
	local oldType = camera.CameraType
	local oldFov = camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	local center = ROOM_AT + Vector3.new(0, 4.3, -2)
	-- the camera glides in; it is set every frame so nothing else can move it while the showcase is up
	local shot = Instance.new("CFrameValue")
	shot.Value = CFrame.lookAt(ROOM_AT + Vector3.new(0, 5.2, 17), center)
	TweenService:Create(shot, TweenInfo.new(1.6, Enum.EasingStyle.Quint), { Value = CFrame.lookAt(ROOM_AT + Vector3.new(0, 4.6, 13.5), center) }):Play()
	camera.CFrame = shot.Value
	TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	local turn = RunService.RenderStepped:Connect(function(dt: number)
		if item and item.Parent then
			local base = CFrame.new(item:GetBoundingBox().Position)
			item:PivotTo(base * CFrame.Angles(0, dt * 0.9, 0) * base:ToObjectSpace(item:GetPivot()))
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = shot.Value
		camera.FieldOfView = 50
	end)
	-- the words: YOU GOT / NAME / rarity / what it is
	local skin = if result.kind == "SWORD" then Swords.Skin(result.name) else nil
	local skinType = if skin then Swords.Type(skin.type) else nil
	local kindText = if skinType then skinType.name .. " SKIN" elseif result.kind == "ARMOR" then "ARMOR" elseif result.kind == "EXTRA" then "EXTRA" else ""
	local isNew = result.line == "NEW ITEM!"
	local topL = find(rc, "ResultTop") :: TextLabel
	local nameL = find(rc, "ResultName") :: TextLabel
	local typeL = find(rc, "ResultType") :: TextLabel
	topL.Text = if result.skipReel then result.line:upper() elseif isNew then "NEW ITEM!" else "YOU GOT"
	nameL.Text = result.name:upper()
	nameL.TextColor3 = bright
	typeL.Text = if kindText == "" then result.line:upper() elseif isNew or result.skipReel then kindText else kindText .. "  -  " .. result.line:upper()
	local tag = find(rc, "ResultRarity")
	if tag then paintTag(tag, result.rarity) end
	local claim = find(rc, "ClaimButton") :: GuiObject
	local again = find(rc, "AgainButton") :: GuiObject
	if claim:GetAttribute("HomeX") == nil then claim:SetAttribute("HomeX", claim.Position.X.Scale) end
	again.Visible = buttons.again ~= nil
	local homeX = claim:GetAttribute("HomeX") :: number
	claim.Position = UDim2.new(if buttons.again then homeX else 0.5, 0, claim.Position.Y.Scale, claim.Position.Y.Offset)
	if buttons.again then
		local price = find(again, "AgainPrice") :: TextLabel?
		if price then price.Text = tostring(buttons.againPrice or "") end
		local pi = find(again, "AgainPriceIcon") :: ImageLabel?
		if pi then pi.Image = moneyImage(buttons.againGems == true) end
	end
	rg.Enabled = true
	UIAnim.Pop(topL, 0.15, 0.4)
	UIAnim.Pop(nameL, 0.25, 0.5)
	UIAnim.Pop(typeL, 0.4, 0.4)
	UIAnim.Pop(claim, 0.7, 0.5)
	if buttons.again then UIAnim.Pop(again, 0.8, 0.5) end
	local closed = false
	local function close(after: (() -> ())?)
		if closed then return end
		closed = true
		turn:Disconnect()
		shot:Destroy()
		flash:Destroy()
		restoreLight()
		camera.CameraType = oldType
		camera.FieldOfView = oldFov
		if room then
			room:Destroy()
			room = nil
		end
		rg.Enabled = false
		keepHidden:Disconnect()
		for _, other in hidden do
			if other.Parent then other.Enabled = true end
		end
		busy = false
		if after then after() end
	end
	onClaim = function() close(buttons.claim) end
	onAgain = if buttons.again then function() close(buttons.again) end else nil
end

return CaseOpen
