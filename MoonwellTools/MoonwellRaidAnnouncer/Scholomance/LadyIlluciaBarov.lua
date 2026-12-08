-- Server-driven boss registration. spellIds from boss_illucia_barov.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Lady Illucia Barov", "Scholomance", {
	sections = {
		{ casts = {
			18671, -- Curse of Agony
			15487, -- Silence
			6215,  -- Fear
			20603, -- Shadow Shock
		}},
	},
})
