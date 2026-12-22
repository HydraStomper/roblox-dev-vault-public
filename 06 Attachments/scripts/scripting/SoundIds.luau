--!strict
-- SoundIds: default sound library for SoundKit. IDs came from the Creator Store audio search (names matched to the
-- category via MarketplaceService:GetProductInfo, asset type Audio). The AI cannot listen: audition them in a Play test.
-- Override or replace any entry per game. Run the SoundCheck snippet (Audio note) to find IDs that fail to load.
local SoundIds = {
	UIClick   = { id = "rbxassetid://88442833509532", volume = 0.5, group = "UI", minGap = 0.06 },   -- ui-simple-button-click
	UIHover   = { id = "rbxassetid://139719503904449", volume = 0.25, group = "UI", minGap = 0.08 },  -- UI_3_Clicks_02_Hover
	UIOpen    = { id = "rbxassetid://133820081532712", volume = 0.45, group = "UI" },                -- swoosh-sound for UI
	UIClose   = { id = "rbxassetid://107710687218353", volume = 0.4, group = "UI" },                 -- swoosh UI sound
	Coin      = { id = "rbxassetid://1169806635", volume = 0.5, group = "SFX", pitchVar = 0.03 },   -- Coin Collect 2 - SFX
	Pop       = { id = "rbxassetid://109359226723492", volume = 0.5, group = "SFX" },               -- cartoon bubble pop
	LevelUp   = { id = "rbxassetid://112485797063762", volume = 0.7, group = "UI", pitchVar = 0 },  -- UI - Level Up
	Upgrade   = { id = "rbxassetid://134821092416328", volume = 0.7, group = "UI", pitchVar = 0 },  -- Rewards Level Up - Next Tier
	Purchase  = { id = "rbxassetid://134810204798705", volume = 0.6, group = "UI", pitchVar = 0 },  -- Cash Register
	Error     = { id = "rbxassetid://91501650514390", volume = 0.4, group = "UI", pitchVar = 0 },   -- Error Buzz - Daily Sounds
	ChestOpen = { id = "rbxassetid://116841971399984", volume = 0.7, group = "SFX" },               -- Chest opening
	Fanfare   = { id = "rbxassetid://110616737058623", volume = 0.7, group = "UI", pitchVar = 0 },  -- Victory Fanfare (Reward/UI State)
	Milestone = { id = "rbxassetid://3454671965", volume = 0.7, group = "UI", pitchVar = 0 },       -- Badge Fanfare (Roblox)
	Notify    = { id = "rbxassetid://104000340117740", volume = 0.5, group = "UI" },                -- Notification Chime
	Bonk      = { id = "rbxassetid://3765689841", volume = 0.6, group = "SFX" },                    -- Cartoon Bonk (soft, kid-friendly hit)
	Jump      = { id = "rbxassetid://2772396665", volume = 0.4, group = "SFX" },                    -- Cartoon Jump Sound - BOING
}
return SoundIds
