-- Server-driven boss registration. spellIds from boss_magistrate_barthilas.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Magistrate Barthilas", "Stratholme", {
	sections = {
		{ casts = {
			16793, -- Draining Blow
			10887, -- Crowd Pummel
			14099, -- Mighty Blow
		}},
	},
})
