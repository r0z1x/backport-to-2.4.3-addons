-- Server-driven boss registration. spellIds from boss_mennu_the_betrayer.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Mennu the Betrayer", "The Slave Pens", {
	sections = {
		{ casts = {
			31991, -- Corrupted Nova Totem
			31981, -- Earthgrab Totem
			34980, -- Healing Totem
			35010, -- Lightning Bolt
		}},
	},
})
