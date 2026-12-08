-- Server-driven boss registration. spellIds from boss_chrono_lord_deja.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Chrono Lord Deja", "The Black Morass", {
	sections = {
		{ casts = {
			31457, -- Arcane Blast
			31472, -- Arcane Discharge
			31467, -- Time Lapse
			38540, -- Attraction
		}},
	},
})
