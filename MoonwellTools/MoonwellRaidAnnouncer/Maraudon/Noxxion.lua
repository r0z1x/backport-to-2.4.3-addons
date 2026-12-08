-- Server-driven boss registration. spellIds from boss_noxxion.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Noxxion", "Maraudon", {
	sections = {
		{ casts = {
			21687, -- Toxic Volley
			22916, -- Uppercut
		}},
	},
})
