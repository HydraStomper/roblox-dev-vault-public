--!strict
-- Sounds: every sound the game plays, by name. All are free Roblox library sounds licensed for any experience
-- (Pro Sound Effects, APM Music, DistroKid), picked from their descriptions: the owner should listen and swap any.
-- Click, Hit and Victory come from the vault's verified starter set (Sound Library note).
-- volume 0..1; pitch is a playback speed (1 = as recorded); loop for music; group "SFX" (default) | "UI" | "Music".
export type Sound = { id: number, volume: number, pitch: number?, loop: boolean?, group: string? }

local Sounds: { [string]: Sound } = {
	-- fighting
	Swing = { id = 9120728815, volume = 0.5, pitch = 1.15 }, -- Whoosh Heavy Punches 1
	HeavySwing = { id = 9120629501, volume = 0.6, pitch = 0.9 }, -- Web Whoosh Fast Heavy Swooshes 1
	Hit = { id = 3765689841, volume = 0.6 }, -- Cartoon Bonk (vault: soft, kid-friendly hit)
	Block = { id = 9119747120, volume = 0.55 }, -- Sword Impact 102 (metal)
	Knockout = { id = 9113480915, volume = 0.8 }, -- Body Fall Thud 2
	-- (2026-11-20) a second layer on every hit, by weapon: blades ring, blunt weapons thud, big weapons clang
	HitBlade = { id = 9116689868, volume = 0.3, pitch = 1.3 }, -- Metal Impacts 1 (Pro Sound Effects)
	HitBlunt = { id = 9113502506, volume = 0.5 }, -- Body Hits 8 (Pro Sound Effects)
	HitHeavy = { id = 9113224751, volume = 0.38, pitch = 1.1 }, -- Axe Clang Twice 1 (Pro Sound Effects)
	Thunk = { id = 9120951616, volume = 0.5, pitch = 1.25 }, -- Wood Pound Dirt 21: a thrown weapon sticks in
	-- ranged
	BowShot = { id = 9113166206, volume = 0.55 }, -- Arrow Out Whooshing Pass By 1
	CrossbowShot = { id = 9114001369, volume = 0.55 }, -- Crossbow Fire 12
	CrossbowReload = { id = 9114004212, volume = 0.45 }, -- Crossbow Movement Latches 8
	Throw = { id = 9125620110, volume = 0.45, pitch = 1.3 }, -- Knife Swoosh Throw Into Air 1
	ShotHit = { id = 9113999366, volume = 0.55 }, -- Crossbow Bolts Impact 30
	-- loot
	CrateOpen = { id = 9120873789, volume = 0.7 }, -- Wooden Chest Open Close Cedar Box 9
	Pickup = { id = 9126073001, volume = 0.45 }, -- Synth Sparkle Tone Ding 4
	Potion = { id = 9114171855, volume = 0.7 }, -- Drinking Gulping 2
	Bandage = { id = 9113824230, volume = 0.7 }, -- Cloth Movement 24
	Heal = { id = 9116394545, volume = 0.35 }, -- Magic Glows Soft Chiming Hits 1
	-- match
	Tick = { id = 9113649171, volume = 0.45, group = "UI" }, -- Button Click And Ring 1 (countdown 5..1)
	Go = { id = 9126072453, volume = 0.6, group = "UI" }, -- Synth Sparkle Tone Bell Burst 7
	ZoneBell = { id = 9113421646, volume = 0.55, group = "UI" }, -- Bell Rings 1
	SupplyIncoming = { id = 9116394876, volume = 0.6, group = "UI" }, -- Magic Glows Soft Chiming Hits 2
	SupplyLanded = { id = 9120871244, volume = 0.7 }, -- Wood Drop Log Fall 2
	Victory = { id = 110616737058623, volume = 0.7, group = "UI" }, -- Victory Fanfare (vault)
	Click = { id = 88442833509532, volume = 0.5, group = "UI" }, -- ui-simple-button-click (vault)
	-- rewards (2026-11-20): crates, daily rewards, spins, titles
	ReelTick = { id = 88442833509532, volume = 0.3, pitch = 1.7, group = "UI" }, -- each card passing the line
	Coins = { id = 9113849583, volume = 0.55, group = "UI" }, -- Coin Throws 2 (Pro Sound Effects)
	RewardSmall = { id = 1839881844, volume = 0.5, group = "UI" }, -- Spinning Around (b) (APM Music)
	RewardBig = { id = 1840076509, volume = 0.55, group = "UI" }, -- Through the Roof (sting) (APM Music)
	RewardEpic = { id = 9047103106, volume = 0.6, group = "UI" }, -- All It Takes Sting 2 (APM Music)
	Unlock = { id = 1839881844, volume = 0.45, pitch = 1.1, group = "UI" }, -- new title / unlock
	-- music (the vault's Audio note: about 0.25 to 0.4)
	-- lobby tracks are NOT looped: SoundController rotates them at random when one ends (add new ones to its LOBBY_TRACKS)
	MusicLobby = { id = 113411916157536, volume = 0.3, group = "Music" }, -- "Adventure Through Kingdoms"
	MusicLobby2 = { id = 1836102253, volume = 0.3, group = "Music" }, -- "Medieval Fantasy Cartoon Sad" (APM Music)
	MusicMatch = { id = 71495926976770, volume = 0.25, loop = true, group = "Music" }, -- "Battle for the Crown"
}

return Sounds
