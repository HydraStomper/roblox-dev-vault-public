--!strict
-- TitleController (CLIENT, 2026-11-20): every player's worn title (player attribute Title, Shared/Titles) floats
-- above their head in its rarity colour; and when you earn a new title a "NEW TITLE!" note pops with a sound.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Titles = require(Shared:WaitForChild("Titles"))
local Swords = require(Shared:WaitForChild("Swords"))
local UI = script.Parent.Parent:WaitForChild("UI")
local Popups = require(UI:WaitForChild("Popups"))
local Style = require(UI:WaitForChild("Style"))
local SoundController = require(script.Parent:WaitForChild("SoundController"))

local TitleController = {}

local player = Players.LocalPlayer

local function tag(p: Player)
	local function draw()
		local ch = p.Character
		local head = ch and ch:FindFirstChild("Head")
		if not (head and head:IsA("BasePart")) then return end
		local gui = head:FindFirstChild("TitleTag") :: BillboardGui?
		local name = p:GetAttribute("Title")
		local t = if type(name) == "string" and name ~= "" then Titles.ByName(name) else nil
		if not t then
			if gui then gui:Destroy() end
			return
		end
		if not gui then
			-- (2026-11-21) the design's tag: a leather plate with the title in its rarity colour (Figma GameFeedback)
			local g = Instance.new("BillboardGui")
			g.Name = "TitleTag"
			g.Size = UDim2.fromScale(4.4, 0.75)
			g.StudsOffsetWorldSpace = Vector3.new(0, 3.1, 0)
			g.MaxDistance = 60
			g.LightInfluence = 0
			g.Adornee = head
			local plate = Style.Plate("Leather")
			if plate then plate.Parent = g end
			local l = Instance.new("TextLabel")
			l.Name = "Text"
			l.BackgroundTransparency = 1
			l.AnchorPoint = Vector2.new(0.5, 0.5)
			l.Position = UDim2.fromScale(0.5, 0.52)
			l.Size = UDim2.fromScale(0.9, 0.72)
			l.TextScaled = true
			l.ZIndex = 10
			Style.Text(l, true, 1.5)
			l.Parent = g
			g.Parent = head
			gui = g
		end
		local l = (gui :: BillboardGui):FindFirstChild("Text") :: TextLabel
		l.Text = t.name:upper()
		l.TextColor3 = Swords.RarityColor[t.rarity] or Color3.new(1, 1, 1)
	end
	p:GetAttributeChangedSignal("Title"):Connect(draw)
	p.CharacterAdded:Connect(function(ch)
		ch:WaitForChild("Head", 10)
		task.wait(0.5)
		draw()
	end)
	if p.Character then task.spawn(draw) end
end

function TitleController.Start()
	for _, p in Players:GetPlayers() do tag(p) end
	Players.PlayerAdded:Connect(tag)
	-- new titles: compare what you have now with before (the saved numbers loading is not "earning")
	local had: { [string]: boolean } = {}
	local ready = false
	local function check()
		if player:GetAttribute("DataLoaded") ~= true then return end
		local newOnes = {}
		for _, t in Titles.List do
			if Titles.Has(player, t) then
				if ready and not had[t.name] then table.insert(newOnes, t) end
				had[t.name] = true
			end
		end
		ready = true
		for i, t in newOnes do
			task.delay((i - 1) * 3.2, function()
				SoundController.Play("Unlock")
				Popups.Note("NEW TITLE: " .. t.name:upper() .. "!", "Wear it from the Locker (TITLES).")
			end)
		end
	end
	for _, a in { "DataLoaded", "XP", "Kills", "Wins", "Matches", "Top3", "OwnedSwords" } do
		player:GetAttributeChangedSignal(a):Connect(check)
	end
	player.AttributeChanged:Connect(function(name: string)
		if name:match("^Mastery_") then check() end
	end)
	check()
end

return TitleController
