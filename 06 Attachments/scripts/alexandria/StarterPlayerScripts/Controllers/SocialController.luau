--!strict
-- SocialController (client, every mode): a small "FRIEND BONUS +20%" chip while the FriendBonus attribute is over 1
-- (SocialService sets it), and in Free Roam and the Lobby an INVITE button that opens Roblox's invite-friends screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RobloxSocial = game:GetService("SocialService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))
local C = UIKit.C
local UITheme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UITheme"))

local SocialController = {}
local player = Players.LocalPlayer

function SocialController.Start()
	local gui = UIKit.gui("Social", 3)
	local st = UITheme.statusChip(4, C.PINK, "\u{1F465}") -- friend bonus: top-right stack
	st.label.Text = "FRIEND +20%"
	local chipScale = UIKit.new("UIScale", {}, st.frame)
	local wasOn = false
	local function update()
		local fb = player:GetAttribute("FriendBonus")
		local on = type(fb) == "number" and fb > 1
		if on and not wasOn then
			UIKit.sounds:Play("Notify")
			UIKit.pop(chipScale, 1.3)
		end
		wasOn = on
		st.want(on)
	end
	player:GetAttributeChangedSignal("FriendBonus"):Connect(update)
	update()

	local mode = PlaceConfig.mode()
	if mode ~= "FreeRoam" and mode ~= "Lobby" then return end
	local UITheme = require(game:GetService("ReplicatedStorage").Shared.UITheme)
	UITheme.rail("👥", "INVITE", UITheme.c.navy3, 11, function()
		local ok, can = pcall(function() return RobloxSocial:CanSendGameInviteAsync(player) end)
		if not (ok and can) then return end
		-- launch data marks the friend as invited by this player (ReferralService gives both a gift)
		local opts = Instance.new("ExperienceInviteOptions")
		opts.LaunchData = "ref" .. player.UserId
		opts.PromptMessage = "Drive taxis with me!"
		pcall(function() RobloxSocial:PromptGameInvite(player, opts) end)
	end)
end

return SocialController
