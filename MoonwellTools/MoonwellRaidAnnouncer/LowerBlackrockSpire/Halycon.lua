-- Server-driven boss registration. spellIds from boss_halycon.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Halycon", "Lower Blackrock Spire", {
	sections = {
		{ casts = {
			10887, -- Crowd Pummel
			14099, -- Mighty Blow
		}},
	},
})
