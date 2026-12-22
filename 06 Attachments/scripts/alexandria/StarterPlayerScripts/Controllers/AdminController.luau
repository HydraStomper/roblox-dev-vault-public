--!strict
-- AdminController (client, every mode): the owner's ADMIN button and panel. Built only when the server set the
-- player attribute IsAdmin (the server checks the user id again on every press). The buttons come from the server's
-- list, so each mode shows its own. Pressing one shows the server's short answer at the bottom of the panel.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local C = UIKit.C

local AdminController = {}
local player = Players.LocalPlayer

function AdminController.Start()
	if player:GetAttribute("IsAdmin") ~= true then
		player:GetAttributeChangedSignal("IsAdmin"):Wait()
	end
	local remote = Remotes.Get("Admin")
	local gui = UIKit.gui("Admin", 7)
	local panel = UIKit.panel(gui, "ADMIN", 0.6, 0.66, 1.45)
	local UITheme = require(game:GetService("ReplicatedStorage").Shared.UITheme)
	UITheme.rail("🛠", "ADMIN", UITheme.c.navy3, 12, function() UIKit.show(panel, not panel.frame.Visible) end)
	local status = UIKit.label(panel.frame, { Text = "Only you can see this.", Position = UDim2.fromScale(0.05, 0.88), Size = UDim2.fromScale(0.9, 0.08),
		TextColor3 = Color3.fromRGB(190, 200, 230) })
	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then return end
		if msg.type == "List" then
			for i, a in msg.actions do
				local col = (i - 1) % 3
				local row = (i - 1) // 3
				UIKit.button(panel.frame, a.label, 0.05 + col * 0.31, 0.2 + row * 0.165, 0.28, 0.15, C.NAVY2, function()
					remote:FireServer({ action = a.id })
				end)
			end
		elseif msg.type == "Done" then
			status.Text = tostring(msg.text)
			status.TextColor3 = C.GREEN
			UIKit.sounds:Play("Notify")
		end
	end)
	remote:FireServer({ action = "list" })
end

return AdminController
