-- Server-driven boss registration. spellIds from boss_instructor_malicia.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Instructor Malicia", "Scholomance", {
	sections = {
		{ casts = {
			17831, -- Call of the Grave
			11672, -- Corruption
			10929, -- Renew
			9889,  -- Healing Touch
		}},
	},
})
