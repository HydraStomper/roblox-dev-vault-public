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
	Fanfare   = { id = "rbxassetid://1848281810", volume = 0.6, group = "UI", pitchVar = 0 },        -- "Everything Works Out - Tag2" (APMOfficial), 3.7 s sting; the old pick was a 170 s track. Not yet auditioned
	Milestone = { id = "rbxassetid://3454671965", volume = 0.7, group = "UI", pitchVar = 0 },       -- Badge Fanfare (Roblox)
	Notify    = { id = "rbxassetid://104000340117740", volume = 0.5, group = "UI" },                -- Notification Chime
	Bonk      = { id = "rbxassetid://3765689841", volume = 0.6, group = "SFX" },                    -- Cartoon Bonk (soft, kid-friendly hit)
	Jump      = { id = "rbxassetid://2772396665", volume = 0.4, group = "SFX" },                    -- Cartoon Jump Sound - BOING
	LowFuel   = { id = "rbxassetid://109359226723492", volume = 0.4, group = "UI", pitchVar = 0, minGap = 5 }, -- the short bubble pop, played lower, TaxiController every 6 s while the tank is low (the 2 s Notify chime was too long)
	-- ambient (AmbientController): beds are looped at a base volume that the zone weight scales; the rest are one-shots
	AmbSea    = { id = "rbxassetid://78025480791776", volume = 0.14, group = "Ambient" },  -- "Soothing ocean waves" (DistrokidOfficial)
	AmbCity   = { id = "rbxassetid://9112888010", volume = 0.08, group = "Ambient" },     -- "Traffic Ca 3 (SFX)" (Pro Sound Effects), parkside traffic, honks, birds, 56 s loop
	AmbPark   = { id = "rbxassetid://9112831284", volume = 0.12, group = "Ambient" },      -- "Morning Birds 1 (SFX)" (Pro Sound Effects), 36 s loop
	GullA     = { id = "rbxassetid://9118858279", volume = 0.25, group = "Ambient", minGap = 4 }, -- "Seagull Squawks 1 (SFX)", 6 s
	GullB     = { id = "rbxassetid://9118858259", volume = 0.25, group = "Ambient", minGap = 4 }, -- "Seagull Squawks 3 (SFX)", 3.5 s
	TramBell  = { id = "rbxassetid://121689839470141", volume = 0.25, group = "Ambient", minGap = 8 }, -- "Tram bell 2" (felixg19), vintage tram bell; user upload, length not checked
	-- car radio (RadioController): Roblox-licensed APM Music tracks (creator APMOfficial), looped, low volume
	RadioChill  = { id = "rbxassetid://9046862941", volume = 0.25, group = "Music" },              -- Sunset Chill (Bed Version)
	RadioUpbeat = { id = "rbxassetid://9044717069", volume = 0.25, group = "Music" },              -- Higher Ground (b), sunny dance pop
	RadioBaladi = { id = "rbxassetid://1840794098", volume = 0.25, group = "Music" },              -- "Arabian Souk (C)" (APMOfficial): chosen by title for the Egyptian vibe, content not heard
	-- MusicDirector (all APM Music, looped, all unheard: audition)
	MusicLobby      = { id = "rbxassetid://1839857481", volume = 0.3, group = "Music" },           -- "Playtime", 105 s, bouncy
	MusicCheckpoint = { id = "rbxassetid://9039543444", volume = 0.28, group = "Music" },          -- "Playing it Straight (c)", 143 s, quirky pizzicato "light comedy tension"
	MusicRace       = { id = "rbxassetid://9044427629", volume = 0.3, group = "Music" },           -- "Best Of Friends", 60 s, bright electro indie that builds
}
return SoundIds
