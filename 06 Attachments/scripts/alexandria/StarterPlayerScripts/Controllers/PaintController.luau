--!strict
-- PaintController (client, Free Roam): the PAINT button (left, above DAILY GIFT) and the PAINT SHOP panel for the
-- vehicle the player drives now. Tap a colour to pick it, then the big button: BUY (coins, once per vehicle) or
-- PAINT IT. Paint Studio colours and UNDERGLOW say PAINT STUDIO PASS until Pass_PaintStudio; flame colours say
-- TURBO FLAMES PASS until Pass_TurboFlames. The server decides everything (Services.PaintService, "Paint" remote);
-- this screen only reads the attributes Paints (JSON), Flame, Taxi and the pass attributes.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local PaintConfig = require(Shared:WaitForChild("PaintConfig"))
local TaxiConfig = require(Shared:WaitForChild("TaxiConfig"))
local C = UIKit.C

local PaintController = {}
local player = Players.LocalPlayer
local WHY = { coins = "Not enough coins yet!", pass = "Needs the pass!", locked = "Buy it first!", starter = "In the Starter Pack!", friend = "A gift for invited friends!" }

local function stroke(b: GuiObject, on: boolean)
	local s = b:FindFirstChildOfClass("UIStroke")
	if s then s.Color = if on then C.YEL else C.BLK; s.Thickness = if on then 5 else 3 end
end

function PaintController.Start()
	local remote = Remotes.Get("Paint")
	local gui = UIKit.gui("Paint", 6)
	local panel = UIKit.panel(gui, "PAINT SHOP", 0.62, 0.82, 1.45)
	local f = panel.frame
	local selected: string? = nil
	local note: string? = nil -- a short message that replaces the vehicle line for a moment
	local refresh: () -> ()

	local info = UIKit.label(f, { Text = "", Position = UDim2.fromScale(0.05, 0.155), Size = UDim2.fromScale(0.9, 0.055),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(190, 200, 230) })
	local swatches: { [string]: TextButton } = {}
	local coinRow, studioRow = 0, 0
	for _, p in PaintConfig.PAINTS do
		local x, y, h, w = 0, 0, 0, 0.13
		if p.studio or p.starter then -- Paint Studio row, plus the Starter Pack paint at its end
			x, y, h, w = 0.05 + studioRow * 0.113, 0.56, 0.12, 0.105 -- 8 fit: 6 studio, Starter, Friend
			studioRow += 1
		else
			x, y, h = 0.05 + (coinRow % 6) * 0.15, 0.22 + math.floor(coinRow / 6) * 0.13, 0.11
			coinRow += 1
		end
		local b = UIKit.button(f, "", x, y, w, h, p.color, function() selected = p.id; refresh() end)
		if p.material == Enum.Material.Neon then UIKit.new("UIGradient", { Color = ColorSequence.new(C.WHITE, p.color), Rotation = 90 }, b) end
		swatches[p.id] = b
	end
	UIKit.label(f, { Text = "PAINT STUDIO", Position = UDim2.fromScale(0.05, 0.49), Size = UDim2.fromScale(0.4, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.YEL })
	local studioLock = UIKit.label(f, { Text = "PAINT STUDIO PASS", Position = UDim2.fromScale(0.5, 0.495), Size = UDim2.fromScale(0.45, 0.05),
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.PINK })
	local glow = UIKit.button(f, "UNDERGLOW", 0.05, 0.69, 0.27, 0.1, C.NAVY2, function() remote:FireServer({ action = "glow" }) end)
	UIKit.button(f, "FACTORY", 0.34, 0.69, 0.22, 0.1, C.GREY, function() selected = "Factory"; refresh() end)
	local action = UIKit.button(f, "", 0.6, 0.685, 0.35, 0.11, C.GREEN, function()
		if not selected then return end
		local p = PaintConfig.paint(selected)
		remote:FireServer({ action = if p and not p.studio and not p.starter then "buy" else "use", id = selected })
	end)
	UIKit.label(f, { Text = "FLAMES", Position = UDim2.fromScale(0.05, 0.83), Size = UDim2.fromScale(0.14, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.YEL })
	local flameButtons: { [string]: TextButton } = {}
	for i, fl in PaintConfig.FLAMES do
		local b = UIKit.button(f, "", 0.2 + (i - 1) * 0.1, 0.815, 0.09, 0.09, fl.color, function()
			remote:FireServer({ action = "flame", id = fl.id })
		end)
		if fl.id == "Rainbow" then
			b.BackgroundColor3 = C.WHITE
			UIKit.new("UIGradient", { Color = fl.seq }, b)
		end
		flameButtons[fl.id] = b
	end
	local flameLock = UIKit.label(f, { Text = "TURBO FLAMES PASS", Position = UDim2.fromScale(0.71, 0.835), Size = UDim2.fromScale(0.26, 0.05),
		TextColor3 = C.PINK })

	function refresh()
		local taxi = player:GetAttribute("Taxi")
		local ok, all = pcall(HttpService.JSONDecode, HttpService, (player:GetAttribute("Paints") :: string?) or "{}")
		local e = if ok and type(all) == "table" and type(all[taxi]) == "table" then all[taxi] else {}
		local have = if type(e.have) == "table" then e.have else {}
		local on = e.on
		local studioOk = player:GetAttribute("Pass_PaintStudio") == true
		local flameOk = player:GetAttribute("Pass_TurboFlames") == true
		local starterOk = player:GetAttribute("Starter") == true
		local function freed(p: PaintConfig.Paint): boolean return player:GetAttribute(p.unlock or "Starter") == true end
		local tinfo = TaxiConfig.taxi(taxi)
		local fare = if tinfo then tinfo.fare else 1
		info.Text = note or ((if tinfo then string.upper(tinfo.name) else "YOUR TAXI") .. ": PICK A COLOUR!")
		for _, p in PaintConfig.PAINTS do
			local b = swatches[p.id]
			UIKit.setButton(b, if on == p.id then "ON" elseif p.starter then (if freed(p) then p.name else "LOCKED") elseif p.studio then (if studioOk then p.name else "LOCKED")
				elseif have[p.id] then "OWNED" else tostring(PaintConfig.price(p, fare)))
			stroke(b, selected == p.id)
		end
		studioLock.Visible = not studioOk
		UIKit.setButton(glow, if not studioOk then "UNDERGLOW: PASS" elseif e.glow then "UNDERGLOW ON" else "UNDERGLOW OFF",
			if studioOk and e.glow then C.TEAL else C.NAVY2)
		flameLock.Visible = not flameOk
		local flame = player:GetAttribute("Flame")
		for id, b in flameButtons do
			local ok = flameOk or (starterOk and id == "Green")
			UIKit.setButton(b, if ok then "" else "X")
			stroke(b, ok and flame == id)
		end
		-- the big button says what tapping it does
		local p = PaintConfig.paint(selected)
		action.Visible = selected ~= nil
		if selected == "Factory" then
			UIKit.setButton(action, if on == nil then "ON NOW" else "PAINT IT", if on == nil then C.GREY else C.GREEN)
		elseif p and p.studio and not studioOk then
			UIKit.setButton(action, "NEEDS PASS", C.GREY)
		elseif p and p.starter and not freed(p) then
			UIKit.setButton(action, if p.unlock then "INVITE GIFT" else "STARTER PACK", C.GREY)
		elseif p and on == p.id then
			UIKit.setButton(action, "ON NOW", C.GREY)
		elseif p and not p.studio and not p.starter and not have[p.id] then
			UIKit.setButton(action, "BUY " .. PaintConfig.price(p, fare), C.YEL)
		else
			UIKit.setButton(action, "PAINT IT", C.GREEN)
		end
	end

	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" or msg.type ~= "Result" then return end
		if msg.ok then
			UIKit.sounds:Play(if msg.action == "buy" then "Purchase" else "Pop")
			if msg.action == "buy" then UIKit.confetti(f) end
			note = nil
		else
			UIKit.sounds:Play("Error")
			note = WHY[msg.why] or "Try again!"
			task.delay(2, function() note = nil; refresh() end)
		end
		refresh()
	end)
	for _, attr in { "Paints", "Flame", "Taxi", "Pass_PaintStudio", "Pass_TurboFlames", "Starter", "FriendGift" } do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	local UITheme = require(game:GetService("ReplicatedStorage").Shared.UITheme)
	UITheme.rail("🎨", "PAINT", UITheme.c.navy3, 5, function()
		if not panel.frame.Visible then selected = nil; refresh() end
		UIKit.show(panel, not panel.frame.Visible)
	end)
	refresh()
end

return PaintController
