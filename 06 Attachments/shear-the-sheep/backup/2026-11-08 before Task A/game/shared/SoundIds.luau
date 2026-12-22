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
	-- Shear the Sheep, from the Creator Store. Names checked, not listened to.
	Snip      = { id = "rbxassetid://3739765463", volume = 0.5, group = "SFX", pitchVar = 0, minGap = 0.03 }, -- ScissorsSnipping
	Poof      = { id = "rbxassetid://109359226723492", volume = 0.35, group = "SFX", pitchVar = 0.02, minGap = 0.03 }, -- soft bubble pop, pitch steps with the combo
	Baa       = { id = "rbxassetid://97263108343290", volume = 0.5, group = "SFX", pitchVar = 0.06, minGap = 0.5 },    -- sheep baa
	BaaSparkle = { id = "rbxassetid://97263108343290", volume = 0.6, group = "SFX", pitchVar = 0.03, minGap = 0.5 },
	Chime     = { id = "rbxassetid://18448089848", volume = 0.6, group = "SFX", pitchVar = 0 },     -- Success Ding
	Buzz      = { id = "rbxassetid://86804523688901", volume = 0.25, group = "SFX", pitchVar = 0 }, -- hair clippers sound
	Pickup    = { id = "rbxassetid://109359226723492", volume = 0.2, group = "SFX", pitchVar = 0.05, minGap = 0.04 },
	Squish    = { id = "rbxassetid://87295773843957", volume = 0.6, group = "SFX" },                -- SLIME SQUISHY 1, the press
	GateCreak = { id = "rbxassetid://9120829698", volume = 0.7, group = "SFX", pitchVar = 0 },      -- Wood Creak 2
	Sting     = { id = "rbxassetid://1848281810", volume = 0.7, group = "UI", pitchVar = 0 },       -- Everything Works Out - Tag2, 3.7 s
	Firework  = { id = "rbxassetid://83996729056576", volume = 0.45, group = "SFX", pitchVar = 0.05, minGap = 0.12 }, -- Firework Explosion (EasyPlay Creations), Update 4 ending
	MusicLobby = { id = "rbxassetid://1839857481", volume = 0.25, group = "Music" },                -- Playtime
	MusicFarm = { id = "rbxassetid://1839388897", volume = 0.25, group = "Music" },                 -- Acoustic Walk
	MusicHigh = { id = "rbxassetid://1839412328", volume = 0.25, group = "Music" },                 -- Morning Light
	MusicMega = { id = "rbxassetid://9044946334", volume = 0.3, group = "Music" },                  -- Feel That Move
}
return SoundIds
