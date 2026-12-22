--!strict
-- LootController (CLIENT): the loot part of the match HUD (works with LootService on the server).
--   Weapon slots: slot 3 shows the weapon you found; the lit slot is the one in your hand (character
--     attribute "Slot"). Tap a slot or press 1 2 3.
--   Bag: bandages (first bag button, key 4) and potions (second, key 5) with their counts; tap or press to heal.
--   Pick-up prompt: crates and drops have Style Custom ProximityPrompts; this draws them as the HUD's
--     PickupPrompt (E on a keyboard, tap the prompt on a phone).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local UI = script.Parent.Parent:WaitForChild("UI")
local UIAnim = require(UI:WaitForChild("UIAnim"))
local Screens = require(UI:WaitForChild("Screens"))
local Menus = require(UI:WaitForChild("Menus"))
local SwordMenus = require(UI:WaitForChild("SwordMenus"))
local HudController = require(script.Parent:WaitForChild("HudController"))

local LootController = {}

local player = Players.LocalPlayer
local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local ICON = { Bandage = "rbxassetid://115997274745887", Potion = "rbxassetid://122181018732563" }
local BAGS = { { button = "Bag1Button", kind = "Bandage", action = "UseBandage" }, { button = "Bag2Button", kind = "Potion", action = "UsePotion" } }
local PICKED = Color3.fromRGB(246, 220, 156)
local PLAIN = Color3.fromRGB(169, 132, 74)

local current: ProximityPrompt? = nil
local shown: { [string]: number } = {}

local function canvases(): { Frame }
	return { Screens.Get("MatchHUD").canvas, Screens.Get("MatchHUDPhone").canvas }
end

local function iconOf(slot: Instance): ImageLabel?
	for _, d in slot:GetDescendants() do
		if d:IsA("ImageLabel") and d.Name:match("Icon") then return d end
	end
	for _, d in slot:GetChildren() do
		if d:IsA("ImageLabel") and d.Name ~= "Art" then return d end
	end
	return nil
end

-- The second bag button has no picture or count in the design: give it the first one's.
local function prepareBags(c: Frame)
	local first = c:FindFirstChild("Bag1Button")
	local second = c:FindFirstChild("Bag2Button")
	if not (first and second) then return end
	if not iconOf(second) then
		local icon = iconOf(first)
		if icon then
			local copy = icon:Clone()
			copy.Name = "Bag2Icon"
			copy.Parent = second
		end
	end
	if not second:FindFirstChild("Bag2Count", true) then
		local count = first:FindFirstChild("Bag1Count", true)
		if count then
			local copy = count:Clone()
			copy.Name = "Bag2Count"
			copy.Parent = second
		end
	end
	for i, bag in BAGS do
		local b = c:FindFirstChild(bag.button)
		local icon = if b then iconOf(b) else nil
		if icon then icon.Image = ICON[bag.kind] end
		local count = if b then b:FindFirstChild("Bag" .. i .. "Count", true) else nil
		if count and count:IsA("TextLabel") then count.Text = "x0" end
	end
end

local function draw()
	local ch = player.Character
	if not ch then return end
	local slot3 = (ch:GetAttribute("Slot3") :: string?) or ""
	local inHand = (ch:GetAttribute("Slot") :: number?) or 1
	local counts = { Bandage = (ch:GetAttribute("Bandages") :: number?) or 0, Potion = (ch:GetAttribute("Potions") :: number?) or 0 }
	-- the bag's size grows with a backpack found in the match (MaxPotions / MaxBandages)
	local sizes = { Bandage = (ch:GetAttribute("MaxBandages") :: number?) or Config.MaxBandages, Potion = (ch:GetAttribute("MaxPotions") :: number?) or Config.MaxPotions }
	for _, c in canvases() do
		local s3 = c:FindFirstChild("Slot3Button") :: GuiObject?
		if s3 then
			local was = s3.Visible
			s3.Visible = slot3 ~= ""
			if slot3 ~= "" then
				local icon = iconOf(s3)
				local shownName = Config.WeaponNames[slot3] or slot3 -- "Thrown" shows as Knives
				if icon then SwordMenus.Icon(icon, slot3, Menus.WeaponIcons[shownName]) end
				local key = s3:FindFirstChild("Slot3KeyText", true)
				if key and key:IsA("TextLabel") then key.Text = if phone then shownName:upper() else "3" end
				if not was then UIAnim.Pop(s3, 0, 0.3) end
			end
		end
		for i = 1, 3 do
			local slot = c:FindFirstChild("Slot" .. i .. "Button") :: GuiObject?
			if slot and slot.Visible then
				local on = i == inHand
				local stroke = slot:FindFirstChildOfClass("UIStroke")
				if stroke then UIAnim.StrokeTo(stroke, if on then 2 else 1, if on then PICKED else PLAIN) end
				UIAnim.ScaleTo(slot, if on then 1.08 else 0.94, 0.3, Enum.EasingStyle.Back)
			end
		end
		for i, bag in BAGS do
			local b = c:FindFirstChild(bag.button) :: GuiObject?
			if not b then continue end
			local n = counts[bag.kind]
			local count = b:FindFirstChild("Bag" .. i .. "Count", true)
			if count and count:IsA("TextLabel") then count.Text = n .. "/" .. sizes[bag.kind] end
			local icon = iconOf(b)
			if icon then UIAnim.Tween(icon, 0.2, { ImageTransparency = if n > 0 then 0 else 0.6 }, Enum.EasingStyle.Quad) end
			local key = bag.kind .. c.Name
			if n > (shown[key] or 0) then UIAnim.Bump(b, 1.2) end
			shown[key] = n
		end
	end
end

local function watch(character: Model)
	table.clear(shown)
	for _, name in { "Slot3", "Slot", "Potions", "Bandages", "MaxPotions", "MaxBandages" } do
		character:GetAttributeChangedSignal(name):Connect(draw)
	end
	draw()
end

local function showPrompt(prompt: ProximityPrompt?)
	for _, c in canvases() do
		local pp = c:FindFirstChild("PickupPrompt") :: GuiObject?
		if not pp then continue end
		if prompt then
			local action = pp:FindFirstChild("PickupText", true)
			local item = pp:FindFirstChild("PickupItem", true)
			local key = pp:FindFirstChild("PickupKeyText", true)
			if action and action:IsA("TextLabel") then
				action.Text = (if prompt.HoldDuration > 0 then "HOLD TO " else "") .. prompt.ActionText:upper()
			end
			if item and item:IsA("TextLabel") then item.Text = prompt.ObjectText end
			if key and key:IsA("TextLabel") then key.Text = if phone then "!" else "E" end
			local was = pp.Visible
			pp.Visible = true
			if not was then UIAnim.Pop(pp, 0, 0.85) end
		else
			pp.Visible = false
		end
	end
end

function LootController.Start()
	for _, c in canvases() do
		prepareBags(c)
		for _, bag in BAGS do
			local b = c:FindFirstChild(bag.button)
			if b and b:IsA("GuiButton") then
				b.Visible = true
				UIAnim.Button(b, function() HudController.Action:Fire(bag.action, true) end)
			end
		end
		local pp = c:FindFirstChild("PickupPrompt") :: GuiObject?
		if pp then
			pp.Visible = false
			-- a phone has no E key: holding the prompt itself works like holding E
			local hit = Instance.new("TextButton")
			hit.Name = "Hit"
			hit.Text = ""
			hit.BackgroundTransparency = 1
			hit.Size = UDim2.fromScale(1, 1)
			hit.ZIndex = 50
			hit.Parent = pp
			hit.MouseButton1Down:Connect(function()
				if current then current:InputHoldBegin() end
			end)
			hit.MouseButton1Up:Connect(function()
				if current then current:InputHoldEnd() end
			end)
			hit.MouseLeave:Connect(function()
				if current then current:InputHoldEnd() end
			end)
		end
	end

	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
		current = prompt
		showPrompt(prompt)
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		if prompt == current then
			current = nil
			showPrompt(nil)
		end
	end)
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt: ProximityPrompt)
		if prompt ~= current then return end
		for _, c in canvases() do
			local pp = c:FindFirstChild("PickupPrompt") :: GuiObject?
			if pp then UIAnim.ScaleTo(pp, 0.94, prompt.HoldDuration, Enum.EasingStyle.Linear) end
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt ~= current then return end
		for _, c in canvases() do
			local pp = c:FindFirstChild("PickupPrompt") :: GuiObject?
			if pp then UIAnim.Bump(pp, 1.12) end
		end
	end)

	player.CharacterAdded:Connect(watch)
	if player.Character then task.spawn(watch, player.Character) end
end

return LootController
