local LBB = LibStub("LibBabble-Boss-3.0"):GetLookupTable()
local LBZ = LibStub("LibBabble-Zone-3.0"):GetLookupTable()

-- BK

do --> data for Zul'Aman
	local INSTANCE_MAPID = 568 --2.4.3 map id (was 867, a retail journal instance id)
	local HDIMAGESPATH = "Details\\images\\raid"
	local HDFILEPREFIX = "ZulAman"
	local LOADINGSCREEN_FILE, LOADINGSCREEN_COORDS = "LOADSCREENZULAMAN", {0, 1, 285/1024, 875/1024}
	local EJ_DUNGEONBG = "ui-ej-dungeonbutton-zulaman"
	local EJ_LOREBG = "ui-ej-lorebg-zulaman"

	local PORTRAIT_LIST = {
		"ui-ej-boss-akilzon",
		"ui-ej-boss-nalorakk",
		"ui-ej-boss-janalai",
		"ui-ej-boss-halazzi",
		"ui-ej-boss-hex lord malacrass",
		"ui-ej-boss-zuljin",
	}

	local ENCOUNTER_ID_CL = {
		23574, 23576, 23578, 23577, 24239, 23863,
		[23574] = 1, --Akil'zon
		[23576] = 2, --Nalorakk
		[23578] = 3, --Jan'alai
		[23577] = 4, --Halazzi
		[24239] = 5, --Malacrass
		[23863] = 6, --Zul'jin
	}

	--> install the raid
	local BOSSNAMES = {
		LBB["Akil'zon"],
		LBB["Nalorakk"],
		LBB["Jan'alai"],
		LBB["Halazzi"],
		LBB["Malacrass"],
		LBB["Zul'jin"],
	}

	local ENCOUNTERS = {}

	for i = 1, #PORTRAIT_LIST do
		local encounterTable = {
			boss = BOSSNAMES[i],
			portrait = "Interface\\EncounterJournal\\"..PORTRAIT_LIST[i],
		}
		tinsert(ENCOUNTERS, encounterTable)
	end

	_detalhes:InstallEncounter({
		id = INSTANCE_MAPID, --map id
		name = LBZ["Zul'Aman"],
		icons = "Interface\\AddOns\\"..HDIMAGESPATH.."\\"..HDFILEPREFIX.."_BossFaces",
		icon = "Interface\\EncounterJournal\\"..EJ_DUNGEONBG,
		is_raid = true,
		backgroundFile = {file = "Interface\\Glues\\LOADINGSCREENS\\"..LOADINGSCREEN_FILE, coords = LOADINGSCREEN_COORDS},
		backgroundEJ = "Interface\\EncounterJournal\\"..EJ_LOREBG,

		encounter_ids2 = ENCOUNTER_ID_CL,
		boss_names = BOSSNAMES,
		encounters = ENCOUNTERS,

		boss_ids = {
			[23574] = 1, --Akil'zon
			[23576] = 2, --Nalorakk
			[23578] = 3, --Jan'alai
			[23577] = 4, --Halazzi
			[24239] = 5, --Malacrass
			[23863] = 6, --Zul'jin
		},
	})
end

do --> data for Black Temple
	local INSTANCE_MAPID = 564 --2.4.3 map id (was 540, a retail journal instance id)
	local HDIMAGESPATH = "Details\\images\\raid"
	local HDFILEPREFIX = "BlackTemple"
	local LOADINGSCREEN_FILE, LOADINGSCREEN_COORDS = "LOADSCREENBLACKTEMPLE", {0, 1, 285/1024, 875/1024}
	local EJ_DUNGEONBG = "ui-ej-dungeonbutton-blacktemple"
	local EJ_LOREBG = "ui-ej-lorebg-blacktemple"

	local PORTRAIT_LIST = {
		"ui-ej-boss-najentus",
		"ui-ej-boss-supremus",
		"ui-ej-boss-shade of akama",
		"ui-ej-boss-teron gorefiend",
		"ui-ej-boss-gurtogg bloodboil",
		"ui-ej-boss-reliquary of souls",
		"ui-ej-boss-mother shahraz",
		"ui-ej-boss-illidari council",
		"ui-ej-boss-illidan stormrage",
	}

	local ENCOUNTER_ID_CL = {
		22887, 22898, 22841, 22871, 22948, 23418, 22947, 22949, 22917,
		[22887] = 1, --High Warlord Naj'entus
		[22898] = 2, --Supremus
		[22841] = 3, --Shade of Akama
		[22871] = 4, --Teron Gorefiend
		[22948] = 5, --Gurtogg Bloodboil
		[23418] = 6, --Reliquary of Souls
		[22947] = 7, --Mother Shahraz
		[22949] = 8, --Illidari Council
		[22917] = 9, --Illidan Stormrage
	}

	local BOSSNAMES = {
		LBB["High Warlord Naj'entus"],
		LBB["Supremus"],
		LBB["Shade of Akama"],
		LBB["Teron Gorefiend"],
		LBB["Gurtogg Bloodboil"],
		LBB["Reliquary of Souls"],
		LBB["Mother Shahraz"],
		LBB["Illidari Council"],
		LBB["Illidan Stormrage"],
	}

	local ENCOUNTERS = {}

	for i = 1, #PORTRAIT_LIST do
		local encounterTable = {
			boss = BOSSNAMES[i],
			portrait = "Interface\\EncounterJournal\\"..PORTRAIT_LIST[i],
		}
		tinsert(ENCOUNTERS, encounterTable)
	end

	_detalhes:InstallEncounter({
		id = INSTANCE_MAPID, --map id
		name = LBZ["Black Temple"],
		icons = "Interface\\AddOns\\"..HDIMAGESPATH.."\\"..HDFILEPREFIX.."_BossFaces",
		icon = "Interface\\EncounterJournal\\"..EJ_DUNGEONBG,
		is_raid = true,
		backgroundFile = {file = "Interface\\Glues\\LOADINGSCREENS\\"..LOADINGSCREEN_FILE, coords = LOADINGSCREEN_COORDS},
		backgroundEJ = "Interface\\EncounterJournal\\"..EJ_LOREBG,

		encounter_ids2 = ENCOUNTER_ID_CL,
		boss_names = BOSSNAMES,
		encounters = ENCOUNTERS,

		boss_ids = {
			[22887] = 1, --High Warlord Naj'entus
			[22898] = 2, --Supremus
			[22841] = 3, --Shade of Akama
			[22871] = 4, --Teron Gorefiend
			[21867] = 4, --Teron Gorefiend (rank-1 pre-event npc, kept as a fallback)
			[22948] = 5, --Gurtogg Bloodboil
			[22856] = 6, --Reliquary of Souls (Reliquary of the Lost, the boss shell that summons the essences)
			[23418] = 6, --Reliquary of Souls (Essence of Suffering)
			[23419] = 6, --Reliquary of Souls (Essence of Desire)
			[23420] = 6, --Reliquary of Souls (Essence of Anger)
			[22947] = 7, --Mother Shahraz
			[23426] = 8, --Illidari Council (The Illidari Council, the controller npc)
			[22949] = 8, --Illidari Council (Gathios the Shatterer)
			[22950] = 8, --Illidari Council (High Nethermancer Zerevor)
			[22951] = 8, --Illidari Council (Lady Malande)
			[22952] = 8, --Illidari Council (Veras Darkshadow)
			[22917] = 9, --Illidan Stormrage
			[23195] = 9, --Illidan Stormrage (Demon Form)
		},
	})
end

do --> data for Hyjal Summit
	local INSTANCE_MAPID = 534
	local HDIMAGESPATH = "Details\\images\\raid"
	local HDFILEPREFIX = "HyjalSummit"
	local LOADINGSCREEN_FILE, LOADINGSCREEN_COORDS = "LOADSCREENCAVERNSOFTIME", {0, 1, 285/1024, 875/1024}
	local EJ_DUNGEONBG = "ui-ej-dungeonbutton-thebattleformounthyjal"
	local EJ_LOREBG = "ui-ej-lorebg-thebattleformounthyjal"

	local PORTRAIT_LIST = {
		"ui-ej-boss-rage winterchill",
		"ui-ej-boss-anetheron",
		"ui-ej-boss-kazrogal",
		"ui-ej-boss-azgalor",
		"ui-ej-boss-archimonde",
	}

	local ENCOUNTER_ID_CL = {
		17767, 17808, 17888, 17842, 17968,
		[17767] = 1, --Rage Winterchill
		[17808] = 2, --Anetheron
		[17888] = 3, --Kaz'rogal
		[17842] = 4, --Azgalor
		[17968] = 5, --Archimonde
	}

	local BOSSNAMES = {
		LBB["Rage Winterchill"],
		LBB["Anetheron"],
		LBB["Kaz'rogal"],
		LBB["Azgalor"],
		LBB["Archimonde"],
	}

	local ENCOUNTERS = {}

	for i = 1, #PORTRAIT_LIST do
		local encounterTable = {
			boss = BOSSNAMES[i],
			portrait = "Interface\\EncounterJournal\\"..PORTRAIT_LIST[i],
		}
		tinsert(ENCOUNTERS, encounterTable)
	end

	_detalhes:InstallEncounter({
		id = INSTANCE_MAPID, --map id
		name = LBZ["Hyjal Summit"],
		icons = "Interface\\AddOns\\"..HDIMAGESPATH.."\\"..HDFILEPREFIX.."_BossFaces",
		icon = "Interface\\EncounterJournal\\"..EJ_DUNGEONBG,
		is_raid = true,
		backgroundFile = {file = "Interface\\Glues\\LOADINGSCREENS\\"..LOADINGSCREEN_FILE, coords = LOADINGSCREEN_COORDS},
		backgroundEJ = "Interface\\EncounterJournal\\"..EJ_LOREBG,

		encounter_ids2 = ENCOUNTER_ID_CL,
		boss_names = BOSSNAMES,
		encounters = ENCOUNTERS,

		boss_ids = {
			[17767] = 1, --Rage Winterchill
			[17808] = 2, --Anetheron
			[17888] = 3, --Kaz'rogal
			[17842] = 4, --Azgalor
			[17968] = 5, --Archimonde
		},
	})
end

do --> data for Sunwell Plateau
	local INSTANCE_MAPID = 580
	local HDIMAGESPATH = "Details\\images\\raid"
	local HDFILEPREFIX = "SunwellPlateau"
	local LOADINGSCREEN_FILE, LOADINGSCREEN_COORDS = "LOADSCREENSUNWELL", {0, 1, 285/1024, 875/1024}
	local EJ_DUNGEONBG = "ui-ej-dungeonbutton-sunwellplateau"
	local EJ_LOREBG = "ui-ej-lorebg-sunwellplateau"

	local PORTRAIT_LIST = {
		"ui-ej-boss-kalecgos",
		"ui-ej-boss-brutallus",
		"ui-ej-boss-felmyst",
		"ui-ej-boss-eredar twins",
		"ui-ej-boss-muru",
		"ui-ej-boss-kiljaeden",
	}

	local ENCOUNTER_ID_CL = {
		24850, 24882, 25038, 25165, 25741, 25315,
		[24850] = 1, --Kalecgos
		[24882] = 2, --Brutallus
		[25038] = 3, --Felmyst
		[25165] = 4, --Eredar Twins
		[25741] = 5, --M'uru
		[25315] = 6, --Kil'jaeden
	}

	local BOSSNAMES = {
		LBB["Kalecgos"],
		LBB["Brutallus"],
		LBB["Felmyst"],
		"Eredar Twins",
		LBB["M'uru"],
		LBB["Kil'jaeden"],
	}

	local ENCOUNTERS = {}

	for i = 1, #PORTRAIT_LIST do
		local encounterTable = {
			boss = BOSSNAMES[i],
			portrait = "Interface\\EncounterJournal\\"..PORTRAIT_LIST[i],
		}
		tinsert(ENCOUNTERS, encounterTable)
	end

	_detalhes:InstallEncounter({
		id = INSTANCE_MAPID, --map id
		name = LBZ["Sunwell Plateau"],
		icons = "Interface\\AddOns\\"..HDIMAGESPATH.."\\"..HDFILEPREFIX.."_BossFaces",
		icon = "Interface\\EncounterJournal\\"..EJ_DUNGEONBG,
		is_raid = true,
		backgroundFile = {file = "Interface\\Glues\\LOADINGSCREENS\\"..LOADINGSCREEN_FILE, coords = LOADINGSCREEN_COORDS},
		backgroundEJ = "Interface\\EncounterJournal\\"..EJ_LOREBG,

		encounter_ids2 = ENCOUNTER_ID_CL,
		boss_names = BOSSNAMES,
		encounters = ENCOUNTERS,

		boss_ids = {
			[24850] = 1, --Kalecgos
			[24892] = 1, --Sathrovarr the Corruptor
			[24882] = 2, --Brutallus
			[25038] = 3, --Felmyst
			[25165] = 4, --Eredar Twins (Lady Sacrolash)
			[25166] = 4, --Eredar Twins (Grand Warlock Alythess)
			[25741] = 5, --M'uru
			[25840] = 5, --Entropius
			[25315] = 6, --Kil'jaeden
		},
	})
end

do --> data for Serpentshrine Cavern
	local INSTANCE_MAPID = 548 --2.4.3 map id (was 863, a retail journal instance id)
	local HDIMAGESPATH = "Details\\images\\raid"
	local HDFILEPREFIX = "SerpentshrineCavern"
	local LOADINGSCREEN_FILE, LOADINGSCREEN_COORDS = "LOADSCREENCOILFANG", {0, 1, 285/1024, 875/1024}
	local EJ_DUNGEONBG = "ui-ej-dungeonbutton-coilfangreservoir"
	local EJ_LOREBG = "ui-ej-lorebg-coilfangreservoir"

	local PORTRAIT_LIST = {
		"ui-ej-boss-hydross the unstable",
		"ui-ej-boss-the lurker below",
		"ui-ej-boss-leotheras the blind",
		"ui-ej-boss-fathom lord karathress",
		"ui-ej-boss-morogrim tidewalker",
		"ui-ej-boss-lady vashj",
	}

	local ENCOUNTER_ID_CL = {
		21216, 21217, 21215, 21214, 21213, 21212,
		[21216] = 1, --Hydross the Unstable
		[21217] = 2, --The Lurker Below
		[21215] = 3, --Leotheras the Blind
		[21214] = 4, --Fathom-Lord Karathress
		[21213] = 5, --Morogrim Tidewalker
		[21212] = 6, --Lady Vashj
	}

	--> install the raid
	local BOSSNAMES = {
		LBB["Hydross the Unstable"],
		LBB["The Lurker Below"],
		LBB["Leotheras the Blind"],
		LBB["Fathom-Lord Karathress"],
		LBB["Morogrim Tidewalker"],
		LBB["Lady Vashj"],
	}

	local ENCOUNTERS = {}

	for i = 1, #PORTRAIT_LIST do
		local encounterTable = {
			boss = BOSSNAMES[i],
			portrait = "Interface\\EncounterJournal\\"..PORTRAIT_LIST[i],
		}
		tinsert(ENCOUNTERS, encounterTable)
	end

	_detalhes:InstallEncounter({
		id = INSTANCE_MAPID, --map id
		name = LBZ["Serpentshrine Cavern"],
		icons = "Interface\\AddOns\\"..HDIMAGESPATH.."\\"..HDFILEPREFIX.."_BossFaces",
		icon = "Interface\\EncounterJournal\\"..EJ_DUNGEONBG,
		is_raid = true,
		backgroundFile = {file = "Interface\\Glues\\LOADINGSCREENS\\"..LOADINGSCREEN_FILE, coords = LOADINGSCREEN_COORDS},
		backgroundEJ = "Interface\\EncounterJournal\\"..EJ_LOREBG,

		encounter_ids2 = ENCOUNTER_ID_CL,
		boss_names = BOSSNAMES,
		encounters = ENCOUNTERS,

		boss_ids = {
			[21216] = 1, --Hydross the Unstable
			[21217] = 2, --The Lurker Below
			[21215] = 3, --Leotheras the Blind
			[21214] = 4, --Fathom-Lord Karathress
			[21213] = 5, --Morogrim Tidewalker
			[21212] = 6, --Lady Vashj
		},
	})
end

do --> data for Magtheridon's Lair
	local INSTANCE_MAPID = 544 --2.4.3 map id (was 866, a retail journal instance id)
	local HDIMAGESPATH = "Details\\images\\raid"
	local HDFILEPREFIX = "MagtheridonLair"
	local LOADINGSCREEN_FILE, LOADINGSCREEN_COORDS = "LOADSCREENHELLFIRECITADELRAID", {0, 1, 285/1024, 875/1024}
	local EJ_DUNGEONBG = "ui-ej-dungeonbutton-magtheridonslair"
	local EJ_LOREBG = "ui-ej-lorebg-magtheridonslair"

	local PORTRAIT_LIST = {
		"ui-ej-boss-magtheridon",
	}

	local ENCOUNTER_ID_CL = {
		17257,
		[17257] = 1, --Magtheridon
	}

	--> install the raid
	local BOSSNAMES = {
		LBB["Magtheridon"],
	}

	local ENCOUNTERS = {}

	for i = 1, #PORTRAIT_LIST do
		local encounterTable = {
			boss = BOSSNAMES[i],
			portrait = "Interface\\EncounterJournal\\"..PORTRAIT_LIST[i],
		}
		tinsert(ENCOUNTERS, encounterTable)
	end

	_detalhes:InstallEncounter({
		id = INSTANCE_MAPID, --map id
		name = LBZ["Magtheridon's Lair"],
		icons = "Interface\\AddOns\\"..HDIMAGESPATH.."\\"..HDFILEPREFIX.."_BossFaces",
		icon = "Interface\\EncounterJournal\\"..EJ_DUNGEONBG,
		is_raid = true,
		backgroundFile = {file = "Interface\\Glues\\LOADINGSCREENS\\"..LOADINGSCREEN_FILE, coords = LOADINGSCREEN_COORDS},
		backgroundEJ = "Interface\\EncounterJournal\\"..EJ_LOREBG,

		encounter_ids2 = ENCOUNTER_ID_CL,
		boss_names = BOSSNAMES,
		encounters = ENCOUNTERS,

		boss_ids = {
			[17257] = 1, --Magtheridon
			[17256] = 1, --Magtheridon (Hellfire Channeler, phase 1 of the encounter)
		},
	})
end

do --> data for Gruul's Lair
	local INSTANCE_MAPID = 565 --2.4.3 map id (was 865, a retail journal instance id)
	local HDIMAGESPATH = "Details\\images\\raid"
	local HDFILEPREFIX = "GruulLair"
	local LOADINGSCREEN_FILE, LOADINGSCREEN_COORDS = "LOADSCREENGRUULSLAIR", {0, 1, 285/1024, 875/1024}
	local EJ_DUNGEONBG = "ui-ej-dungeonbutton-gruulslair"
	local EJ_LOREBG = "ui-ej-lorebg-gruulslair"

	local PORTRAIT_LIST = {
		"ui-ej-boss-high king maulgar",
		"ui-ej-boss-gruul the dragonkiller",
	}

	local ENCOUNTER_ID_CL = {
		18831, 19044,
		[18831] = 1, --High King Maulgar
		[19044] = 2, --Gruul the Dragonkiller
	}

	--> install the raid
	local BOSSNAMES = {
		LBB["High King Maulgar"],
		LBB["Gruul the Dragonkiller"],
	}

	local ENCOUNTERS = {}

	for i = 1, #PORTRAIT_LIST do
		local encounterTable = {
			boss = BOSSNAMES[i],
			portrait = "Interface\\EncounterJournal\\"..PORTRAIT_LIST[i],
		}
		tinsert(ENCOUNTERS, encounterTable)
	end

	_detalhes:InstallEncounter({
		id = INSTANCE_MAPID, --map id
		name = LBZ["Gruul's Lair"],
		icons = "Interface\\AddOns\\"..HDIMAGESPATH.."\\"..HDFILEPREFIX.."_BossFaces",
		icon = "Interface\\EncounterJournal\\"..EJ_DUNGEONBG,
		is_raid = true,
		backgroundFile = {file = "Interface\\Glues\\LOADINGSCREENS\\"..LOADINGSCREEN_FILE, coords = LOADINGSCREEN_COORDS},
		backgroundEJ = "Interface\\EncounterJournal\\"..EJ_LOREBG,

		encounter_ids2 = ENCOUNTER_ID_CL,
		boss_names = BOSSNAMES,
		encounters = ENCOUNTERS,

		boss_ids = {
			[18831] = 1, --High King Maulgar
			[18832] = 1, --High King Maulgar (Krosh Firehand)
			[18834] = 1, --High King Maulgar (Olm the Summoner)
			[18835] = 1, --High King Maulgar (Kiggler the Crazed)
			[18836] = 1, --High King Maulgar (Blindeye the Seer)
			[19044] = 2, --Gruul the Dragonkiller
		},
	})
end

do --> data for Karazhan
	local INSTANCE_MAPID = 532 --2.4.3 map id (was 868, a retail journal instance id)
	local HDIMAGESPATH = "Details\\images\\raid"
	local HDFILEPREFIX = "Karazhan"
	local LOADINGSCREEN_FILE, LOADINGSCREEN_COORDS = "LoadScreenKarazhan", {0, 1, 285/1024, 875/1024}
	local EJ_DUNGEONBG = "ui-ej-dungeonbutton-karazhan"
	local EJ_LOREBG = "ui-ej-lorebg-karazhan"

	local PORTRAIT_LIST = {
		"ui-ej-boss-attumen the huntsman",
		"ui-ej-boss-moroes",
		"ui-ej-boss-maiden of virtue",
		"ui-ej-boss-opera",
		"ui-ej-boss-the curator",
		"ui-ej-boss-terestian illhoof",
		"ui-ej-boss-shade of aran",
		"ui-ej-boss-netherspite",
		"UI-EJ-BOSS-Nightbane",
		"ui-ej-boss-prince malchezaar",
	}

	-- TODO: Opera
	local ENCOUNTER_ID_CL = {
		16152, 15687, 16457, 17535, 15691, 15688, 16524, 15689, 17225, 15690,
		[16152] = 1, --Attumen the Huntsman
		[15687] = 2, --Moroes
		[16457] = 3, --Maiden of Virtue
		[17535] = 4, --Opera Event
		[15691] = 5, --The Curator
		[15688] = 6, --Terestian Illhoof
		[16524] = 7, --Shade of Aran
		[15689] = 8, --Netherspite
		[17225] = 9, --Nightbane
		[15690] = 10, --Prince Malchezaar
	}

	--> install the raid
	local BOSSNAMES = {
		LBB["Attumen the Huntsman"],
		LBB["Moroes"],
		LBB["Maiden of Virtue"],
		LBB["Opera Event"],
		LBB["The Curator"],
		LBB["Terestian Illhoof"],
		LBB["Shade of Aran"],
		LBB["Netherspite"],
		LBB["Nightbane"],
		LBB["Prince Malchezaar"],
	}

	local ENCOUNTERS = {}

	for i = 1, #PORTRAIT_LIST do
		local encounterTable = {
			boss = BOSSNAMES[i],
			portrait = "Interface\\EncounterJournal\\"..PORTRAIT_LIST[i],
		}
		tinsert(ENCOUNTERS, encounterTable)
	end

	_detalhes:InstallEncounter({
		id = INSTANCE_MAPID, --map id
		name = LBZ["Karazhan"],
		icons = "Interface\\AddOns\\"..HDIMAGESPATH.."\\"..HDFILEPREFIX.."_BossFaces",
		icon = "Interface\\EncounterJournal\\"..EJ_DUNGEONBG,
		is_raid = true,
		backgroundFile = {file = "Interface\\Glues\\LOADINGSCREENS\\"..LOADINGSCREEN_FILE, coords = LOADINGSCREEN_COORDS},
		backgroundEJ = "Interface\\EncounterJournal\\"..EJ_LOREBG,

		encounter_ids2 = ENCOUNTER_ID_CL,
		boss_names = BOSSNAMES,
		encounters = ENCOUNTERS,

		boss_ids = {
			[16152] = 1, --Attumen the Huntsman
			[16151] = 1, --Midnight
			[15687] = 2, --Moroes
			[16457] = 3, --Maiden of Virtue
			[17535] = 4, --Dorothee
			[17546] = 4, --Roar
			[17543] = 4, --Strawman
			[17547] = 4, --Tinhead
			[17548] = 4, --Tito
			[18168] = 4, --The Crone
			[17521] = 4, --The Big Bad Wolf
			[17533] = 4, --Romulo
			[17534] = 4, --Julianne
			[15691] = 5, --The Curator
			[15688] = 6, --Terestian Illhoof
			[16524] = 7, --Shade of Aran
			[15689] = 8, --Netherspite
			[17225] = 9, --Nightbane
			[15690] = 10, --Prince Malchezaar
		},
	})
end

do --> data for The Eye
	local INSTANCE_MAPID = 550 --2.4.3 map id (was 862, a retail journal instance id)
	local HDIMAGESPATH = "Details\\images\\raid"
	local HDFILEPREFIX = "TheEye"
	local LOADINGSCREEN_FILE, LOADINGSCREEN_COORDS = "LOADSCREENTEMPESTKEEP", {0, 1, 285/1024, 875/1024}
	local EJ_DUNGEONBG = "ui-ej-dungeonbutton-tempestkeep"
	local EJ_LOREBG = "ui-ej-lorebg-tempestkeep"

	local PORTRAIT_LIST = {
		"ui-ej-boss-alar",
		"ui-ej-boss-void reaver",
		"ui-ej-boss-high astromancer solarian",
		"ui-ej-boss-kaelthas sunstrider",
	}

	-- TODO: Opera
	local ENCOUNTER_ID_CL = {
		19514, 19516, 18805, 19622,
		[19514] = 1, --Al'ar
		[19516] = 2, --Void Reaver
		[18805] = 3, --High Astromancer Solarian
		[19622] = 4, --Kael'thas Sunstrider
	}

	--> install the raid
	local BOSSNAMES = {
		LBB["Al'ar"],
		LBB["Void Reaver"],
		LBB["High Astromancer Solarian"],
		LBB["Kael'thas Sunstrider"],
	}

	local ENCOUNTERS = {}

	for i = 1, #PORTRAIT_LIST do
		local encounterTable = {
			boss = BOSSNAMES[i],
			portrait = "Interface\\EncounterJournal\\"..PORTRAIT_LIST[i],
		}
		tinsert(ENCOUNTERS, encounterTable)
	end

	_detalhes:InstallEncounter({
		id = INSTANCE_MAPID, --map id
		name = LBZ["The Eye"],
		icons = "Interface\\AddOns\\"..HDIMAGESPATH.."\\"..HDFILEPREFIX.."_BossFaces",
		icon = "Interface\\EncounterJournal\\"..EJ_DUNGEONBG,
		is_raid = true,
		backgroundFile = {file = "Interface\\Glues\\LOADINGSCREENS\\"..LOADINGSCREEN_FILE, coords = LOADINGSCREEN_COORDS},
		backgroundEJ = "Interface\\EncounterJournal\\"..EJ_LOREBG,

		encounter_ids2 = ENCOUNTER_ID_CL,
		boss_names = BOSSNAMES,
		encounters = ENCOUNTERS,

		boss_ids = {
			[19514] = 1, --Al'ar
			[19516] = 2, --Void Reaver
			[18805] = 3, --High Astromancer Solarian
			[19622] = 4, --Kael'thas Sunstrider
			[20064] = 4, --Kael'thas Sunstrider (Thaladred the Darkener)
			[20060] = 4, --Kael'thas Sunstrider (Lord Sanguinar)
			[20062] = 4, --Kael'thas Sunstrider (Grand Astromancer Capernian)
			[20063] = 4, --Kael'thas Sunstrider (Master Engineer Telonicus)
		},
	})
end

-- WotLK


do --> TBC 5-man dungeons (boss detection by creature entry; names are plain enUS, zone matched by name)
	--> {boss name, primary entry [, extra entries that count as the same encounter]}
	local dungeons = {
		{name = "Hellfire Ramparts", id = 543, bosses = {
			{"Watchkeeper Gargolmar", 17306},
			{"Omor the Unscarred", 17308},
			{"Vazruden the Herald", 17537, 17536}, --Vazruden + Nazan
		}},
		{name = "The Blood Furnace", id = 542, bosses = {
			{"The Maker", 17381},
			{"Broggok", 17380},
			{"Keli'dan the Breaker", 17377},
		}},
		{name = "The Shattered Halls", id = 540, bosses = {
			{"Grand Warlock Nethekurse", 16807},
			{"Warbringer O'mrogg", 16809},
			{"Warchief Kargath Bladefist", 16808},
		}},
		{name = "The Slave Pens", id = 547, bosses = {
			{"Mennu the Betrayer", 17941},
			{"Rokmar the Crackler", 17991},
			{"Quagmirran", 17942},
		}},
		{name = "The Underbog", id = 546, bosses = {
			{"Hungarfen", 17770},
			{"Ghaz'an", 18105},
			{"Swamplord Musel'ek", 17826},
			{"The Black Stalker", 17882},
		}},
		{name = "The Steamvault", id = 545, bosses = {
			{"Hydromancer Thespia", 17797},
			{"Mekgineer Steamrigger", 17796},
			{"Warlord Kalithresh", 17798},
		}},
		{name = "Mana-Tombs", id = 557, bosses = {
			{"Pandemonius", 18341},
			{"Tavarok", 18343},
			{"Nexus-Prince Shaffar", 18344},
		}},
		{name = "Auchenai Crypts", id = 558, bosses = {
			{"Shirrak the Dead Watcher", 18371},
			{"Exarch Maladaar", 18373},
		}},
		{name = "Sethekk Halls", id = 556, bosses = {
			{"Darkweaver Syth", 18472},
			{"Talon King Ikiss", 18473},
		}},
		{name = "Shadow Labyrinth", id = 555, bosses = {
			{"Ambassador Hellmaw", 18731},
			{"Blackheart the Inciter", 18667},
			{"Grandmaster Vorpil", 18732},
			{"Murmur", 18708},
		}},
		{name = "The Mechanar", id = 554, bosses = {
			{"Gatewatcher Gyro-Kill", 19218},
			{"Gatewatcher Iron-Hand", 19710},
			{"Mechano-Lord Capacitus", 19219},
			{"Nethermancer Sepethrea", 19221},
			{"Pathaleon the Calculator", 19220},
		}},
		{name = "The Botanica", id = 553, bosses = {
			{"Commander Sarannis", 17976},
			{"High Botanist Freywinn", 17975},
			{"Thorngrin the Tender", 17978},
			{"Laj", 17980},
			{"Warp Splinter", 17977},
		}},
		{name = "The Arcatraz", id = 552, bosses = {
			{"Zereketh the Unbound", 20870},
			{"Dalliah the Doomsayer", 20885},
			{"Wrath-Scryer Soccothrates", 20886},
			{"Harbinger Skyriss", 20912},
		}},
		{name = "Old Hillsbrad Foothills", id = 560, bosses = {
			{"Lieutenant Drake", 17848},
			{"Captain Skarloc", 17862},
			{"Epoch Hunter", 18096},
		}},
		{name = "The Black Morass", id = 269, bosses = {
			{"Chrono Lord Deja", 17879},
			{"Temporus", 17880},
			{"Aeonus", 17881},
		}},
		{name = "Magisters' Terrace", id = 585, bosses = {
			{"Selin Fireheart", 24723},
			{"Vexallus", 24744},
			{"Priestess Delrissa", 24560},
			{"Kael'thas Sunstrider", 24664},
		}},
	}

	for _, d in ipairs(dungeons) do
		local boss_names = {}
		local encounter_ids2 = {}
		local boss_ids = {}
		local encounters = {}
		for index, b in ipairs(d.bosses) do
			local bname = b[1]
			boss_names[index] = bname
			encounters[index] = {boss = bname}
			encounter_ids2[index] = b[2]    --array part: primary entry
			encounter_ids2[b[2]] = index    --hash part
			for i = 2, #b do                 --all listed entries count as this encounter
				boss_ids[b[i]] = index
			end
		end

		_detalhes:InstallEncounter({
			id = d.id,
			name = d.name,
			is_raid = false,
			encounter_ids2 = encounter_ids2,
			boss_names = boss_names,
			encounters = encounters,
			boss_ids = boss_ids,
		})
	end
end