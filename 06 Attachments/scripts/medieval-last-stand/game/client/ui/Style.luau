--!strict
-- Style (StarterPlayerScripts.UI, 2026-11-21): the Figma design's look for the few things drawn in code (hit
-- numbers, the zone arrow, title tags over heads, the reward burst). Same fonts as the imported screens
-- (Merriweather Heavy stands in for Cinzel, Montserrat for the body), the gold / parchment / ink colours, and the
-- leather and crimson plates copied from imported screens so the textures match. Reference: Figma frame 119:2
-- "GameFeedback" (ui/screens_v3.js).
local Players = game:GetService("Players")

local Style = {}

Style.HEAD = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Heavy)
Style.BODY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
Style.GOLD_HI = Color3.fromRGB(246, 220, 156)
Style.GOLD = Color3.fromRGB(231, 196, 123)
Style.GOLD_DEEP = Color3.fromRGB(169, 132, 74)
Style.PARCHMENT = Color3.fromRGB(239, 227, 200)
Style.NUMBER = Color3.fromRGB(243, 199, 90)
Style.GEM = Color3.fromRGB(159, 208, 255)
Style.INK = Color3.fromRGB(26, 19, 12)
Style.KO = Color3.fromRGB(255, 90, 74)

-- a label in the design's heading (true) or body font, with the dark outline the design uses on the game view
function Style.Text(label: TextLabel, heading: boolean, outline: number?)
	label.FontFace = if heading then Style.HEAD else Style.BODY
	local s = label:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	s.Color = Style.INK
	s.Thickness = outline or 3
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = label
end

-- a copy of an imported plate (texture, gold edge, corners) without its text or shadow, sized to fill `parent`
-- kind: "Leather" (dark leather, like the title tag preview) or "Crimson" (like the TODAY tag)
local SOURCES = { Leather = { "LockerTitles", "TagPreview" }, Crimson = { "DailyRewards", "Day3Today" } }
function Style.Plate(kind: string): GuiObject?
	local src = SOURCES[kind]
	local gui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local screen = gui and gui:FindFirstChild(src[1])
	local plate = screen and screen:FindFirstChild(src[2], true)
	if not (plate and plate:IsA("GuiObject")) then return nil end
	local p = plate:Clone()
	for _, d in p:GetChildren() do
		if d:IsA("TextLabel") or d:GetAttribute("ShadowFor") or d:IsA("UIScale") then d:Destroy() end
	end
	p.Name = kind .. "Plate"
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Position = UDim2.fromScale(0.5, 0.5)
	p.Size = UDim2.fromScale(1, 1)
	p.Visible = true
	return p
end

return Style
