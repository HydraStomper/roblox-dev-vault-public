--!strict
-- FriendsController (client, every mode): the big banners of ReferralService ("Referral": welcome gift, inviter rewards)
-- and, in Free Roam, ConvoyService ("Convoy": the wedding convoy call, joined, paid). One banner, 3.5 s, pops in with a
-- sound; gifts and pay add confetti. The server decides everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))
local C = UIKit.C

local FriendsController = {}

function FriendsController.Start()
	local gui = UIKit.gui("Friends", 5)
	local banner = UIKit.box(gui, 0.5, 0.2, 0.4, 0.1, C.PINK, { AnchorPoint = Vector2.new(0.5, 0), Visible = false })
	UIKit.round(banner, 0.3)
	UIKit.stroke(banner, C.BLK, 3)
	local big = UIKit.label(banner, { Text = "", Size = UDim2.fromScale(0.92, 0.55), Position = UDim2.fromScale(0.5, 0.06), AnchorPoint = Vector2.new(0.5, 0) })
	local small = UIKit.label(banner, { Text = "", Size = UDim2.fromScale(0.9, 0.32), Position = UDim2.fromScale(0.5, 0.62), AnchorPoint = Vector2.new(0.5, 0), TextColor3 = C.WHITE })
	UIKit.new("UIAspectRatioConstraint", { AspectRatio = 5 }, banner)
	local scale = UIKit.new("UIScale", {}, banner)
	local shown = 0

	local function show(title: string, sub: string, sound: string, party: boolean)
		big.Text = title
		small.Text = sub
		banner.Visible = true
		UIKit.pop(scale, 0.4)
		UIKit.sounds:Play(sound)
		if party then UIKit.confetti(gui) end
		shown += 1
		local mine = shown
		task.delay(3.5, function() if shown == mine then banner.Visible = false end end)
	end

	Remotes.Get("Referral").OnClientEvent:Connect(function(msg: any)
		if msg.type == "Welcome" then
			show("A GIFT FROM YOUR FRIEND!", "FRIEND YELLOW PAINT", "Fanfare", true)
		elseif msg.type == "Reward" then
			if msg.item == "horn" then show("YOUR FRIEND PLAYED!", "NEW: FRIEND HORN", "Fanfare", true)
			elseif msg.item == "flag" then show("3 FRIENDS!", "NEW: ROOF FLAG", "Fanfare", true)
			else show("FRIENDS: " .. tostring(msg.n), "THANKS FOR INVITING!", "Milestone", true) end
		end
	end)

	if PlaceConfig.mode() ~= "FreeRoam" then return end
	Remotes.Get("Convoy").OnClientEvent:Connect(function(msg: any)
		if msg.type == "Call" then
			show("WEDDING! JOIN THE CONVOY!", "DRIVE BEHIND THE ♥ CAR", "Notify", false)
		elseif msg.type == "Joined" then
			show("IN THE CONVOY! ♥", "FOLLOW THEM TO THE HALL", "Pop", false)
		elseif msg.type == "Paid" then
			local sub = if (msg.n or 0) > 0 then (tostring(msg.n) .. " FRIENDS CAME ALONG") else "WEDDING BONUS"
			show("+" .. tostring(msg.coins) .. " CONVOY BONUS!", sub, "Coin", true)
		end
	end)
end

return FriendsController
