--!strict
-- SoundIds: every sound the game plays. IDs come from the Creator Store; the AI cannot listen, so each one was measured in Studio instead (owner,
-- 2026-11-09 sound rework): an AudioAnalyzer read its loudness over time. region = { from, to } plays only the loud part of the file, so a sound starts
-- the moment it is played and stops when its sound is done (no silent lead-in, no long tail). Quiet files got more volume.
-- Removed as unused: Jump, Pickup (it doubled the tuft pop), and the four background music tracks (no music outside the opening cutscene).
local SoundIds = {
	UIClick   = { id = "rbxassetid://88442833509532", volume = 0.5, group = "UI", minGap = 0.06 },   -- ui-simple-button-click
	UIHover   = { id = "rbxassetid://139719503904449", volume = 0.25, group = "UI", minGap = 0.08 },  -- UI_3_Clicks_02_Hover
	UIOpen    = { id = "rbxassetid://133820081532712", volume = 0.45, group = "UI" },                -- swoosh-sound for UI
	UIClose   = { id = "rbxassetid://107710687218353", volume = 0.4, group = "UI" },                 -- swoosh UI sound
	Coin      = { id = "rbxassetid://1169806635", volume = 0.5, group = "SFX", pitchVar = 0.03, region = { 0, 0.95 } },     -- Coin Collect 2
	Pop       = { id = "rbxassetid://109359226723492", volume = 0.5, group = "SFX", region = { 0.03, 0.4 } },               -- cartoon bubble pop
	LevelUp   = { id = "rbxassetid://112485797063762", volume = 0.9, group = "UI", pitchVar = 0, region = { 0, 1.0 } },     -- UI - Level Up
	Upgrade   = { id = "rbxassetid://134821092416328", volume = 0.7, group = "UI", pitchVar = 0, region = { 0, 0.95 } },    -- Rewards Level Up
	Purchase  = { id = "rbxassetid://134810204798705", volume = 0.7, group = "UI", pitchVar = 0, region = { 0.1, 1.3 } },   -- Cash Register
	Error     = { id = "rbxassetid://91501650514390", volume = 0.4, group = "UI", pitchVar = 0 },   -- Error Buzz
	ChestOpen = { id = "rbxassetid://116841971399984", volume = 0.7, group = "SFX", region = { 0.08, 1.3 } },               -- Chest opening
	-- the old "Victory Fanfare" was a 170-second music track: this is a real 2-second sting
	Fanfare   = { id = "rbxassetid://9047103106", volume = 0.6, group = "UI", pitchVar = 0, region = { 0.08, 2.6 } },      -- All It Takes Sting 2 (APM)
	Milestone = { id = "rbxassetid://3454671965", volume = 0.9, group = "UI", pitchVar = 0, region = { 0.06, 3.5 } },      -- Badge Fanfare
	Notify    = { id = "rbxassetid://104000340117740", volume = 0.5, group = "UI", region = { 0.06, 1.0 } },                -- Notification Chime
	Bonk      = { id = "rbxassetid://3765689841", volume = 0.6, group = "SFX", region = { 0.03, 0.6 } },                    -- Cartoon Bonk
	-- the scissors file is 2.4 seconds of many snips: only the first snip plays, so fast cuts stay crisp
	Snip      = { id = "rbxassetid://3739765463", volume = 0.6, group = "SFX", pitchVar = 0, minGap = 0.03, region = { 0.03, 0.16 } },
	Poof      = { id = "rbxassetid://109359226723492", volume = 0.35, group = "SFX", pitchVar = 0.02, minGap = 0.03, region = { 0.03, 0.4 } }, -- pitch steps with the combo
	Baa       = { id = "rbxassetid://97263108343290", volume = 0.5, group = "SFX", pitchVar = 0.06, minGap = 0.5, region = { 0.16, 1.1 } },
	BaaSparkle = { id = "rbxassetid://97263108343290", volume = 0.6, group = "SFX", pitchVar = 0.03, minGap = 0.5, region = { 0.16, 1.1 } },
	Chime     = { id = "rbxassetid://18448089848", volume = 0.8, group = "SFX", pitchVar = 0, region = { 0.1, 1.1 } },      -- Success Ding
	Buzz      = { id = "rbxassetid://86804523688901", volume = 0.25, group = "SFX", pitchVar = 0, region = { 0.6, 6.0 } },  -- hair clippers, looped from the steady part
	Squish    = { id = "rbxassetid://87295773843957", volume = 0.8, group = "SFX" },                -- the press
	GateCreak = { id = "rbxassetid://9120829698", volume = 0.7, group = "SFX", pitchVar = 0, region = { 0.6, 3.0 } },      -- Wood Creak 2
	Sting     = { id = "rbxassetid://1848281810", volume = 0.7, group = "UI", pitchVar = 0, region = { 0, 3.2 } },         -- Everything Works Out - Tag2
	Firework  = { id = "rbxassetid://83996729056576", volume = 0.45, group = "SFX", pitchVar = 0.05, minGap = 0.12, region = { 0.02, 0.9 } },
	-- owner, 2026-11-09: ram hits, the knockout, the Mega Ram, the opening cutscene
	Hit       = { id = "rbxassetid://116309305821243", volume = 0.7, group = "SFX", pitchVar = 0.04, region = { 0, 0.33 } }, -- Pan Hit
	Dizzy     = { id = "rbxassetid://109389910214427", volume = 0.5, group = "SFX", pitchVar = 0, region = { 0.04, 1.15 } }, -- Cartoon Dizzy
	Heartbeat = { id = "rbxassetid://176554627", volume = 0.6, group = "SFX", pitchVar = 0 },        -- Slow Heartbeat, made to loop
	Tick      = { id = "rbxassetid://134410911353980", volume = 0.8, group = "UI", pitchVar = 0 },    -- clock tick, the knockout countdown
	Lose      = { id = "rbxassetid://190705984", volume = 0.6, group = "UI", pitchVar = 0, region = { 0.12, 3.5 } },       -- Sad Trombone, run lost
	Rumble    = { id = "rbxassetid://9113222322", volume = 0.9, group = "SFX", pitchVar = 0, region = { 0.15, 3.8 } },     -- Avalanche Rumble 8
	Warn      = { id = "rbxassetid://9113634896", volume = 0.9, group = "SFX", region = { 0.04, 0.4 } },                    -- bull snort: a ram is about to charge
	Charge    = { id = "rbxassetid://9126229267", volume = 0.6, group = "SFX", region = { 0.04, 0.5 } },                    -- fast whoosh: the charge
	Talk      = { id = "rbxassetid://139719503904449", volume = 0.25, group = "UI", pitchVar = 0.05, minGap = 0.05 },      -- cutscene voice blip
	MusicStory = { id = "rbxassetid://1839412328", volume = 0.3, group = "Music" },                  -- Morning Light, the opening cutscene only
}
return SoundIds
