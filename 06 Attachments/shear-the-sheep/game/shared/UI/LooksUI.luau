--!strict
-- LooksUI: one window for all five cosmetics. Everything can be looked at first. Tap a card to wear it; locked cards wait for the one fixed price.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local Kit = require(script.Parent.Kit)

local LooksUI = {}
local player = Players.LocalPlayer
local SLOTS = 8
local ICON = { ToolSkins = "SteelShears", WoolPops = "WoolBall", ShearTrails = "X", WagonPaints = "FarmTractor" }
local GREY = { ToolSkins = "SteelShearsGrey", WoolPops = "WoolBall", ShearTrails = "StarGrey", WagonPaints = "FarmTractor" }
local showing: string? = nil

local function cosmetic(cat: string): any
	for _, c in Config.Cosmetics do
		if c.id == cat then return c end
	end
	return nil
end

local function owned(cat: string, o: any, i: number): boolean
	local p = Store.Profile
	if i == 1 then return true end
	if o.pass then return p.passes ~= nil and p.passes[o.pass] == true end
	return p.cosmetics ~= nil and p.cosmetics[cat] == true
end

local function picture(icon: ImageLabel, cat: string, o: any, i: number)
	local g = icon:FindFirstChildOfClass("UIGradient")
	if g then g:Destroy() end
	icon.ImageColor3 = Color3.new(1, 1, 1)
	if cat == "FarmerHats" then
		icon.Image = IconMap[o.hat or ("Hat" .. tostring(player:GetAttribute("Class") or "Farmhand"))] or ""
	elseif o.color or o.seq then
		icon.Image = IconMap[GREY[cat]] or ""
		if o.color then icon.ImageColor3 = o.color end
		if o.seq then
			local made = Instance.new("UIGradient")
			made.Color = o.seq
			made.Parent = icon
		end
	else
		icon.Image = IconMap[ICON[cat]] or ""
	end
end

local function draw()
	local cat = showing
	if not cat then return end
	local w = (Kit.Canvas("LooksPicker") :: any).Window
	local def = cosmetic(cat)
	local list = Config.Looks[cat]
	local wearing = player:GetAttribute("Look" .. cat) or list[1].id
	local all = Store.Profile.cosmetics ~= nil and Store.Profile.cosmetics[cat] == true
	Kit.Set(w.TitleBar.TitleLabel, def.name)
	for i = 1, SLOTS do
		local card = w:FindFirstChild("Option" .. i .. "Button")
		local o = list[i]
		card.Visible = o ~= nil
		if o then
			local have = owned(cat, o, i)
			picture(card.ItemIcon, cat, o, i)
			Kit.Set(card.NameLabel, if o.pass and not have then "VIP only" else o.name)
			card.LockOverlay.Visible = not have
			card.LockIcon.Visible = not have
			card.SelectedFrame.Visible = o.id == wearing
			card.CheckIcon.Visible = o.id == wearing
		end
	end
	w.UnlockButton.Visible = not all
	if not all then Kit.Restyle(w.UnlockButton, "magenta", def.price, "Robux") end
	Kit.Set(w.HintLabel, if all then "Tap one to wear it" else "One price unlocks all of these")
end

function LooksUI.Open(cat: string)
	showing = cat
	Kit.Open("LooksPicker", true)
	draw()
end

function LooksUI.Start()
	local w = (Kit.Canvas("LooksPicker") :: any).Window
	Kit.Press(w.TitleBar.CloseButton, function()
		showing = nil
		Kit.Open("RobuxStore_More", true)
	end)
	for i = 1, SLOTS do
		Kit.Press(w:FindFirstChild("Option" .. i .. "Button"), function()
			local cat = showing
			local o = cat and Config.Looks[cat][i]
			if not cat or not o then return end
			if owned(cat, o, i) then
				Remotes.Get("PickLook"):FireServer(cat, o.id)
			elseif o.pass then
				Kit.Open("RobuxStore", true)
			else
				Kit.Pop(w.UnlockButton, 1.15)
			end
		end)
	end
	Kit.Press(w.UnlockButton, function()
		if showing then Remotes.Get("PromptBuy"):FireServer("product", showing) end
	end)
	Store.Changed:Connect(function()
		if Kit.IsOpen("LooksPicker") then draw() end
	end)
	for cat in Config.Looks do
		player:GetAttributeChangedSignal("Look" .. cat):Connect(function()
			if not Kit.IsOpen("LooksPicker") then return end
			draw()
			-- the look you just put on pops, so the tap clearly worked (Task B)
			local wearing = player:GetAttribute("Look" .. cat)
			for i, o in Config.Looks[cat] do
				local card = w:FindFirstChild("Option" .. i .. "Button")
				if card and o.id == wearing and showing == cat then Kit.Pop(card, 1.15) end
			end
		end)
	end
end

return LooksUI
