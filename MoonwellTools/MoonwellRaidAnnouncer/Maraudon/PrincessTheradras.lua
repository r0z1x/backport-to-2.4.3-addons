-- Server-driven boss registration. spellIds from boss_princess_theradras.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Princess Theradras", "Maraudon", {
	sections = {
		{ casts = {
			21832, -- Boulder
			21909, -- Dust Field
			21869, -- Repulsive Gaze
		}},
	},
})
