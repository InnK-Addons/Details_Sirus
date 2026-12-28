do
	local _detalhes = _G._detalhes

	_detalhes.PotionList = {}

	--import potion list from the framework
	for spellID, _ in pairs(DetailsFramework.PotionIDs) do
		_detalhes.PotionList[spellID] = true
	end

	_detalhes.SpecSpellList = { --~spec
		-- Brewmaster Monk
		[121253] = 268, -- Keg Smash
		[115181] = 268, -- Breath of Fire
		[123725] = 268, -- Breath of Fire (periodic)
		[115295] = 268, -- Guard
		[115308] = 268, -- Elusive Brew
		[119582] = 268, -- Purifying Brew
		[115213] = 268, -- Avert Harm
		[115315] = 268, -- Summon Black Ox Statue

		-- Mistweaver Monk
		[115175] = 270, -- Soothing Mist
		[115151] = 270, -- Renewing Mist
		[119611] = 270, -- Renewing Mist (periodic)
		[124682] = 270, -- Enveloping Mist
		[132120] = 270, -- Enveloping Mist (periodic)
		[115294] = 270, -- Mana Tea
		[116670] = 270, -- Uplift
		[116849] = 270, -- Life Cocoon
		[115310] = 270, -- Revival
		[115313] = 270, -- Summon Jade Serpent Statue
		[116680] = 270, -- Thunder Focus Tea
		[116694] = 270, -- Surging Mist

		-- Windwalker Monk
		[107428] = 269, -- Rising Sun Kick
		[113656] = 269, -- Fists of Fury
		[117418] = 269, -- Fists of Fury (damage)
		[101545] = 269, -- Flying Serpent Kick
		[115288] = 269, -- Energizing Brew
		[116740] = 269, -- Tigereye Brew
		[122470] = 269, -- Touch of Karma
		[137639] = 269, -- Storm, Earth, and Fire

		-- Unholy Death Knight:
		[49206] = 252, -- Summon Gargoyle
		-- [51099] = 252, -- Dark Transformation, Rank 1
		[63560] = 252, -- Dark Transformation, Rank 2
		-- [51161] = 252, -- Dark Transformation, Rank 3
		[48965] = 252, -- Shadow Infusion, Rank 1
		[49571] = 252, -- Shadow Infusion, Rank 2
		[49572] = 252, -- Shadow Infusion, Rank 3
		[55090] = 252, -- Scourge Strike, Rank 1
		[55265] = 252, -- Scourge Strike, Rank 2
		[55270] = 252, -- Scourge Strike, Rank 3
		[55271] = 252, -- Scourge Strike, Rank 4
		-- [46584] = 252, -- Raise Dead
		[51099] = 252, -- Ebon Plaguebringer, Rank 1
		[51160] = 252, -- Ebon Plaguebringer, Rank 2
		[51161] = 252, -- Ebon Plaguebringer, Rank 3
		-- [49895] = 252, -- Death Coil

		-- Frost Death Knight:
		[51271] = 251, -- Pillar of Frost
		[51425] = 251, -- Obliterate, Rank 4
		[66974] = 251, -- Obliterate Off-Hand, Rank 4
		[55268] = 251, -- Frost Strike, Rank 6
		[66962] = 251, -- Frost Strike Off-Hand, Rank 6
		[51411] = 251, -- Howling Blast, Rank 4

		-- Blood Death Knight:
		[55233] = 250, -- Vampiric Blood
		[49028] = 250, -- Dancing Rune Weapon
		-- [48982] = 250, -- Rune Tap
		[56222] = 250, -- Dark Command
		[51429] = 250, -- Blood Boil, Rank 5
		[308113] = 250, -- Blood Boil, Rank 5

		-- Balance Druid:
		[53201] = 102, -- Starfall, Rank 4
		[48465] = 102, -- Starfire, Rank 10
		[48468] = 102, -- Insect Swarm, Rank 7

		[24858] = 102, -- so va
		[50516] = 102,  -- TaiFuN

		-- Feral Druid:
		[49802] = 103, -- Maim, Rank 2
		[16975] = 103, -- Predatory Swiftness, Rank 3
		[52610] = 103, -- Savage Roar
		[50213] = 103, -- Tiger's Fury, Rank 6
		[48574] = 103, -- Rake, Rank 7
		[49800] = 103, -- Rip, Rank 10

		-- Guardian Druid:
		[48568] = 104, -- Lacerate, Rank 3
		[48480] = 104, -- Maul, Rank 10
		[62606] = 104, -- Savage Defense

		-- Restoration Druid:
		-- [48447] = 105, -- Tranquility, Rank 7
		[48451] = 105, -- Lifebloom, Rank 3
		[53251] = 105, -- Wild Growth, Rank 4
		[18562] = 105, -- Swiftmend

		-- Beast Mastery Hunter:
		[19574] = 253, -- Bestial Wrath
		[53257] = 253, -- Cobra Strikes
		[310833]= 253, --t5 bm

		-- Marksmanship Hunter:
		[3045] = 254, -- Rapid Fire
		-- [53209] = 254, -- himera
		[53209] = 254, -- Chimera Shot
		[19506] = 254, -- Trueshot Aura

		-- Survival Hunter:
		[63672] = 255, -- Black Arrow Rank 6
		[60053] = 255, -- Explosive Shot Rank 4
		-- Arcane Mage:
		-- [12042] = 62, -- Arcane Power
		[31589] = 62, -- Slow
		[42846] = 62, -- Arcane Missiles, Rank 13
		[42921] = 62, -- Arcane Explosion, Rank 10
		[44781] = 62, -- Arcane Barrage, Rank 3
		[42897] = 62, -- Arcane Blast, Rank 4

		-- Fire Mage:
		[55360] = 63, -- Living Bomb, Rank 3
		[42950] = 63, -- Dragon's Breath, Rank 6
		[42926] = 63, -- Flamestrike, Rank 9
		-- [42859] = 63, -- Scorch, Rank 11
		-- [42833] = 63, -- Fireball, Rank 16
		[42891] = 63, -- Pyroblast, Rank 12

		-- Frost Mage:
		[42914] = 64, -- Ice Lance, Rank 3
		-- [42842] = 64, -- Frostbolt, Rank 16
		[47610]	= 64, -- Frostfire Bolt, Rank 2
		[44572] = 64, -- Deep Freeze

			-- Holy Paladin:
		-- [31821] = 65, -- Devotion Aura
		[53563] = 65, -- Beacon of Light
		-- [48817] = 65, -- Denounce, Rank 5
		[48825] = 65, -- Holy Shock, Rank 7
		-- [20216] = 65, -- 
		[20216] = 65, -- 31842

		-- Protection Paladin:
		[48952] = 66, -- Shield of heaven
		-- [61411] = 66, -- Shield of the Righteous, Rank 2
		[48827] = 66, -- Avenger's Shield, Rank 5
		[53595] = 66, -- molot pravedn
		[20911] = 66, -- buff proto

		-- Retribution Paladin:
		[35395] = 70, -- udar
		[53385] = 70, -- Divine Storm
		[20066] = 70, -- pokauanie

		-- Discipline Priest:
		[10060] = 256, -- Power Infusion
		[33206] = 256, -- Pain Suppression
		[52985] = 256, -- Penance, Rank 4
		[53007] = 256, -- ispoved
		[308143] = 256, -- Rank 15 shild word t5
		[47753] = 256, -- Divine Aegis (Priest) Rank 3


		-- Holy Priest:
		[48089] = 257, -- Circle of Healing, Rank 7
		[724] = 257, -- Circle of Healing, Rank 7
		[48072] = 257, -- Prayer of Healing, Rank 7
		[47788] = 257, -- Guardian Spirit

		-- Shadow Priest:
		[15286] = 258, -- Vampiric Embrace
		[47585] = 258, -- tuchka
		[15473] = 258, -- forma
		-- [48158] = 258, -- Shadow Word: Death, Rank 4
		[48160] = 258, -- Vampiric Touch, Rank 5
		[48127] = 258, -- Mind Blast, Rank 13
		[48156] = 258, -- Mind Flay, Rank 9

		-- Assassination Rogue:
		[32645] = 259, -- Envenom
		[1329] = 259, -- Mutilate
		[5374] = 259, -- Mutilate
		[27576] = 259, -- Mutilate Off-Hand
		[51662] = 259, -- jajda kill


		-- Outlaw Rogue:
		[51690] = 260, -- chereda
		[13750] = 260, -- vibros
		[13877] = 260, -- shkval

		-- Subtlety Rogue:
		[51713] = 261, -- shadowdance
		[36554] = 261, -- шаг сквозь тень

		-- Elemental Shaman:
		-- [61882] = 262, -- Earthquake
		[60188] = 262, -- Elemental Fury
		[320465] = 262, -- t4 spell
		[59159] = 262, -- Thunderstorm, Rank 4
		[16166] = 262, -- pokorenye
		[30706] = 262, -- totem
		-- [57522] = 262, -- totem elems
		[309231] = 262, -- Earthquake
		[308000] = 262,
		[308001] = 262,
		[308002] = 262,-- yeee 5 stones
		[308003] = 262,
		[308004] = 262,
		-- [8042] = 262, -- Earth Shock

		-- Enhancement Shaman:
		-- [77223] = 263, -- Mastery: Enhanced Elements
		[51533] = 263, -- Feral Spirit
		[25504] = 263, -- Windfury
		[17364] = 263, -- Stormstrike
		[60103] = 263, -- Lava Lash
		-- [30812] = 263, -- Mental Quickness, Rank 1
		[30823] = 263, -- lomai menya esli smo

		-- Restoration Shaman:
		[51566] = 264, -- Tidal Waves, Rank 5
		-- [55459] = 264, -- Chain Heal, Rank 7
		-- [16196] = 264, -- Resurgence
		[61301] = 264, -- Riptide, Rank 4
		[49284] = 264, -- schit zemli
		[51886] = 264, -- очищение духа
		[55198] = 264, -- приливные волны


		-- Affliction :
		[48181] = 265, -- Haunt
		[980] = 265, -- Agony
		[27243] = 265, -- Seed of Corruption
		[30108] = 265, -- Unstable Affliction
		[308044] = 265,			-- Саван смерти - 308044

		-- Demonology Warlock:
		[30146] = 266, -- Summon Felguard
		[47241] = 266, -- Metamorphosis
		[47240] = 266, -- Demonic Pact, Rank 5
		[47825] = 266, -- Soul Fire, Rank 6
		-- [30146] = 266, -- Summon Felguard
		[59762] = 266, -- meta
		--[1949] = 266, -- Hellfire --removed from the game
		--[6353] = 266, -- Soul Fire --destruction talent
		[308051] = 266,	-- Копьё тёмного пламени - 308051
		[308055] = 266,	-- Пожирающее пламя - 308055
		[308056] = 266,	-- Проклятие хаоса - 308056
		[308054] = 266,	-- Разложение  - 308054
		[308053] = 266,	-- Сожжение души - 308053
		[308059] = 266,	-- Яросный инфернал - 308059

		-- Destruction Warlock:
		[59172] = 267, -- Chaos Bolt, Rank 4
		[17877] = 267, -- Shadowburn
		[5740] = 267, -- Rain of Fire
		[348] = 267, -- Immolate
		[17962] = 267, -- Conflagrate
		[29722] = 267, -- Incinerate
		[309235] = 267, -- t5

		-- Arms Warrior:
		[47486] = 71, -- mortal
		[46924] = 71, -- vihr
		[7384] = 71, -- over
		[47465] = 71, -- rend
		[12328] = 71, -- razm ud

		-- Fury Warrior:
		[12950] = 72, -- Meat Cleaver
		[12323] = 72, -- Piercing Howl
		[23881] = 72, -- Bloodthirst
		--[23588] = 72, -- Crazed Berserker --removed from the game
		--[46917] = 72, -- Titan's Grip --removed from the game

		-- Protection Warrior:
		[871] = 73, -- Shield Wall
		[12975] = 73, -- Last Stand
		[20243] = 73, -- Devastate
		[2565] = 73, -- Shield Block
		[23922] = 73, -- Shield Slam
		[46953] = 73, -- Sword and Board

		[46968] = 73, -- slam!
		[50720] = 73, -- bdilka
		[47498] = 73, -- sokrush
		[12809] = 73, -- stun
		-- [7386]	=73, -- sunder

		--[29144] = 73, -- Unwavering Sentinel --removed from the game
		[6343] = 73, -- Thunder Clap
		--[71] = 73, -- Defensive Stance --removed from the game

	}

	_detalhes.SpecIDToClass = {
		[268] = "MONK", -- Brewmaster
		[270] = "MONK", -- Mistweaver
		[269] = "MONK", -- Windwalker

		[252] = "DEATHKNIGHT", -- Unholy Death Knight
		[251] = "DEATHKNIGHT", -- Frost Death Knight
		[250] = "DEATHKNIGHT", -- Blood Death Knight

		[102] = "DRUID", -- Balance Druid
		[103] = "DRUID", -- Feral Druid
		[104] = "DRUID", -- Guardian Druid
		[105] = "DRUID", -- Restoration Druid

		[253] = "HUNTER", -- Beast Mastery Hunter
		[254] = "HUNTER", -- Marksmanship Hunter
		[255] = "HUNTER", -- Survival Hunter

		[62] = "MAGE", -- Arcane Mage
		[63] = "MAGE", -- Fire Mage
		[64] = "MAGE", -- Frost Mage

		[65] = "PALADIN", -- Holy Paladin
		[66] = "PALADIN", -- Protection Paladin
		[70] = "PALADIN", -- Retribution Paladin

		[256] = "PRIEST", -- Discipline Priest
		[257] = "PRIEST", -- Holy Priest
		[258] = "PRIEST", -- Shadow Priest

		[259] = "ROGUE", -- Assassination Rogue
		[260] = "ROGUE", -- Outlaw Rogue
		[261] = "ROGUE", -- Subtlety Rogue

		[262] = "SHAMAN", -- Elemental Shaman
		[263] = "SHAMAN", -- Enhancement Shaman
		[264] = "SHAMAN", -- Restoration Shaman

		[265] = "WARLOCK", -- Affliction Warlock
		[266] = "WARLOCK", -- Demonology Warlock
		[267] = "WARLOCK", -- Destruction Warlock

		[71] = "WARRIOR", -- Arms Warrior
		[72] = "WARRIOR", -- Fury Warrior
		[73] = "WARRIOR", -- Protection Warrior
	}

	_detalhes.ClassSpellList = {
		[100780] = "MONK", -- Jab
		[108557] = "MONK", -- Jab (weapon variant)
		[115687] = "MONK", -- Jab (weapon variant)
		[115693] = "MONK", -- Jab (weapon variant)
		[115695] = "MONK", -- Jab (weapon variant)
		[115698] = "MONK", -- Jab (weapon variant)
		[100784] = "MONK", -- Blackout Kick
		[100787] = "MONK", -- Tiger Palm
		[101546] = "MONK", -- Spinning Crane Kick
		[101643] = "MONK", -- Transcendence
		[109132] = "MONK", -- Roll
		[115008] = "MONK", -- Chi Torpedo
		[115072] = "MONK", -- Expel Harm
		[115078] = "MONK", -- Paralysis
		[115080] = "MONK", -- Touch of Death
		[115098] = "MONK", -- Chi Wave
		[115176] = "MONK", -- Zen Meditation
		[115203] = "MONK", -- Fortifying Brew
		[115399] = "MONK", -- Chi Brew
		[115450] = "MONK", -- Detox
		[115460] = "MONK", -- Healing Sphere
		[115546] = "MONK", -- Provoke
		[115921] = "MONK", -- Legacy of the Emperor
		[116095] = "MONK", -- Disable
		[116705] = "MONK", -- Spear Hand Strike
		[116841] = "MONK", -- Tiger's Lust
		[116844] = "MONK", -- Ring of Peace
		[116847] = "MONK", -- Rushing Jade Wind
		[117368] = "MONK", -- Grapple Weapon
		[117952] = "MONK", -- Crackling Jade Lightning
		[119381] = "MONK", -- Leg Sweep
		[119392] = "MONK", -- Charging Ox Wave
		[119996] = "MONK", -- Transcendence: Transfer
		[122278] = "MONK", -- Dampen Harm
		[122783] = "MONK", -- Diffuse Magic
		[123904] = "MONK", -- Invoke Xuen, the White Tiger
		[123986] = "MONK", -- Chi Burst
		[124081] = "MONK", -- Zen Sphere

		--t5 absorb
		-- t5 pal
		[307921] = "PALADIN", --pal absorb t5
		-- t5 dk
		[308136] = "DEATHKNIGHT", -- bdk
		[308125] = "DEATHKNIGHT", -- Death Knight, Ice Armor, T5
		--t5 war
		[310210] = "WARRIOR", -- t5 war absorb

		-- [307921] = "PALADIN", --pal absorb t5
	--death knight
		[3714]	= "DEATHKNIGHT", -- Path of Frost
		[42650]	= "DEATHKNIGHT", -- Army of the Dead
		[43265]	= "DEATHKNIGHT", -- Death and Decay
		[45462]	= "DEATHKNIGHT", -- Plague Strike
		[45470]	= "DEATHKNIGHT", -- Death Strike(heal)
		[45477]	= "DEATHKNIGHT", -- Icy Touch
		[45524]	= "DEATHKNIGHT", -- Chains of Ice
		[45529]	= "DEATHKNIGHT", -- Blood Tap
		[45902]	= "DEATHKNIGHT", -- Blood Strike
		[47528]	= "DEATHKNIGHT", -- Mind Freeze
		[47541]	= "DEATHKNIGHT", -- Death Coil
		[47568]	= "DEATHKNIGHT", -- Empower Rune Weapon
		[47632]	= "DEATHKNIGHT", -- death coil
		[48263]	= "DEATHKNIGHT", -- Blood Presence
		[48265]	= "DEATHKNIGHT", -- Unholy Presence
		[48266]	= "DEATHKNIGHT", -- Frost Presence
		[48707]	= "DEATHKNIGHT", -- Anti-Magic Shell(heal)
		[48721]	= "DEATHKNIGHT", -- Blood Boil
		[48743]	= "DEATHKNIGHT", -- Death Pact
		[48792]	= "DEATHKNIGHT", -- Icebound Fortitude
		[48982]	= "DEATHKNIGHT", -- rune tap
		[49016]	= "DEATHKNIGHT", -- Unholy Frenzy
		[49020]	= "DEATHKNIGHT", -- obliterate
		[49028]	= "DEATHKNIGHT", -- Dancing Rune Weapon
		[49039]	= "DEATHKNIGHT", -- Lichborne
		[49143]	= "DEATHKNIGHT", -- frost strike
		[49184]	= "DEATHKNIGHT", -- howling blast
		[49206]	= "DEATHKNIGHT", -- Summon Gargoyle
		[49222]	= "DEATHKNIGHT", -- Bone Shield
		[49576]	= "DEATHKNIGHT", -- Death Grip
		[49998]	= "DEATHKNIGHT", -- death strike
		[50401]	= "DEATHKNIGHT", -- "Razorice"
		[50842]	= "DEATHKNIGHT", -- Pestilence
		[50977]	= "DEATHKNIGHT", -- Death Gate
		[51271]	= "DEATHKNIGHT", -- Pillar of Frost
		[52212]	= "DEATHKNIGHT", -- "Death and Decay"
		[53365]	= "DEATHKNIGHT", -- Unholy Strength(heal)
		[55050]	= "DEATHKNIGHT", -- Heart Strike
		[55078]	= "DEATHKNIGHT", -- blood plague
		[55090]	= "DEATHKNIGHT", -- scourge strike
		[55095]	= "DEATHKNIGHT", -- frost fever
		[55233]	= "DEATHKNIGHT", -- Vampiric Blood
		[56222]	= "DEATHKNIGHT", -- Dark Command
		[56815]	= "DEATHKNIGHT", -- Rune Strike
		[57330]	= "DEATHKNIGHT", -- Horn of Winter
		[61999]	= "DEATHKNIGHT", -- Raise Ally
		[63560]	= "DEATHKNIGHT", -- Dark Transformation
		[66196]	= "DEATHKNIGHT", -- "Frost Strike Off-Hand"
		[66198]	= "DEATHKNIGHT", -- "Obliterate Off-Hand"
		[66216]	= "DEATHKNIGHT", -- "Plague Strike Off-Hand"



	--druid
		[768]	= "DRUID", -- Cat Form
		[770]	= "DRUID", -- Faerie Fire
		[774]	= "DRUID", -- rejuvenation
		[779]	= "DRUID", -- Swipe
		[1079]	= "DRUID", -- rip
		[1126]	= "DRUID", -- Mark of the Wild
		[1822]	= "DRUID", -- rake
		[1850]	= "DRUID", -- Dash
		[2908]	= "DRUID", -- Soothe
		[2912]	= "DRUID", -- starfire
		[5176]	= "DRUID", -- wrath
		[5185]	= "DRUID", -- healing touch
		[5211]	= "DRUID", -- Mighty Bash
		[5215]	= "DRUID", -- Prowl
		[5217]	= "DRUID", -- tiger's fury(energy gain)
		[5221]	= "DRUID", -- shred
		[5225]	= "DRUID", -- Track Humanoids
		[5229]	= "DRUID", -- Enrage
		[6785]	= "DRUID", -- Ravage
		[6795]	= "DRUID", -- Growl
		[6807]	= "DRUID", -- Maul
		[8921]	= "DRUID", -- moonfire
		[8936]	= "DRUID", -- regrowth
		[9005]	= "DRUID", -- Pounce
		[16689]	= "DRUID", -- Nature's Grasp
		[16914]	= "DRUID", -- Hurricane
		[16953]	= "DRUID", -- Primal Fury
		[16959]	= "DRUID", -- primal fury(energy gain)
		[16979]	= "DRUID", -- Wild Charge
		[17057]	= "DRUID", -- bear form(energy gain)
		[18562]	= "DRUID", -- Swiftmend
		[20484]	= "DRUID", -- "Rebirth"
		[22568]	= "DRUID", -- Ferocious Bite
		[22570]	= "DRUID", -- Maim
		[22812]	= "DRUID", -- Barkskin
		[22842]	= "DRUID", -- Frenzied Regeneration
		[24858]	= "DRUID", -- Moonkin Form
		[29166]	= "DRUID", -- innervate
		[33745]	= "DRUID", -- Lacerate
		[33763]	= "DRUID", -- Lifebloom
		[33778]	= "DRUID", -- lifebloom
		[33831]	= "DRUID", -- Force of Nature
		[33876]	= "DRUID", -- mangle
		[33878]	= "DRUID", -- mangle(energy gain)
		[33878]	= "DRUID", -- mangle(energy)
		[33891]	= "DRUID", -- Incarnation: Tree of Life
		[33917]	= "DRUID", -- "Mangle"
		[42231]	= "DRUID", -- "Hurricane"
		[44203]	= "DRUID", -- tranquility
		[48438]	= "DRUID", -- wild growth
		[48503]	= "DRUID", -- living seed
		[48505]	= "DRUID", -- Starfall
		[49376]	= "DRUID", -- Wild Charge
		[50288]	= "DRUID", -- "Starfall"
		[50334]	= "DRUID", -- Berserk
		[50464]	= "DRUID", -- nourish
		[52610]	= "DRUID", -- Savage Roar
		[61336]	= "DRUID", -- Survival Instincts
		[61391]	= "DRUID", -- Typhoon
		[62078]	= "DRUID", -- Swipe
		[62606]	= "DRUID", -- Savage Defense
		[68285]	= "DRUID", -- leader of the pack(mana)

	--hunter
		[781]	= "HUNTER", -- Disengage
		[883]	= "HUNTER", -- Call Pet 1
		[1130]	= "HUNTER", --'s Mark
		[1543]	= "HUNTER", -- Flare HUNTER
		[1978]	= "HUNTER", -- Serpent Sting
		[2641]	= "HUNTER", -- Dismiss Pet
		[2643]	= "HUNTER", -- Multi-Shot
		[3044]	= "HUNTER", --arcane shot
		[3045]	= "HUNTER", -- Rapid Fire
		[3674]	= "HUNTER", -- Black Arrow
		[5116]	= "HUNTER", -- Concussive Shot
		[5118]	= "HUNTER", -- Aspect of the Cheetah
		[13159]	= "HUNTER", -- Aspect of the Pack
		[13165]	= "HUNTER", -- Aspect of the Hawk HUNTER
		[13812]	= "HUNTER", -- "Explosive Trap"
		[13813]	= "HUNTER", -- "Explosive Trap"
		[19263]	= "HUNTER", -- Deterrence
		[19386]	= "HUNTER", -- Wyvern Sting
		[19434]	= "HUNTER", -- Aimed Shot
		[19503]	= "HUNTER", -- Scatter Shot HUNTER
		[19574]	= "HUNTER", -- Bestial Wrath
		[19577]	= "HUNTER", -- Intimidation
		[19801]	= "HUNTER", -- Tranquilizing Shot
		[20736]	= "HUNTER", -- Distracting Shot HUNTER
		[34026]	= "HUNTER", -- Kill Command
		[34477]	= "HUNTER", -- Misdirection
		[34490]	= "HUNTER", -- Silencing Shot
		[51753]	= "HUNTER", -- Camouflage HUNTER
		[53209]	= "HUNTER", -- Chimera Shot
		[53271]	= "HUNTER", -- Master's Call HUNTER
		[53301]	= "HUNTER", -- explosive shot
		[53351]	= "HUNTER", -- kill shot
		[53353]	= "HUNTER", -- "Chimaera Shot"
		[56641]	= "HUNTER", -- Steady Shot
		[60192]	= "HUNTER", -- "Freezing Trap"

	-- Mage
		[44781]	= "MAGE", -- Arcane Barrage, Rank 3
		[42897]	= "MAGE", -- Arcane Blast, Rank 4
		[42995]	= "MAGE", -- Arcane Brilliance, Rank 7
		[42921]	= "MAGE", -- Arcane Explosion, Rank 10
		[42845]	= "MAGE", -- Arcane Missiles, Rank 13
		[12042]	= "MAGE", -- Arcane Power
		[1953]	= "MAGE", -- Blink
		[42938]	= "MAGE", -- Blizzard, Rank 9
		[11958]	= "MAGE", -- Cold Snap
		[11129]	= "MAGE", -- Combustion
		[42956]	= "MAGE", -- Conjure Refreshment, Rank 2
		[2139]	= "MAGE", -- Counterspell
		[61316]	= "MAGE", -- Dalaran Brilliance
		[44572]	= "MAGE", -- Deep Freeze
		[42950]	= "MAGE", -- Dragon's Breath, Rank 6
		[12051]	= "MAGE", -- Evocation
		[42873]	= "MAGE", -- Fire Blast, Rank 11
		[42833]	= "MAGE", -- Fireball, Rank 16
		[42926]	= "MAGE", -- Flamestrike, Rank 9
		[116]	= "MAGE", -- Frostbolt, Rank 1
		[42842]	= "MAGE", -- Frostbolt, Rank 16
		[47610]	= "MAGE", -- Frostfire Bolt, Rank 2
		[43008]	= "MAGE", -- Ice Armor, Rank 6
		[43039]	= "MAGE", -- Ice Barrier, Rank 8
		[45438]	= "MAGE", -- Ice Block
		[42914]	= "MAGE", -- Ice Lance, Rank 3
		[12472]	= "MAGE", -- Icy Veins
		[55360]	= "MAGE", -- Living Bomb, Rank 3
		[55362]	= "MAGE", -- Living Bomb, Rank 3
		[43020]	= "MAGE", -- Mana Shield, Rank 9
		[55342]	= "MAGE", -- Mirror Image
		[12043]	= "MAGE", -- Presence of Mind
		[42891]	= "MAGE", -- Pyroblast, Rank 12
		[42859]	= "MAGE", -- Scorch, Rank 11
		[30449]	= "MAGE", -- Spellsteal
		[31687]	= "MAGE", -- Summon Water Elemental

	-- Paladin
		-- [58597] = "PALADIN", -- holy shield
		[66235]	= "PALADIN", -- Ardent Defender
		[31852]	= "PALADIN", -- Ardent Defender, Rank 3
		[48827]	= "PALADIN", -- Avenger's Shield, Rank 5
		[31884]	= "PALADIN", -- Avenging Wrath
		[53563]	= "PALADIN", -- Beacon of Light
		[53652]	= "PALADIN", -- Beacon of Light
		[20217]	= "PALADIN", -- Blessing of Kings
		[48932]	= "PALADIN", -- Blessing of Might, Rank 10
		[4987] 	= "PALADIN", -- Cleanse
		[48819]	= "PALADIN", -- Consecration, Rank 8
		[35395]	= "PALADIN", -- Crusader Strike
		[31821]	= "PALADIN", -- Devotion Aura
		[31842]	= "PALADIN", -- Divine Favor
		[54428]	= "PALADIN", -- Divine Plea
		[642]	= "PALADIN", -- Divine Shield
		[63148]	= "PALADIN", -- Divine Shield, Rank 2
		[53385]	= "PALADIN", -- Divine Storm
		[54172]	= "PALADIN", -- Divine Storm
		[48801]	= "PALADIN", -- Exorcism, Rank 9
		[48785]	= "PALADIN", -- Flash of Light, Rank 9
		[48806]	= "PALADIN", -- Hammer of Wrath, Rank 6
		[53595]	= "PALADIN", -- Hammer of the Righteous
		[1044] 	= "PALADIN", -- Hand of Freedom
		[62124]	= "PALADIN", -- Hand of Reckoning
		[48782]	= "PALADIN", -- Holy Light, Rank 13
		[48821]	= "PALADIN", -- Holy Shock, Rank 7
		[48825]	= "PALADIN", -- Holy Shock, Rank 7
		[31803]	= "PALADIN", -- Holy Vengeance
		[48817]	= "PALADIN", -- Holy Wrath, Rank 5
		[20271]	= "PALADIN", -- Judgement of Light
		[633]	= "PALADIN", -- Lay on Hands
		[17233]	= "PALADIN", -- Lay on Hands
		[48950]	= "PALADIN", -- Redemption, Rank 7
		[25780]	= "PALADIN", -- Righteous Fury
		[48952]	= "PALADIN", -- Sacred Shield, Rank 6
		[20164]	= "PALADIN", -- Seal of Justice
		[20165]	= "PALADIN", -- Seal of Light
		[20167]	= "PALADIN", -- Seal of Light
		[20154]	= "PALADIN", -- Seal of Righteousness
		[31801]	= "PALADIN", -- Seal of Truth
		[42463]	= "PALADIN", -- Seal of Truth
		[61411]	= "PALADIN", -- Shield of the Righteous, Rank 2

	-- Priest
		[48120]	= "PRIEST", -- Binding Heal, Rank 3
		[48089]	= "PRIEST", -- Circle of Healing, Rank 7
		[48173]	= "PRIEST", -- Desperate Prayer, Rank 9
		[48300]	= "PRIEST", -- Devouring Plague, Rank 9
		[47585]	= "PRIEST", -- Dispersion
		[47753]	= "PRIEST", -- Divine Aegis
		[64843]	= "PRIEST", -- Divine Hymn
		[64844]	= "PRIEST", -- Divine Hymn
		[586]	= "PRIEST", -- Fade
		[48071]	= "PRIEST", -- Flash Heal, Rank 11
		[56160]	= "PRIEST", -- Glyph of Power Word: Shield
		[48063]	= "PRIEST", -- Greater Heal, Rank 9
		[47788]	= "PRIEST", -- Guardian Spirit
		[2053]	= "PRIEST", -- Heal, Rank 3
		[48135]	= "PRIEST", -- Holy Fire, Rank 11
		[48076]	= "PRIEST", -- Holy Nova, Rank 9
		[64901]	= "PRIEST", -- Hymn of Hope
		[64904]	= "PRIEST", -- Hymn of Hope
		[25431]	= "PRIEST", -- Inner Fire, Rank 7
		[1706]	= "PRIEST", -- Levitate
		[34650]	= "PRIEST", -- Mana Leech
		[32375]	= "PRIEST", -- Mass Dispel
		[48127]	= "PRIEST", -- Mind Blast, Rank 13
		[48156]	= "PRIEST", -- Mind Flay, Rank 9
		[53022]	= "PRIEST", -- Mind Sear, Rank 2
		[53023]	= "PRIEST", -- Mind Sear, Rank 2
		[33206]	= "PRIEST", -- Pain Suppression
		[52985]	= "PRIEST", -- Penance, Rank 4
		[53000]	= "PRIEST", -- Penance, Rank 4
		[10060]	= "PRIEST", -- Power Infusion
		[48162]	= "PRIEST", -- Power Word: Fortitude, Rank 4
		[48066]	= "PRIEST", -- Power Word: Shield, Rank 14
		[308143] = "PRIEST", -- Power Word: Shield, Rank 15
		[48072]	= "PRIEST", -- Prayer of Healing, Rank 7
		[33110]	= "PRIEST", -- Prayer of Mending
		[48113]	= "PRIEST", -- Prayer of Mending, Rank 3
		[10890]	= "PRIEST", -- Psychic Scream, Rank 4
		[48068]	= "PRIEST", -- Renew, Rank 14
		[48171]	= "PRIEST", -- Resurrection, Rank 7
		[48158]	= "PRIEST", -- Shadow Word: Death, Rank 4
		[48125]	= "PRIEST", -- Shadow Word: Pain, Rank 12
		[34433]	= "PRIEST", -- Shadowfiend
		[15473]	= "PRIEST", -- Shadowform
		[15487]	= "PRIEST", -- Silence
		[48123]	= "PRIEST", -- Smite, Rank 12
		[15286]	= "PRIEST", -- Vampiric Embrace
		[15290]	= "PRIEST", -- Vampiric Embrace
		[34919]	= "PRIEST", -- Vampiric Touch
		[48160]	= "PRIEST", -- Vampiric Touch, Rank 5

	-- Rogue
		[13750]	= "ROGUE", -- Adrenaline Rush
		[48691]	= "ROGUE", -- Ambush, Rank 10
		[48657]	= "ROGUE", -- Backstab, Rank 12
		[13877]	= "ROGUE", -- Blade Flurry
		[22482]	= "ROGUE", -- Blade Flurry
		[2094]	= "ROGUE", -- Blind
		[1833]	= "ROGUE", -- Cheap Shot
		[31224]	= "ROGUE", -- Cloak of Shadows
		[35546]	= "ROGUE", -- Combat Potency, Rank 3
		[35547]	= "ROGUE", -- Combat Potency, Rank 4
		[35548]	= "ROGUE", -- Combat Potency, Rank 5
		[3408]	= "ROGUE", -- Crippling Poison
		[2818]	= "ROGUE", -- Deadly Poison
		[2823]	= "ROGUE", -- Deadly Poison
		[57993]	= "ROGUE", -- Envenom, Rank 4
		[5277]	= "ROGUE", -- Evasion
		[48668]	= "ROGUE", -- Eviscerate, Rank 12
		[48669]	= "ROGUE", -- Expose Armor, Rank 7
		[51723]	= "ROGUE", -- Fan of Knives
		[48658]	= "ROGUE", -- Feint, Rank 7
		[51637]	= "ROGUE", -- Focused Attacks
		[11290]	= "ROGUE", -- Garrote, Rank 6
		[38764]	= "ROGUE", -- Gouge, Rank 6
		[48660]	= "ROGUE", -- Hemorrhage, Rank 5
		[8679]	= "ROGUE", -- Instant Poison
		[8680]	= "ROGUE", -- Instant Poison
		[1766]	= "ROGUE", -- Kick
		[8643]	= "ROGUE", -- Kidney Shot, Rank 2
		[51690]	= "ROGUE", -- Killing Spree
		[57841]	= "ROGUE", -- Killing Spree
		[57842]	= "ROGUE", -- Killing Spree
		[5761]	= "ROGUE", -- Mind-numbing Poison
		[48664]	= "ROGUE", -- Mutilate, Rank 6
		[48665]	= "ROGUE", -- Mutilate, Rank 6
		[48666]	= "ROGUE", -- Mutilate, Rank 6
		[14183]	= "ROGUE", -- Premeditation
		[14185]	= "ROGUE", -- Preparation
		[48672]	= "ROGUE", -- Rupture, Rank 9
		[51713]	= "ROGUE", -- Shadow Dance
		[36554]	= "ROGUE", -- Shadowstep
		[48638]	= "ROGUE", -- Sinister Strike, Rank 12
		[6774]	= "ROGUE", -- Slice and Dice, Rank 2
		[11305]	= "ROGUE", -- Sprint, Rank 3
		[1787]	= "ROGUE", -- Stealth, Rank 4
		[57934]	= "ROGUE", -- Tricks of the Trade

	-- Shaman
		[49277]	= "SHAMAN", -- Ancestral Spirit, Rank 7
		[16188]	= "SHAMAN", -- Ancestral Swiftness
		[2825]	= "SHAMAN", -- Bloodlust
		[55459]	= "SHAMAN", -- Chain Heal, Rank 7
		[49271]	= "SHAMAN", -- Chain Lightning, Rank 8
		[51886]	= "SHAMAN", -- Cleanse Spirit
		[2062]	= "SHAMAN", -- Earth Elemental Totem
		[49231]	= "SHAMAN", -- Earth Shock, Rank 10
		[51486]	= "SHAMAN", -- Earthgrab Totem, Rank 3
		[51994]	= "SHAMAN", -- Earthliving Weapon, Rank 6
		[52000]	= "SHAMAN", -- Earthliving, Rank 6
		[61882]	= "SHAMAN", -- Earthquake
		[16166]	= "SHAMAN", -- Elemental Mastery
		[51533]	= "SHAMAN", -- Feral Spirit
		[2894]	= "SHAMAN", -- Fire Elemental Totem
		[61654]	= "SHAMAN", -- Fire Nova, Rank 9
		[49233]	= "SHAMAN", -- Flame Shock, Rank 9
		[10444]	= "SHAMAN", -- Flametongue Attack
		[58790]	= "SHAMAN", -- Flametongue Weapon, Rank 10
		[49236]	= "SHAMAN", -- Frost Shock, Rank 7
		[58796]	= "SHAMAN", -- Frostbrand Weapon, Rank 9
		[2645]	= "SHAMAN", -- Ghost Wolf
		[55533]	= "SHAMAN", -- Glyph of Healing Wave
		[8177]	= "SHAMAN", -- Grounding Totem
		[6377]	= "SHAMAN", -- Healing Stream Totem, Rank 3
		[52042]	= "SHAMAN", -- Healing Stream Totem
		[49273]	= "SHAMAN", -- Healing Wave, Rank 14
		[51514]	= "SHAMAN", -- Hex
		[51522]	= "SHAMAN", -- Improved Stormstrike
		[63375]	= "SHAMAN", -- Improved Stormstrike
		[51505]	= "SHAMAN", -- Lava Burst, Rank 1
		[60043]	= "SHAMAN", -- Lava Burst, Rank 2
		[60103]	= "SHAMAN", -- Lava Lash
		[49276]	= "SHAMAN", -- Lesser Healing Wave, Rank 9
		[49238]	= "SHAMAN", -- Lightning Bolt, Rank 14
		[49240]	= "SHAMAN", -- Lightning Bolt, Rank 14
		[49279]	= "SHAMAN", -- Lightning Shield, Rank 11
		[58734]	= "SHAMAN", -- Magma Totem, Rank 7
		[21169]	= "SHAMAN", -- Reincarnation
		[61301]	= "SHAMAN", -- Riptide, Rank 4
		[58704]	= "SHAMAN", -- Searing Totem, Rank 10
		[30823]	= "SHAMAN", -- Shamanistic Rage
		[58875]	= "SHAMAN", -- Spirit Walk
		[17364]	= "SHAMAN", -- Stormstrike
		[32175]	= "SHAMAN", -- Stormstrike
		[32176]	= "SHAMAN", -- Stormstrike
		[59159]	= "SHAMAN", -- Thunderstorm, Rank 4
		[36936]	= "SHAMAN", -- Totemic Recall
		[8143]	= "SHAMAN", -- Tremor Totem
		[57960]	= "SHAMAN", -- Water Shield, Rank 9
		[57994]	= "SHAMAN", -- Wind Shear
		[25504]	= "SHAMAN", -- Windfury Attack
		[58582]	= "SHAMAN", -- shield totem

	-- Warlock
		[59172]	= "WARLOCK", -- Chaos Bolt, Rank 4
		[17962]	= "WARLOCK", -- Conflagrate
		[11671]	= "WARLOCK", -- Corruption, Rank 5
		[47813]	= "WARLOCK", -- Corruption, Rank 10
		[47878]	= "WARLOCK", -- Create Healthstone, Rank 8
		[58887]	= "WARLOCK", -- Create Soulwell, Rank 2
		[47864]	= "WARLOCK", -- Curse of Agony, Rank 9
		[47867]	= "WARLOCK", -- Curse of Doom, Rank 3
		[47865]	= "WARLOCK", -- Curse of the Elements, Rank 5
		[48018]	= "WARLOCK", -- Demonic Circle: Summon
		[48020]	= "WARLOCK", -- Demonic Circle: Teleport
		[47857]	= "WARLOCK", -- Drain Life, Rank 9
		[5138]	= "WARLOCK", -- Drain Mana
		[47855]	= "WARLOCK", -- Drain Soul, Rank 6
		[47893]	= "WARLOCK", -- Fel Armor, Rank 4
		[47230]	= "WARLOCK", -- Fel Synergy, Rank 1
		[47231]	= "WARLOCK", -- Fel Synergy, Rank 2
		[59164]	= "WARLOCK", -- Haunt, Rank 4
		[47822]	= "WARLOCK", -- Hellfire Effect, Rank 5
		[47823]	= "WARLOCK", -- Hellfire, Rank 5
		[17928]	= "WARLOCK", -- Howl of Terror, Rank 2
		[47811]	= "WARLOCK", -- Immolate, Rank 11
		[47838]	= "WARLOCK", -- Incinerate, Rank 4
		[22703]	= "WARLOCK", -- Infernal Awakening
		[1122]	= "WARLOCK", -- Inferno
		[57946]	= "WARLOCK", -- Life Tap, Rank 8
		[47860]	= "WARLOCK", -- Mortal Coil, Rank 6
		[47834]	= "WARLOCK", -- Seed of Corruption, Rank 3
		[47836]	= "WARLOCK", -- Seed of Corruption, Rank 3
		[47809]	= "WARLOCK", -- Shadow Bolt, Rank 13
		[47827]	= "WARLOCK", -- Shadowburn, Rank 10
		[61290]	= "WARLOCK", -- Shadowflame, Rank 2
		[47847]	= "WARLOCK", -- Shadowfury, Rank 5
		[63106]	= "WARLOCK", -- Siphon Life
		[47825]	= "WARLOCK", -- Soul Fire, Rank 6
		[29858]	= "WARLOCK", -- Soulshatter
		[20707]	= "WARLOCK", -- Soulstone Resurrection
		[18540]	= "WARLOCK", -- Summon Doomguard
		[30146]	= "WARLOCK", -- Summon Felguard
		[688]	= "WARLOCK", -- Summon Imp
		[697]	= "WARLOCK", -- Summon Voidwalker
		[47891]	= "WARLOCK", -- Twilight Ward, Rank 6
		[47843]	= "WARLOCK", -- Unstable Affliction, Rank 5

	-- Warrior
		[47436]	= "WARRIOR", -- Battle Shout, Rank 9
		[2457]	= "WARRIOR", -- Battle Stance
		[18499]	= "WARRIOR", -- Berserker Rage
		[46924]	= "WARRIOR", -- Bladestorm
		[50622]	= "WARRIOR", -- Bladestorm
		[12292]	= "WARRIOR", -- Bloodbath
		[23881]	= "WARRIOR", -- Bloodthirst
		[11578]	= "WARRIOR", -- Charge, Rank 3
		[47520]	= "WARRIOR", -- Cleave, Rank 8
		[47498]	= "WARRIOR", -- Devastate, Rank 5
		[13048]	= "WARRIOR", -- Enrage, Rank 5
		[55694]	= "WARRIOR", -- Enraged Regeneration
		[47471]	= "WARRIOR", -- Execute, Rank 9
		[1715]	= "WARRIOR", -- Hamstring
		[52174]	= "WARRIOR", -- Heroic Leap
		[57755]	= "WARRIOR", -- Heroic Throw
		[3411]	= "WARRIOR", -- Intervene
		[5246]	= "WARRIOR", -- Intimidating Shout
		[12975]	= "WARRIOR", -- Last Stand
		[47486]	= "WARRIOR", -- Mortal Strike, Rank 8
		[7384]	= "WARRIOR", -- Overpower
		[12323]	= "WARRIOR", -- Piercing Howl
		[6552]	= "WARRIOR", -- Pummel
		[1719]	= "WARRIOR", -- Recklessness
		[47465]	= "WARRIOR", -- Rend, Rank 10
		[57823]	= "WARRIOR", -- Revenge, Rank 9
		[29841]	= "WARRIOR", -- Second Wind, Rank 1
		[29842]	= "WARRIOR", -- Second Wind, Rank 2
		[64382]	= "WARRIOR", -- Shattering Throw
		[2565]	= "WARRIOR", -- Shield Block
		[47488]	= "WARRIOR", -- Shield Slam, Rank 8
		[871]	= "WARRIOR", -- Shield Wall
		[46968]	= "WARRIOR", -- Shockwave
		[47475]	= "WARRIOR", -- Slam, Rank 8
		[23920]	= "WARRIOR", -- Spell Reflection
		[47467]	= "WARRIOR", -- Sunder Armor, Rank 7
		-- [7386]	= "WARRIOR", -- Sunder
		[58567]	= "WARRIOR", -- Sunder Armor, Rank 7
		[12328]	= "WARRIOR", -- Sweeping Strikes
		[12723]	= "WARRIOR", -- Sweeping Strikes
		[355]	= "WARRIOR", -- Taunt
		[47502]	= "WARRIOR", -- Thunder Clap, Rank 9
		[34428]	= "WARRIOR", -- Victory Rush
		[1680]	= "WARRIOR", -- Whirlwind
		[44949]	= "WARRIOR", -- Whirlwind
	}

	for spellID, specID in pairs(_detalhes.SpecSpellList) do
		if _detalhes.SpecIDToClass[specID] == "MONK" then
			_detalhes.ClassSpellList[spellID] = "MONK"
		end
	end

	_detalhes.CrowdControlSpells = {
		[115078] = true, -- Paralysis
		[116709] = true, -- Spear Hand Strike (silence)
		[119381] = true, -- Leg Sweep
		[119392] = true, -- Charging Ox Wave
		[120086] = true, -- Fists of Fury

		--Racials
		[28730]	= true, -- Arcane Torrent(be)
		[47779]	= true, -- Arcane Torrent(be)
		[50613]	= true, -- Arcane Torrent(be)
		[20549]	= true, -- War Stomp(tauren)

		--death knight
		[47481]	= true, -- Gnaw
		[47528]	= true, -- Mind Freeze
		[47476]	= true, -- Strangulate

		--druid
		[33786]	= true, -- Cyclone
		[339]	= true, -- Entangling Toots
		[45334]	= true, -- Immobilized(from Wild Charge)
		[99]	= true, -- Incapacitating Roar
		[22570]	= true, -- Maim
		[5211]	= true, -- Mighty Bash(talent)
		[16979]	= true, -- Wild Charge(talent)

		--hunter
		[64803]	= true, -- Entrapment
		[3355]	= true, -- Freezing trap
		[24394]	= true, -- Intimidation(pet)
		[24335]	= true, -- Wyvern sting
		[19386]	= true, -- Wyvern sting

		--mage
		[2139]	= true, -- Counterspell
		[44572]	= true, -- Deep Freeze
		[58534]	= true, -- Deep Freeze
		[31661]	= true, -- Dragon's Breath
		[33395]	= true, -- Freeze(pet)
		[122]	= true, -- Frost Nova
		[118]	= true, -- Polymorph sheep
		[28272]	= true, -- Polymorph pig
		[61305]	= true, -- Polymorph black cat
		[61721]	= true, -- Polymorph rabbit
		[61780]	= true, -- Polymorph turkey
		[28271]	= true, -- Polymorph turtle

		--paladin
		[31935]	= true, -- Avenger's Shield
		[853]	= true, -- Hammer of Justice
		[20066]	= true, -- Repentance

		--priest
		[605]	= true, -- Dominate Mind
		[64044]	= true, -- Psychic Horror
		[8122]	= true, -- Psychic scream
		[9484]	= true, -- Shackle undead
		[15487]	= true, -- Silence

		--rogue
		[2094]	= true, -- Blind
		[1833]	= true, -- Cheap shot
		[1330]	= true, -- Garrote
		[1776]	= true, -- Gouge
		[1766]	= true, -- Kick
		[408]	= true, -- Kidney shot
		[6770]	= true, -- Sap

		--shaman
		[64695]	= true, -- Earthgrab(earthgrab totem)
		[51514]	= true, -- Hex
		[51490]	= true, -- Thunderstorm
		[57994]	= true, -- Wind Shear

		--warlock
		[5782]	= true, -- Fear
		[5484]	= true, -- Howl of terror
		[6789]	= true, -- Mortal Coil
		[6358]	= true, -- Seduction(succubus)
		[30283]	= true, -- Shadowfury
		[19647]	= true, -- Spell Lock(Felhunters)
		[31117]	= true, -- Unstable Affliction

		--warrior
		[100]	= true, -- Charge
		[5246]	= true, -- Intimidating shout
		[6552]	= true, -- Pummel
		[7922]	= true, -- Warbringer
	}
	_detalhes.MageFireWardSpells = {
		[543] = 30 , -- Fire Ward (Mage) Rank 1
		[8457] = 30,
		[8458] = 30,
		[10223] = 30,
		[10225] = 30,
		[27128] = 30,
		[43010] = 30, -- Rank 7
	}

	_detalhes.MageFrostWardSpells = {
		[6143] = 30, -- Frost Ward (Mage) Rank 1
		[8461] = 30,
		[8462] = 30,
		[10177] = 30,
		[28609] = 30,
		[32796] = 30,
		[43012] = 30, -- Rank 7
	}

	_detalhes.WarlockShadowWardSpells = {
		[6229] = 30, -- Shadow Ward (warlock) Rank 1
		[11739] = 30,
		[11740] = 30,
		[28610] = 30,
		[47890] = 30,
		[47891] = 30, -- Rank 6
	}

	_detalhes.MageIceBarrierSpells = {
		[11426] = 60, -- Ice Barrier (Mage) Rank 1
		[13031] = 60,
		[13032] = 60,
		[13033] = 60,
		[27134] = 60,
		[33405] = 60,
		[43038] = 60,
		[43039] = 60, -- Rank 8
	}

	_detalhes.WarlockSacrificeSpells = {
		[7812] = 30, -- Sacrifice (warlock) Rank 1
		[19438] = 30,
		[19440] = 30,
		[19441] = 30,
		[19442] = 30,
		[19443] = 30,
		[27273] = 30,
		[47985] = 30,
		[47986] = 30, -- rank 9
	}

	-- ~cooldown 1 self
	_detalhes.DefensiveCooldownSpellsNoBuff = {
		[20594]	= {120, 8, 1}, -- racial stoneform

--		[6262] = {120, 1, 1}, -- healthstone

--		["DEATHKNIGHT"] = {},
		[48707]	= {45, 5, 1}, -- Anti-Magic Shell
		[48743]	= {120, 0, 1}, -- Death Pact
		[51052]	= {120, 3, 0}, -- Anti-Magic Zone
		[48982]	= {30, 0, 1}, -- "Blood T�p"

--		["DRUID"] = {},
		[740]	= {480, 8, 0}, -- Tranquility
		[22842]	= {0, 0, 1}, -- Frenzied Regeneration

--		["HUNTER"] = {},

--		["MAGE"] = {},

--		["PALADIN"] = {},
		[633]	= {600, 0, 0}, -- Lay on Hands
		[31821]	= {180, 6, 0}, -- Devotion Aura

--		["PRIEST"] = {},
		[64843]	= {180, 8, 0}, -- Divine Hymn

--		["ROGUE"] = {},

		-- ["SHAMAN"] = {},
		[16190]	= {300, 12, 1}, -- Twilight Ward 1 = self

--		["WARLOCK"] = {108416, 6229},
		[6229]	= {30, 30, 1}, -- Twilight Ward 1 = self

--		["WARRIOR"] = {},
		[2565]	= {12, 6, 1}, -- Shield Block
		[871]	= {180, 12, 1}, -- Shield Wall
		[12975]	= {180, 20, 1}, -- Last Stand
		[23920]	= {25, 5, 1}, -- Spell Reflection
	}

	--> spellid = {cooldown, duration}
	_detalhes.DefensiveCooldownSpells = {
		-- Monk
		[115203] = {180, 20}, -- Fortifying Brew
		[115295] = {30, 30}, -- Guard
		[116849] = {150, 12}, -- Life Cocoon
		[122278] = {120, 45}, -- Dampen Harm
		[122783] = {90, 6}, -- Diffuse Magic
		["MONK"] = {115203, 115295, 116849, 122278, 122783},

		-- Death Knigh
		[55233] = {60, 10}, -- Vampiric Blood
		[49222] = {60, 300}, -- Bone Shield
		[48792] = {180, 12}, -- Icebound Fortitude
		[48743] = {120, 0}, -- Death Pact
		[49039] = {12, 10}, -- Lichborne
		["DEATHKNIGHT"] = {55233, 49222, 48707, 48792, 48743, 49039, 48743, 51052},

		-- Druid
		[62606] = {1.5, 6}, -- Savage Defense
		[61336] = {180, 12}, -- Survival Instincts
		[22812] = {60, 12}, -- Barkskin
		["DRUID"] = {62606, 61336, 22812, 740, 22842, 17116},

		-- Hunter
		[19263] = {120, 5}, -- Deterrence
		["HUNTER"] = {19263},

		-- Mage
		[45438] = {300, 12}, -- Ice Block
		["MAGE"] = {45438},

		-- Paladin
		[498] = {60, 10}, -- Divine Protection
		[642] = {300, 8}, -- Divine Shield
		[6940] = {120, 12}, -- Hand of Sacrifice
		[1022] = {300, 10}, -- Hand of Protection
		[1038] = {120, 10}, -- Hand of Salvation
		[64205] = {120,10}, -- Sacred
		["PALADIN"] = {64205, 498, 642, 6940, 1022, 1038, 633, 31821},
		-- Priest
		[47788] = {180, 10}, -- Guardian Spirit
		[47585] = {120, 6}, -- Dispersion
		[33206] = {180, 8}, -- Pain Suppression
		["PRIEST"] = {47788, 47585, 33206, 62618, 64843, 10060},
		-- Rogue
		[1966] = {1.5, 5}, -- Feint
		[31224] = {60, 5}, -- Cloak of Shadows
		[5277] = {180, 15}, -- Evasion
		[1856] = {120, 0}, -- Vanish
		["ROGUE"] = {1966, 31224, 5277, 1856, 76577},

		-- Shaman
		[30823] = {60, 15}, -- Shamanistic Rage
		["SHAMAN"] = {30823},

		-- Warlock
		["WARLOCK"] = {6229},

		-- Warrior
		[871] = {180, 12}, -- Shield Wall
		[12975] = {180, 20}, -- Last Stand
		[23920] = {25, 5}, -- Spell Reflection
		["WARRIOR"] = {871, 12975, 23920, 2565}
	}

	function _detalhes:IsCooldown(spellid)
		return _detalhes.DefensiveCooldownSpellsNoBuff[spellid] or _detalhes.DefensiveCooldownSpells[spellid]
	end

	_detalhes.spells_school = {
		[1] = {name = STRING_SCHOOL_PHYSICAL, formated = "|cFFFFFF00"..STRING_SCHOOL_PHYSICAL.."|r", hex = "FFFFFF00", rgb = {255, 255, 0}, decimals = {1.00, 1.00, 0.00}},
		[2] = {name = STRING_SCHOOL_HOLY, formated = "|cFFFFE680"..STRING_SCHOOL_HOLY.."|r", hex = "FFFFE680", rgb = {255, 230, 128}, decimals = {1.00, 0.90, 0.50}},
		[4] = {name = STRING_SCHOOL_FIRE, formated = "|cFFFF8000"..STRING_SCHOOL_FIRE.."|r", hex = "FFFF8000", rgb = {255, 128, 0}, decimals = {1.00, 0.50, 0.00}},
		[8] = {name = STRING_SCHOOL_NATURE, formated = "|cFFbeffbe"..STRING_SCHOOL_NATURE.."|r", hex = "FFbeffbe", rgb = {190, 190, 190}, decimals = {0.7451, 1.0000, 0.7451}},
		[16] = {name = STRING_SCHOOL_FROST, formated = "|cFF80FFFF"..STRING_SCHOOL_FROST.."|r", hex = "FF80FFFF", rgb = {128, 255, 255}, decimals = {0.50, 1.00, 1.00}},
		[32] = {name = STRING_SCHOOL_SHADOW, formated = "|cFF8080FF"..STRING_SCHOOL_SHADOW.."|r", hex = "FF8080FF", rgb = {128, 128, 255}, decimals = {0.50, 0.50, 1.00}},
		[64] = {name = STRING_SCHOOL_ARCANE, formated = "|cFFFF80FF"..STRING_SCHOOL_ARCANE.."|r", hex = "FFFF80FF", rgb = {255, 128, 255}, decimals = {1.00, 0.50, 1.00}},
		[3] = {name = STRING_SCHOOL_HOLYSTRIKE, formated = "|cFFFFF240"..STRING_SCHOOL_HOLYSTRIKE.."|r", hex = "FFFFF240", rgb = {255, 64, 64}, decimals = {1.0000, 0.9490, 0.2510}}, --#FFF240
		[5] = {name = STRING_SCHOOL_FLAMESTRIKE, formated = "|cFFFFB900"..STRING_SCHOOL_FLAMESTRIKE.."|r", hex = "FFFFB900", rgb = {255, 0, 0}, decimals = {1.0000, 0.7255, 0.0000}}, --#FFB900
		[6] = {name = STRING_SCHOOL_HOLYFIRE, formated = "|cFFFFD266"..STRING_SCHOOL_HOLYFIRE.."|r", hex = "FFFFD266", rgb = {255, 102, 102}, decimals = {1.0000, 0.8235, 0.4000}}, --#FFD266
		[9] = {name = STRING_SCHOOL_STORMSTRIKE, formated = "|cFFAFFF23"..STRING_SCHOOL_STORMSTRIKE.."|r", hex = "FFAFFF23", rgb = {175, 35, 35}, decimals = {0.6863, 1.0000, 0.1373}}, --#AFFF23
		[10] = {name = STRING_SCHOOL_HOLYSTORM, formated = "|cFFC1EF6E"..STRING_SCHOOL_HOLYSTORM.."|r", hex = "FFC1EF6E", rgb = {193, 110, 110}, decimals = {0.7569, 0.9373, 0.4314}}, --#C1EF6E
		[12] = {name = STRING_SCHOOL_FIRESTORM, formated = "|cFFAFB923"..STRING_SCHOOL_FIRESTORM.."|r", hex = "FFAFB923", rgb = {175, 35, 35}, decimals = {0.6863, 0.7255, 0.1373}}, --#AFB923
		[17] = {name = STRING_SCHOOL_FROSTSTRIKE, formated = "|cFFB3FF99"..STRING_SCHOOL_FROSTSTRIKE.."|r", hex = "FFB3FF99", rgb = {179, 153, 153}, decimals = {0.7020, 1.0000, 0.6000}},--#B3FF99
		[18] = {name = STRING_SCHOOL_HOLYFROST, formated = "|cFFCCF0B3"..STRING_SCHOOL_HOLYFROST.."|r", hex = "FFCCF0B3", rgb = {204, 179, 179}, decimals = {0.8000, 0.9412, 0.7020}},--#CCF0B3
		[20] = {name = STRING_SCHOOL_FROSTFIRE, formated = "|cFFC0C080"..STRING_SCHOOL_FROSTFIRE.."|r", hex = "FFC0C080", rgb = {192, 128, 128}, decimals = {0.7529, 0.7529, 0.5020}}, --#C0C080
		[24] = {name = STRING_SCHOOL_FROSTSTORM, formated = "|cFF69FFAF"..STRING_SCHOOL_FROSTSTORM.."|r", hex = "FF69FFAF", rgb = {105, 175, 175}, decimals = {0.4118, 1.0000, 0.6863}}, --#69FFAF
		[33] = {name = STRING_SCHOOL_SHADOWSTRIKE, formated = "|cFFC6C673"..STRING_SCHOOL_SHADOWSTRIKE.."|r", hex = "FFC6C673", rgb = {198, 115, 115}, decimals = {0.7765, 0.7765, 0.4510}},--#C6C673
		[34] = {name = STRING_SCHOOL_SHADOWHOLY, formated = "|cFFD3C2AC"..STRING_SCHOOL_SHADOWHOLY.."|r", hex = "FFD3C2AC", rgb = {211, 172, 172}, decimals = {0.8275, 0.7608, 0.6745}},--#D3C2AC
		[36] = {name = STRING_SCHOOL_SHADOWFLAME, formated = "|cFFB38099"..STRING_SCHOOL_SHADOWFLAME.."|r", hex = "FFB38099", rgb = {179, 153, 153}, decimals = {0.7020, 0.5020, 0.6000}}, -- #B38099
		[40] = {name = STRING_SCHOOL_SHADOWSTORM, formated = "|cFF6CB3B8"..STRING_SCHOOL_SHADOWSTORM.."|r", hex = "FF6CB3B8", rgb = {108, 184, 184}, decimals = {0.4235, 0.7020, 0.7216}}, --#6CB3B8
		[48] = {name = STRING_SCHOOL_SHADOWFROST, formated = "|cFF80C6FF"..STRING_SCHOOL_SHADOWFROST.."|r", hex = "FF80C6FF", rgb = {128, 255, 255}, decimals = {0.5020, 0.7765, 1.0000}},--#80C6FF
		[65] = {name = STRING_SCHOOL_SPELLSTRIKE, formated = "|cFFFFCC66"..STRING_SCHOOL_SPELLSTRIKE.."|r", hex = "FFFFCC66", rgb = {255, 102, 102}, decimals = {1.0000, 0.8000, 0.4000}},--#FFCC66
		[66] = {name = STRING_SCHOOL_DIVINE, formated = "|cFFFFBDB3"..STRING_SCHOOL_DIVINE.."|r", hex = "FFFFBDB3", rgb = {255, 179, 179}, decimals = {1.0000, 0.7412, 0.7020}},--#FFBDB3
		[68] = {name = STRING_SCHOOL_SPELLFIRE, formated = "|cFFFF808C"..STRING_SCHOOL_SPELLFIRE.."|r", hex = "FFFF808C", rgb = {255, 140, 140}, decimals = {1.0000, 0.5020, 0.5490}}, --#FF808C
		[72] = {name = STRING_SCHOOL_SPELLSTORM, formated = "|cFFAFB9AF"..STRING_SCHOOL_SPELLSTORM.."|r", hex = "FFAFB9AF", rgb = {175, 175, 175}, decimals = {0.6863, 0.7255, 0.6863}}, --#AFB9AF
		[80] = {name = STRING_SCHOOL_SPELLFROST, formated = "|cFFC0C0FF"..STRING_SCHOOL_SPELLFROST.."|r", hex = "FFC0C0FF", rgb = {192, 255, 255}, decimals = {0.7529, 0.7529, 1.0000}},--#C0C0FF
		[96] = {name = STRING_SCHOOL_SPELLSHADOW, formated = "|cFFB980FF"..STRING_SCHOOL_SPELLSHADOW.."|r", hex = "FFB980FF", rgb = {185, 255, 255}, decimals = {0.7255, 0.5020, 1.0000}},--#B980FF

		[28] = {name = STRING_SCHOOL_ELEMENTAL, formated = "|cFF0070DE"..STRING_SCHOOL_ELEMENTAL.."|r", hex = "FF0070DE", rgb = {0, 222, 222}, decimals = {0.0000, 0.4392, 0.8706}},
		[124] = {name = STRING_SCHOOL_CHROMATIC, formated = "|cFFC0C0C0"..STRING_SCHOOL_CHROMATIC.."|r", hex = "FFC0C0C0", rgb = {192, 192, 192}, decimals = {0.7529, 0.7529, 0.7529}},
		[126] = {name = STRING_SCHOOL_MAGIC, formated = "|cFF1111FF"..STRING_SCHOOL_MAGIC.."|r", hex = "FF1111FF", rgb = {17, 255, 255}, decimals = {0.0667, 0.0667, 1.0000}},
		[127] = {name = STRING_SCHOOL_CHAOS, formated = "|cFFFF1111"..STRING_SCHOOL_CHAOS.."|r", hex = "FFFF1111", rgb = {255, 17, 17}, decimals = {1.0000, 0.0667, 0.0667}},
	}

	_detalhes.OverrideSpellSchool = {
		--[196917] = 126, --light of the martyr - from holy to fire
	}

	function _detalhes:GetSpellSchoolName(school)
		return _detalhes.spells_school[school] and _detalhes.spells_school[school].name or ""
	end

	function _detalhes:GetSpellSchoolFormatedName(school)
		return _detalhes.spells_school[school] and _detalhes.spells_school[school].formated or ""
	end

	local default_school_color = {145/255, 180/255, 228/255}
	function _detalhes:GetSpellSchoolColor(school)
		return unpack(_detalhes.spells_school[school] and _detalhes.spells_school[school].decimals or default_school_color)
	end

	function _detalhes:GetCooldownList(class)
		if (not class) then
			class = select(2, UnitClass("player"))
		end
		return _detalhes.DefensiveCooldownSpells[class]
	end
end